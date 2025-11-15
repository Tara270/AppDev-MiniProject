import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  // -------------------------------
  // ACTIVATE PREMIUM FUNCTION
  // -------------------------------
  Future<void> _activatePremium(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'isPremium': true});
      }

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Success!"),
          content: const Text("You’ve activated Premium 🎉"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text("OK"),
            )
          ],
        ),
      );
    } catch (e) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Error"),
          content: Text("Failed to activate Premium: $e"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            )
          ],
        ),
      );
    }
  }

  // --------------------------------------
  // MAIN UI
  // --------------------------------------
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _getUserData(),
      builder: (context, snapshot) {
        // Loading
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final bool isPremium = userData["isPremium"] ?? false;

        // 🔥 If already premium → no need to show upgrade screen
        if (isPremium) {
          return Scaffold(
            appBar: AppBar(
              title: const Text("Premium Active"),
              backgroundColor: Colors.deepPurple,
              centerTitle: true,
            ),
            body: Center(
              child: Text(
                "You are already a Premium Member 🎉",
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          );
        }

        // Normal Non-Premium UI
        return Scaffold(
          appBar: AppBar(
            title: const Text("Go Premium"),
            centerTitle: true,
            backgroundColor: Colors.deepPurple,
          ),
          body: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Unlock Premium Features ✨",
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // PRICE AREA
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.workspace_premium,
                          color: Colors.deepPurple.shade400, size: 30),
                      const SizedBox(width: 12),
                      Text(
                        "₹199 / month",
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple.shade400,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // YOUR REAL PREMIUM FEATURES  
                _buildFeature("No Ads", "Enjoy a completely ad-free experience."),
                _buildFeature("Unlimited Health Tracking",
                    "Track more symptoms, routines & wellness."),
                _buildFeature("Smart Insights",
                    "AI-based personalised health insights."),
                _buildFeature("Priority Support",
                    "Premium users get fast support."),
                _buildFeature("Early Access",
                    "Get new premium features before anyone else."),

                const Spacer(),

                Center(
                  child: ElevatedButton(
                    onPressed: () => _activatePremium(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 60),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "Upgrade Now",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------
  // Fetch user
  // --------------------------------------
  Future<DocumentSnapshot> _getUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();
  }

  // --------------------------------------
  // FEATURE TILE
  // --------------------------------------
  Widget _buildFeature(String title, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                Text(
                  desc,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
