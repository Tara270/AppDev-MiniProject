import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  final TextEditingController _searchController = TextEditingController();
  DocumentSnapshot<Map<String, dynamic>>? _userDoc;

  bool _loading = false;
  bool _checkingAdmin = true;
  bool _isAdmin = false;

  Map<String, dynamic> _featureFlags = {};
  bool _loadingFlags = true;

  // --------------------------
  // CHECK ADMIN USING isAdmin FIELD
  // --------------------------
  Future<void> _checkIfAdmin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _isAdmin = false;
      _checkingAdmin = false;
      setState(() {});
      return;
    }

    try {
      var doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      // 🔥 Check isAdmin instead of role
      if (doc.exists && doc.data()?['isAdmin'] == true) {
        _isAdmin = true;
      }
    } catch (e) {
      print("Admin check error = $e");
    }

    setState(() => _checkingAdmin = false);
  }

  @override
  void initState() {
    super.initState();
    _checkIfAdmin();
    _loadFeatureFlags();
  }

  // --------------------------
  // SEARCH USER
  // --------------------------
  Future<void> _searchUser() async {
    setState(() => _loading = true);
    final email = _searchController.text.trim();

    try {
      final query = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        _userDoc = query.docs.first;
      } else {
        _userDoc = null;
      }
    } catch (e) {
      print("User search error = $e");
      _showError("Failed to search user.");
    }

    setState(() => _loading = false);
  }

  // --------------------------
  // TOGGLE ANY FIELD
  // --------------------------
  Future<void> _toggleField(String fieldName) async {
    if (_userDoc == null) return;

    var data = _userDoc!.data()!;
    bool currentValue = data[fieldName] ?? false;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_userDoc!.id)
          .update({fieldName: !currentValue});

      await _logAction("Toggle $fieldName", data['email'], !currentValue);

      await _searchUser();
    } catch (e) {
      print("Toggle error = $e");
      _showError("Failed to update field.");
    }
  }

  // --------------------------
  // MAKE ADMIN USING isAdmin FIELD
  // --------------------------
  Future<void> _makeAdmin() async {
    if (_userDoc == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_userDoc!.id)
          .update({'isAdmin': true});   // 🔥 Updated

      await _logAction("Made Admin", _userDoc!.data()?['email'], true);

      await _searchUser();
    } catch (e) {
      _showError("Failed to grant admin access.");
    }
  }

  // --------------------------
  // RESET PASSWORD
  // --------------------------
  Future<void> _resetPassword() async {
    if (_userDoc == null) return;

    final email = _userDoc!.data()?['email'];

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      await _logAction("Reset Password", email, true);

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Reset email sent.")));
    } catch (e) {
      _showError("Failed to reset password.");
    }
  }

  // --------------------------
  // DELETE USER
  // --------------------------
  Future<void> _deleteUser() async {
    if (_userDoc == null) return;

    final email = _userDoc!.data()?['email'];

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_userDoc!.id)
          .delete();

      await _logAction("Delete User", email, true);

      setState(() => _userDoc = null);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$email deleted successfully")),
      );
    } catch (e) {
      _showError("Failed to delete user.");
    }
  }

  // --------------------------
  // AUDIT LOG
  // --------------------------
  Future<void> _logAction(String action, String email, dynamic value) async {
    try {
      await FirebaseFirestore.instance.collection('audit_logs').add({
        'action': action,
        'email': email,
        'value': value,
        'timestamp': DateTime.now(),
      });
    } catch (_) {}
  }

  // --------------------------
  // FEATURE FLAGS
  // --------------------------
  Future<void> _loadFeatureFlags() async {
    try {
      var doc = await FirebaseFirestore.instance
          .collection('feature_flags')
          .doc('app_features')
          .get();

      if (doc.exists) {
        _featureFlags = doc.data()!;
      }
    } catch (e) {
      print("Feature flags error = $e");
    }

    setState(() => _loadingFlags = false);
  }

  Future<void> _toggleFeature(String key) async {
    bool newVal = !(_featureFlags[key] ?? false);

    try {
      await FirebaseFirestore.instance
          .collection('feature_flags')
          .doc('app_features')
          .update({key: newVal});

      await _logAction("Feature Changed", key, newVal);

      setState(() => _featureFlags[key] = newVal);
    } catch (e) {
      _showError("Failed to update feature flag.");
    }
  }

  // --------------------------
  // UI
  // --------------------------
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingAdmin) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAdmin) {
      return const Scaffold(
        body: Center(child: Text("Access Denied", style: TextStyle(fontSize: 20))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Admin Panel")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: "Search User by Email",
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                    icon: const Icon(Icons.search), onPressed: _searchUser),
              ),
            ),

            const SizedBox(height: 20),

            if (_loading) const CircularProgressIndicator(),

            if (_userDoc != null && !_loading) _buildUserCard(),

            const SizedBox(height: 30),

            if (_loadingFlags) const CircularProgressIndicator(),
            if (!_loadingFlags) _buildFeatureFlagsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    var data = _userDoc!.data()!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(data['email'], style: const TextStyle(fontSize: 18)),
            const Divider(),

            SwitchListTile(
              title: const Text("Premium"),
              value: data['isPremium'] ?? false,
              onChanged: (_) => _toggleField("isPremium"),
            ),

            SwitchListTile(
              title: const Text("VIP"),
              value: data['isVIP'] ?? false,
              onChanged: (_) => _toggleField("isVIP"),
            ),

            SwitchListTile(
              title: const Text("Admin"),
              value: data['isAdmin'] ?? false,
              onChanged: (_) => _toggleField("isAdmin"),
            ),

            ElevatedButton(onPressed: _resetPassword, child: const Text("Reset Password")),
            ElevatedButton(
              onPressed: _deleteUser,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Delete User"),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureFlagsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            const Text("Feature Flags", style: TextStyle(fontSize: 18)),
            const Divider(),

            ..._featureFlags.keys.map((key) {
              return SwitchListTile(
                title: Text(key),
                value: _featureFlags[key] ?? false,
                onChanged: (_) => _toggleFeature(key),
              );
            })
          ],
        ),
      ),
    );
  }
}
