import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDDE7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFDDE7F5),
        elevation: 0,
        title: const Text("Help & Support",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: ListView(
          children: const [
            ListTile(
              leading: Icon(Icons.help_outline, color: Colors.green),
              title: Text("How do I reset my password?"),
            ),
            ListTile(
              leading: Icon(Icons.help_outline, color: Colors.green),
              title: Text("How to upgrade to premium?"),
            ),
            ListTile(
              leading: Icon(Icons.help_outline, color: Colors.green),
              title: Text("Contact Support"),
              subtitle: Text("support@example.com"),
            ),
          ],
        ),
      ),
    );
  }
}
