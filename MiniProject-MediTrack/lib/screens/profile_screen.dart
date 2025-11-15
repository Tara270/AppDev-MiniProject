import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? userData;
  bool isGuest = false;

  bool _isPremium = false;

  @override
  void initState() {
    super.initState();
    if (user == null || user!.isAnonymous) {
      setState(() => isGuest = true);
    } else {
      fetchUserData();
    }
  }

  Future<void> fetchUserData() async {
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();

    if (doc.exists) {
      setState(() {
        userData = doc.data();
        _isPremium = userData?['isPremium'] ?? false;
      });
    }
  }

  // --------------------------
  //       🔥 REAL NAVIGATION
  // --------------------------

  void _handleEditProfile() {
    Navigator.pushNamed(context, "/editProfile");
  }

  void _handleSettings() {
    Navigator.pushNamed(context, "/settings");
  }

  void _handleHelpSupport() {
    Navigator.pushNamed(context, "/help");
  }

  void _handleCancelPremium() {
    Navigator.pushNamed(context, "/subscription");
  }

  void _handlePrivacyPolicy() {
    Navigator.pushNamed(context, "/privacy");
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFF4CAF50),
    Color titleColor = Colors.black87,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 202, 221, 240),
      body: SafeArea(
        child: Column(
          children: [
            // 🔙 BACK ARROW ADDED
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  Navigator.pop(context); // back to home
                },
              ),
            ),

            Expanded(
              child: isGuest
                  ? _guestProfile(context)
                  : userData == null
                      ? const Center(child: CircularProgressIndicator())
                      : _loggedInProfile(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _guestProfile(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          "My Profile 💊",
          style: TextStyle(
            fontSize: 26,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_outline, size: 100, color: Colors.grey),
                const SizedBox(height: 20),
                const Text(
                  "Guest Mode Active 🌿",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Login to view and edit your profile details.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, '/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 60, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    "Login",
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _loggedInProfile(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          "My Profile 💊",
          style: TextStyle(
            fontSize: 26,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Container(
            padding:
                const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 0),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFFE0C3FC),
                  backgroundImage: (userData!['photoURL'] ?? '') != ''
                      ? NetworkImage(userData!['photoURL'])
                      : null,
                  child: (userData!['photoURL'] ?? '') == ''
                      ? const Icon(Icons.person,
                          size: 60, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 10),
                Text(
                  (userData!['name'] ?? 'User'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  userData!['email'] ?? '',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 25),

                // Premium / Subscription
                _isPremium
                    ? _buildOptionTile(
                        icon: Icons.lock_open,
                        title: "Manage Subscription",
                        onTap: _handleCancelPremium,
                        iconColor: Colors.blueAccent,
                      )
                    : _buildOptionTile(
                        icon: Icons.workspace_premium,
                        title: "Upgrade to Premium",
                        onTap: () => Navigator.pushNamed(context, '/premium'),
                        iconColor: const Color(0xFFFFD700),
                        titleColor: Colors.amber,
                      ),

                const Divider(height: 1),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 10),
                    children: [
                      _buildOptionTile(
                        icon: Icons.person_2_outlined,
                        title: "Edit Profile Details",
                        onTap: _handleEditProfile,
                      ),
                      _buildOptionTile(
                        icon: Icons.settings,
                        title: "App Settings",
                        onTap: _handleSettings,
                      ),
                      _buildOptionTile(
                        icon: Icons.help_outline,
                        title: "Help & Support",
                        onTap: _handleHelpSupport,
                      ),
                      _buildOptionTile(
                        icon: Icons.privacy_tip_outlined,
                        title: "Privacy Policy",
                        onTap: _handlePrivacyPolicy,
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Member since:",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        userData!['createdAt'] != null
                            ? (userData!['createdAt'] as Timestamp)
                                .toDate()
                                .toString()
                                .split(' ')
                                .first
                            : "-",
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: ElevatedButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 60, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      "Logout",
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
