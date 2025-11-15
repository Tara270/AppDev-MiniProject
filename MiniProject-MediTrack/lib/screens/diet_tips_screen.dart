import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/globals.dart';
import 'premium_screen.dart'; // ✅ navigate to Premium page

class DietTipsScreen extends StatefulWidget {
  const DietTipsScreen({super.key});

  @override
  State<DietTipsScreen> createState() => _DietTipsScreenState();
}

class _DietTipsScreenState extends State<DietTipsScreen> {
  final TextEditingController tipController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;

  bool isAdmin = false;
  bool isLoadingApi = false;
  bool isPremium = false; // ✅ premium flag

  List<String> expertTips = [];
  List<String> favoriteTips = []; // ✅ local favorites

  // Offline fallback tips
  final List<String> localTips = [
    "Drink at least 8 glasses of water daily to stay hydrated.",
    "Include colorful fruits and vegetables in your diet every day.",
    "Avoid skipping breakfast — it boosts metabolism.",
    "Choose whole grains over refined flour.",
    "Add protein to every meal for better energy.",
  ];

  @override
  void initState() {
    super.initState();
    if (!isGuestMode) _checkUserType();
    _fetchExpertTips();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isGuestMode) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You're in Guest Mode — login to save or like tips!"),
            backgroundColor: Colors.orangeAccent,
          ),
        );
      }
    });
  }

  // ✅ Check if user is admin & premium
  Future<void> _checkUserType() async {
    if (currentUser == null) return;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .get();
      setState(() {
        final data = userDoc.data() ?? {};
        isAdmin = (data['role']?.toString().toLowerCase() == 'admin');
        isPremium = (data['isPremium'] == true);
      });
    } catch (e) {
      print("Error checking user type: $e");
    }
  }

  // ✅ AI Diet Suggestion (Premium)
  String get aiDietSuggestion {
    final suggestions = [
      "Add oatmeal and fruits for breakfast — high in fiber!",
      "Eat leafy greens daily for vitamins and minerals.",
      "Stay hydrated — 1 glass of water every 2 hours.",
      "Try lean protein like eggs, lentils, or fish for dinner.",
      "Avoid sugary drinks and focus on fresh meals."
    ];
    return suggestions[Random().nextInt(suggestions.length)];
  }

  // ✅ Weekly Meal Plan (Premium)
  final List<String> weeklyPlan = [
    "🍳 Monday: Oatmeal + Boiled egg + Salad",
    "🥗 Tuesday: Brown rice + Veg curry + Yogurt",
    "🍛 Wednesday: Paneer wrap + Fruit juice",
    "🥣 Thursday: Smoothie bowl + Seeds mix",
    "🍚 Friday: Grilled chicken + Veg soup",
    "🍞 Saturday: Sandwich + Green tea",
    "🍎 Sunday: Fresh fruits + Nuts + Detox water",
  ];

  // ✅ Fetch expert tips from API
  Future<void> _fetchExpertTips() async {
    setState(() => isLoadingApi = true);
    try {
      final url = Uri.parse("https://api.api-ninjas.com/v1/quotes?category=health");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          final shuffled = List.from(data)..shuffle();
          final selected = shuffled.take(3).map((e) => e['quote'].toString()).toList();
          setState(() => expertTips = selected);
        } else {
          _useFallbackTips();
        }
      } else {
        _useFallbackTips();
      }
    } catch (e) {
      _useFallbackTips();
    } finally {
      setState(() => isLoadingApi = false);
    }
  }

  void _useFallbackTips() {
    final shuffled = List<String>.from(localTips)..shuffle();
    setState(() => expertTips = shuffled.take(3).toList());
  }

  // ✅ Add Tip (Firestore)
  Future<void> _addTip() async {
    if (isGuestMode) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Login required to add tips."),
        backgroundColor: Colors.orangeAccent,
      ));
      return;
    }
    final text = tipController.text.trim();
    if (text.isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('diet_tips').add({
        'tip': text,
        'likes': 0,
        'userId': currentUser?.uid ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      tipController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Tip added successfully!"),
        backgroundColor: Colors.orangeAccent,
      ));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error adding tip: $e")));
    }
  }

  // ✅ Like Tip
  Future<void> _likeTip(String docId, int currentLikes) async {
    if (isGuestMode) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Login required to like tips."),
        backgroundColor: Colors.orangeAccent,
      ));
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('diet_tips')
          .doc(docId)
          .update({'likes': currentLikes + 1});
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error liking tip: $e")));
    }
  }

  // ✅ Delete Tip
  Future<void> _deleteTip(String docId) async {
    if (isGuestMode) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Login required to delete tips."),
        backgroundColor: Colors.orangeAccent,
      ));
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('diet_tips').doc(docId).delete();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Tip deleted successfully!"),
        backgroundColor: Colors.orangeAccent,
      ));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error deleting tip: $e")));
    }
  }

  // ✅ Go to Premium
  void _goToPremiumScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PremiumScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tipsStream = (isGuestMode)
        ? null
        : isAdmin
            ? FirebaseFirestore.instance
                .collection('diet_tips')
                .orderBy('createdAt', descending: true)
                .snapshots()
            : FirebaseFirestore.instance
                .collection('diet_tips')
                .where('userId', isEqualTo: currentUser?.uid)
                .orderBy('createdAt', descending: true)
                .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F8),
      appBar: AppBar(
        title: const Text("Diet & Nutrition",
            style:
                TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.orangeAccent),
        centerTitle: true,
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh, color: Colors.orangeAccent),
              onPressed: _fetchExpertTips),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ✅ Premium Features Section
            if (isPremium) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("🤖 AI Diet Suggestion (Premium)",
                        style: TextStyle(
                            color: Colors.deepPurple,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(aiDietSuggestion,
                        style: const TextStyle(fontSize: 15, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orangeAccent.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("📅 Weekly Meal Plan",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orangeAccent,
                            fontSize: 17)),
                    const SizedBox(height: 8),
                    ...weeklyPlan.map((day) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(day,
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.black87)),
                        )),
                  ],
                ),
              ),
            ],

            // ✅ Non-Premium Banner
            if (!isPremium)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orangeAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock, color: Colors.orangeAccent),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                          "Unlock AI Diet Plan & Weekly Meals — Go Premium!",
                          style: TextStyle(fontSize: 14)),
                    ),
                    TextButton(
                      onPressed: _goToPremiumScreen,
                      child: const Text("Upgrade →",
                          style: TextStyle(color: Colors.orangeAccent)),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // ✅ Expert Tips Section
            const Text("💡 Expert Nutrition Tips",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orangeAccent)),
            const SizedBox(height: 8),
            if (isLoadingApi)
              const Center(
                  child: CircularProgressIndicator(color: Colors.orangeAccent))
            else
              ...expertTips.map((tip) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading:
                        const Icon(Icons.circle, color: Colors.orangeAccent, size: 8),
                    title: Text(tip, style: const TextStyle(fontSize: 15)),
                    trailing: IconButton(
                      icon: Icon(
                        favoriteTips.contains(tip)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => setState(() {
                        if (favoriteTips.contains(tip)) {
                          favoriteTips.remove(tip);
                        } else {
                          favoriteTips.add(tip);
                        }
                      }),
                    ),
                  )),

            const SizedBox(height: 20),

            // ✅ Add / View My Diet Plans (Firestore)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orangeAccent.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: TextField(
                controller: tipController,
                decoration: const InputDecoration(
                  hintText: "Add your own diet tip or plan...",
                  prefixIcon:
                      Icon(Icons.lightbulb_outline, color: Colors.orangeAccent),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              ),
              onPressed: _addTip,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Add Tip",
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
            const SizedBox(height: 22),

            if (tipsStream != null)
              StreamBuilder<QuerySnapshot>(
                stream: tipsStream,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Text("No diet plans added yet.",
                        style: TextStyle(color: Colors.grey));
                  }
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Text(data['tip'] ?? ''),
                          subtitle: Text(
                              "Likes: ${data['likes'] ?? 0}"),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                  icon: const Icon(Icons.thumb_up,
                                      color: Colors.orangeAccent),
                                  onPressed: () =>
                                      _likeTip(doc.id, data['likes'] ?? 0)),
                              if (isAdmin)
                                IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.redAccent),
                                    onPressed: () => _deleteTip(doc.id)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
