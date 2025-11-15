import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart';

class AddMedicineScreen extends StatefulWidget {
  @override
  _AddMedicineScreenState createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  Future<void> _saveMedicine() async {
    final name = _nameController.text.trim();
    final dosage = _dosageController.text.trim();
    final time = _selectedTime != null ? _selectedTime!.format(context) : null;

    if (name.isEmpty || dosage.isEmpty || time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please fill in all fields!')),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to add medicine.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final docRef =
          await FirebaseFirestore.instance.collection('medicines').add({
        'name': name,
        'dosage': dosage,
        'time': time,
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final selected = _selectedTime!;
      int notificationId = docRef.id.hashCode;

      await NotificationService.showScheduledNotification(
        id: notificationId,
        title: "⏰ Medicine Reminder",
        body: "Time to take $name ($dosage)",
        hour: selected.hour,
        minute: selected.minute,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Medicine added & reminder set!')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Failed to add medicine: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _pickTime() async {
    final picked =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => _selectedTime = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDE7F6), // 💜 Light Lavender Background
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'Add Medicine 💊',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _textField(_nameController, "Medicine Name", Icons.medication_outlined),
            const SizedBox(height: 20),
            _textField(_dosageController, "Dosage (e.g. 1 pill)", Icons.local_hospital_outlined),
            const SizedBox(height: 20),

            // ⭐ TIME PICKER (UNCHANGED)
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedTime == null
                          ? "⏰ Select Time"
                          : "Time: ${_selectedTime!.format(context)}",
                      style: const TextStyle(fontSize: 16),
                    ),
                    const Icon(Icons.access_time, color: Color(0xFF4CAF50)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // ⭐⭐⭐ REPLACED ANIMATION WITH PNG IMAGE ⭐⭐⭐
            Center(
              child: SizedBox(
                height: 200,
                child: Image.asset(
                  "assets/images/medicine.png",
                  fit: BoxFit.contain,
                ),
              ),
            ),

            const SizedBox(height: 40),

            // SAVE BUTTON (UNCHANGED)
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _saveMedicine,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.save, color: Colors.white),
                      label: const Text(
                        'Save Medicine',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
      TextEditingController controller, String label, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2))
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: const Color(0xFF4CAF50)),
          labelText: label,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
    );
  }
}
