import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/api_service.dart';
import '../services/firebase_auth_service.dart';
import 'admin_panel.dart';
import 'premium_screen.dart';
 // ✅ NEW: Added import for SelfCareScreen

class HomeScreen extends StatefulWidget {
  final bool isGuest;

  const HomeScreen({this.isGuest = false, Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  String? quote;
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Stream<QuerySnapshot>? medsStream;
  late final Stream<User?> _authStateChanges;
  late AnimationController _dialogAnim;
  bool _isAdmin = false;
  bool _isPremium = false; // ✅ NEW: Premium status flag

  @override
  void initState() {
    super.initState();
    _dialogAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _loadQuote();
    _checkIfAdmin();
    if (!widget.isGuest) {
      _checkPremiumStatus(); // ✅ NEW: Check premium status on init
    }

    final user = FirebaseAuth.instance.currentUser;
    if (widget.isGuest || (user != null && user.isAnonymous)) {
      Future.delayed(const Duration(milliseconds: 600), _showGuestDialog);
      return;
    }

    _authStateChanges = _auth.authStateChanges();
    _authStateChanges.listen((user) {
      if (user != null) {
        setState(() {
          medsStream = FirebaseFirestore.instance
              .collection('medicines')
              .where('userId', isEqualTo: user.uid)
              .orderBy('createdAt', descending: true)
              .snapshots();
        });
        _checkPremiumStatus(); // Re-check premium status on auth change
      } else {
        setState(() => medsStream = null);
      }
    });

    if (user != null) {
      medsStream = FirebaseFirestore.instance
          .collection('medicines')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
  }

  // ✅ NEW: Placeholder function to check premium status
  Future<void> _checkPremiumStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      setState(() => _isPremium = false);
      return;
    }

    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data()?['isPremium'] == true) {
        setState(() => _isPremium = true);
      } else {
        setState(() => _isPremium = false);
      }
    } catch (e) {
      // Handle error (e.g., logging)
      setState(() => _isPremium = false);
    }
  }

  Future<void> _checkIfAdmin() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();

  if (doc.exists && doc.data()?['isAdmin'] == true) {
    setState(() => _isAdmin = true);
  }
}


  @override
  void dispose() {
    _dialogAnim.dispose();
    super.dispose();
  }

  void _loadQuote() async {
    final q = await ApiService.fetchHealthQuote();
    setState(() => quote = q);
  }

  // ✅ NEW: Dialog for non-premium users on "Self Care" option
  void _showUpgradeDialog() {
    _dialogAnim.forward();
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => FadeTransition(
        opacity: _dialogAnim,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: Dialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            elevation: 12,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFDE7), Color(0xFFFFFFFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.workspace_premium,
                      size: 65, color: Color(0xFFFFB300)),
                  const SizedBox(height: 14),
                  const Text(
                    "Premium Feature Required ✨",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFB300),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "The Self Care feature is exclusive to premium users. Upgrade now to unlock it!",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFB300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            PageRouteBuilder(
                              transitionDuration:
                                  const Duration(milliseconds: 400),
                              pageBuilder: (_, __, ___) =>
                                  const PremiumScreen(),
                              transitionsBuilder: (_, anim, __, child) =>
                                  FadeTransition(opacity: anim, child: child),
                            ),
                          );
                        },
                        child: const Text(
                          "Upgrade Now",
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFFFB300), width: 1.4),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Dismiss",
                          style: TextStyle(
                              color: Color(0xFFFFB300),
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showGuestDialog() {
    _dialogAnim.forward();
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => FadeTransition(
        opacity: _dialogAnim,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: Dialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            elevation: 12,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFFE8F5E9), Color(0xFFFFFFFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.eco, size: 65, color: Colors.green),
                  const SizedBox(height: 14),
                  const Text(
                    "Guest Mode Active 🌿",
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "You're using MediTrack as a guest.\nLog in to save data and unlock full access!",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF43A047),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text(
                          "Login Now",
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.green, width: 1.4),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Maybe Later",
                          style: TextStyle(
                              color: Colors.green, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (widget.isGuest) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    await _authService.signOut();
    Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _deleteMedicine(String docId) async {
    await FirebaseFirestore.instance.collection('medicines').doc(docId).delete();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F8),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'MediTrack',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF2E7D32),
          ),
        ),
        actions: [
          // 🌟 Premium Icon Button (Beautiful)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () {
                if (widget.isGuest) {
                  _showGuestDialog();
                } else {
                  Navigator.push(
                    context,
                    PageRouteBuilder(
                      transitionDuration: const Duration(milliseconds: 400),
                      pageBuilder: (_, __, ___) => const PremiumScreen(),
                      transitionsBuilder: (_, anim, __, child) =>
                          FadeTransition(opacity: anim, child: child),
                    ),
                  );
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: const [
                    Icon(Icons.workspace_premium, color: Colors.white, size: 22),
                    SizedBox(width: 5),
                    Text(
                      "Premium",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (_isAdmin)
            IconButton(
              icon:
                  const Icon(Icons.admin_panel_settings, color: Color(0xFF388E3C)),
              tooltip: 'Admin Panel',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminPanel()),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xFF388E3C)),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Color(0xFF388E3C)),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF4CAF50),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          if (widget.isGuest) {
            _showGuestDialog();
          } else {
            Navigator.pushNamed(context, '/addMedicine');
          }
        },
      ),

      // ✅ Your full existing body below (unchanged)
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE8F5E9), Color(0xFFF9FAFB)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello 👋',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.green[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(today, style: TextStyle(color: Colors.grey[700])),
                const SizedBox(height: 20),
                _quoteCard(),
                const SizedBox(height: 25),
                // EXISTING FEATURE GRID
                GridView.count(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  crossAxisCount: 2,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 18,
                  childAspectRatio: 1.05,
                  children: [
                    _featureCard(Icons.favorite, "Health Tracker",
                        Colors.pinkAccent, '/health'),
                    _featureCard(Icons.water_drop, "Water Reminder",
                        Colors.lightBlueAccent, '/water'),
                    _featureCard(Icons.local_dining, "Diet & Nutrition",
                        Colors.orangeAccent, '/diet'),
                    _featureCard(Icons.bar_chart, "Medicine Reports",
                        Colors.teal, '/reports'),
                    _featureCard(Icons.calendar_month, "My Calendar",
                        Colors.deepPurpleAccent, '/calendar'),
                    _featureCard(Icons.person, "Profile", Colors.green, '/profile'),
                  ],
                ),
                // END EXISTING FEATURE GRID

                // --- START NEW QUICK ACCESS LINKS ---
                const SizedBox(height: 25),
                const Text(
                  "Quick Access",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _quickAccessCard(
                        Icons.self_improvement,
                        "Self Care",
                        Colors.brown,
                        '/selfcare',
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _quickAccessCard(
                        Icons.star,
                        "Premium Features",
                        const Color(0xFFFFB300),
                        '/premium', // Explicitly navigate to PremiumScreen
                      ),
                    ),
                  ],
                ),
                // --- END NEW QUICK ACCESS LINKS ---

                const SizedBox(height: 30),
                const Text(
                  "💊 Your Medicines",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.isGuest)
                  const Text(
                    "Guest mode active — login to view your saved medicines.",
                    style: TextStyle(color: Colors.grey),
                  )
                else
                  StreamBuilder<QuerySnapshot>(
                    stream: medsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            'Error loading medicines: ${snapshot.error}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.0),
                            child:
                                CircularProgressIndicator(color: Color(0xFF4CAF50)),
                          ),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Text(
                          "No medicines added yet.",
                          style: TextStyle(color: Colors.grey),
                        );
                      }

                      final docs = snapshot.data!.docs;
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['name'] ?? 'Unnamed',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(data['dosage'] ?? '',
                                        style:
                                            const TextStyle(color: Colors.grey)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    const Icon(Icons.access_time,
                                        color: Colors.green),
                                    const SizedBox(width: 6),
                                    Text(data['time'] ?? '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500)),
                                    const SizedBox(width: 10),
                                    GestureDetector(
                                      onTap: () => _deleteMedicine(doc.id),
                                      child: const Icon(Icons.delete,
                                          color: Colors.redAccent),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF81C784),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: quote == null
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : Text(
              "\"$quote\"",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
    );
  }

  Widget _featureCard(IconData icon, String title, Color color, String route) {
    return GestureDetector(
      onTap: () {
        if (widget.isGuest) {
          _showGuestDialog();
        } else {
          Navigator.pushNamed(context, route);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- UPDATED WIDGET FOR QUICK ACCESS CARDS ---
  Widget _quickAccessCard(
      IconData icon, String title, Color color, String route) {
    return GestureDetector(
      onTap: () {
        if (widget.isGuest) {
          _showGuestDialog();
        } else if (route == '/selfcare') {
          // ✅ UPDATED LOGIC FOR SELF CARE
          if (_isPremium) {
            // Navigate to Self Care screen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SelfCareScreen(),
              ),
            );
          } else {
            // Show upgrade dialog
            _showUpgradeDialog();
          }
        } else if (route == '/premium') {
          // Navigates to the Premium screen using the specific transition used in the AppBar
          Navigator.push(
            context,
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 400),
              pageBuilder: (_, __, ___) => const PremiumScreen(),
              transitionsBuilder: (_, anim, __, child) =>
                  FadeTransition(opacity: anim, child: child),
            ),
          );
        } else {
          Navigator.pushNamed(context, route);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 25),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 35),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: color.withOpacity(0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ⚠ IMPORTANT: You must create this file in 'self_care_screen.dart'
// and include it in the imports at the top of home_screen.dart
class SelfCareScreen extends StatelessWidget {
  const SelfCareScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Self Care Activities')),
      body: const Center(
        child: Text('Self Care Content (Premium Feature)...coming soon '),
      ),
    );
  }
}