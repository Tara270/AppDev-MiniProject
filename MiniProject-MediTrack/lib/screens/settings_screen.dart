import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDDE7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFDDE7F5),
        elevation: 0,
        title: const Text(
          "Settings",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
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
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.notifications, color: Colors.green),
              title: const Text("Notifications"),
              trailing: const Icon(Icons.chevron_right),
            ),

            // ---------------------------------------------------
            // 🔥 ADDED: Notification Tester
            // ---------------------------------------------------
            ListTile(
              leading: const Icon(Icons.alarm_on, color: Colors.green),
              title: const Text("Test Notifications"),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pushNamed(context, "/notificationTest");
              },
            ),

            ListTile(
              leading: const Icon(Icons.security, color: Colors.green),
              title: const Text("Account Security"),
              trailing: const Icon(Icons.chevron_right),
            ),
            ListTile(
              leading: const Icon(Icons.language, color: Colors.green),
              title: const Text("Language"),
              trailing: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}
