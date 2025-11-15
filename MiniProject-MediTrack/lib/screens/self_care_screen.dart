import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

// ---------------------------------------------------------
// 1. Data Model
// ---------------------------------------------------------
class SelfCareItem {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final int durationMinutes;

  SelfCareItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.durationMinutes,
  });

  factory SelfCareItem.fromJson(Map<String, dynamic> json) {
    return SelfCareItem(
      id: json['id']?.toString() ?? UniqueKey().toString(),
      title: json['title'] ?? "Untitled",
      description: json['description'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      durationMinutes: json['durationMinutes'] ?? 0,
    );
  }
}

// ---------------------------------------------------------
// 2. Mock JSON Fallback (if API fails)
// ---------------------------------------------------------
const _mockJsonData = '''
[
  { "id": "1", "title": "Morning Meditation", "description": "Start your day with a calm, 10-minute guided session.", "imageUrl": "https://placehold.co/600x400/228B22/white?text=MEDITATE", "durationMinutes": 10 },
  { "id": "2", "title": "Full Body Stretch", "description": "Gentle stretches to improve flexibility and release tension.", "imageUrl": "https://placehold.co/600x400/1E90FF/white?text=STRETCH", "durationMinutes": 15 },
  { "id": "3", "title": "Deep Sleep Soundscape", "description": "Soothing sounds for a restful night.", "imageUrl": "https://placehold.co/600x400/8A2BE2/white?text=SLEEP", "durationMinutes": 60 }
]
''';

// ---------------------------------------------------------
// 3. SelfCare Screen
// ---------------------------------------------------------
class SelfCareScreen extends StatefulWidget {
  final bool forcePremiumAccessForTesting;

  const SelfCareScreen({super.key, this.forcePremiumAccessForTesting = false});

  @override
  State<SelfCareScreen> createState() => _SelfCareScreenState();
}

class _SelfCareScreenState extends State<SelfCareScreen> {
  List<SelfCareItem> _items = [];
  bool _isPremium = false;
  bool _loading = true;
  bool _checkedAccess = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  // ---------------------------------------------------------
  // 4. Initialization → Check premium → Fetch API
  // ---------------------------------------------------------
  Future<void> _initialize() async {
    await _checkPremiumStatus();

    if (_isPremium) {
      await _fetchFromAPI();
    }

    setState(() => _loading = false);
  }

  // ---------------------------------------------------------
  // 5. Firebase premium check
  // ---------------------------------------------------------
  Future<void> _checkPremiumStatus() async {
    if (widget.forcePremiumAccessForTesting) {
      _isPremium = true;
    } else {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null && !user.isAnonymous) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection("users")
              .doc(user.uid)
              .get();

          _isPremium = doc.data()?["isPremium"] == true;
        } catch (e) {
          _isPremium = false;
          _error = "Unable to verify premium status.";
        }
      }
    }

    setState(() => _checkedAccess = true);
  }

  // ---------------------------------------------------------
  // 6. API Fetch
  // ---------------------------------------------------------
  Future<void> _fetchFromAPI() async {
    const url = "https://api.example.com/self-care";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        _items = data.map((e) => SelfCareItem.fromJson(e)).toList();

        if (_items.isEmpty) {
          _useFallbackData();
        }
      } else {
        _useFallbackData();
      }
    } catch (e) {
      _error = "Could not load data.";
      _useFallbackData();
    }
  }

  void _useFallbackData() {
    final fallback = json.decode(_mockJsonData);
    _items = fallback.map<SelfCareItem>((e) => SelfCareItem.fromJson(e)).toList();
  }

  // ---------------------------------------------------------
  // 7. UI
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (!_checkedAccess || (_loading && _isPremium)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isPremium) {
      return Scaffold(body: _premiumPrompt());
    }

    if (_error != null && _items.isEmpty) {
      return Scaffold(body: _errorUI());
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Self Care Activities")),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (context, i) => _SelfCareCard(item: _items[i]),
      ),
    );
  }

  // ---------------------------------------------------------
  // 8. Premium Upgrade Prompt
  // ---------------------------------------------------------
  Widget _premiumPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 70, color: Colors.amber),
            const SizedBox(height: 20),
            const Text(
              "Unlock Self-Care",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "This feature is only for Premium users.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, "/premium"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25)),
              ),
              child: const Text("Upgrade to Premium",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
            )
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // 9. Error UI
  // ---------------------------------------------------------
  Widget _errorUI() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _fetchFromAPI,
            child: const Text("Retry"),
          )
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// 10. Card Widget
// ---------------------------------------------------------
class _SelfCareCard extends StatelessWidget {
  final SelfCareItem item;

  const _SelfCareCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15)),
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Starting ${item.title}")),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
              child: Image.network(
                item.imageUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 150,
                  color: Colors.grey.shade300,
                  child: const Center(child: Text("Image Unavailable")),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue)),
                  const SizedBox(height: 8),
                  Text(item.description,
                      style:
                          TextStyle(color: Colors.grey.shade700, fontSize: 14)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.timer, size: 18, color: Colors.green),
                      const SizedBox(width: 5),
                      Text("${item.durationMinutes} mins"),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
