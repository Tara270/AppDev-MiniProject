import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';

class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({Key? key}) : super(key: key);

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  TimeOfDay? _selectedTime;
  DateTime? _selectedDateTime;

  // Pick time for daily/medicine notification
  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  // Pick date-time for one-time notification
  Future<void> pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2022),
      lastDate: DateTime(2050),
    );

    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time == null) return;

    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🔔 Notification Tester"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            // ------------------------------
            // INSTANT NOTIFICATION
            // ------------------------------
            ElevatedButton(
              onPressed: () {
                NotificationService.showInstantNotification(
                  "Instant Test",
                  "This is a test notification!",
                );
              },
              child: const Text("Send Instant Notification"),
            ),

            const SizedBox(height: 20),

            // ------------------------------
            // MEDICINE / DAILY TIME PICKER
            // ------------------------------
            ElevatedButton(
              onPressed: pickTime,
              child: Text(
                _selectedTime == null
                    ? "Pick Time for Daily Reminder"
                    : "Selected: ${_selectedTime!.format(context)}",
              ),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _selectedTime == null
                  ? null
                  : () {
                      NotificationService.scheduleDailyNotification(
                        id: 777,
                        title: "Daily Test 🔔",
                        body: "Your daily notification works!",
                        hour: _selectedTime!.hour,
                        minute: _selectedTime!.minute,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Daily notification scheduled!")),
                      );
                    },
              child: const Text("Schedule Daily Notification"),
            ),

            const SizedBox(height: 20),

            // ------------------------------
            // ONE-TIME NOTIFICATION DATE/TIME
            // ------------------------------
            ElevatedButton(
              onPressed: pickDateTime,
              child: Text(
                _selectedDateTime == null
                    ? "Pick Date & Time (One-time)"
                    : "Selected: ${DateFormat('dd MMM, hh:mm a').format(_selectedDateTime!)}",
              ),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _selectedDateTime == null
                  ? null
                  : () {
                      NotificationService.scheduleNotification(
                        id: 888,
                        title: "One-Time Test ⏰",
                        body: "Your one-time scheduled notification works!",
                        scheduledTime: _selectedDateTime!,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("One-time notification scheduled!")),
                      );
                    },
              child: const Text("Schedule One-Time Notification"),
            ),

            const SizedBox(height: 30),

            // ------------------------------
            // WATER REMINDERS START/STOP
            // ------------------------------
            ElevatedButton(
              onPressed: () {
                NotificationService.startWaterReminders(intervalHours: 1);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Water reminders started!")),
                );
              },
              child: const Text("Start Water Reminders (Every 1 hr)"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: () {
                NotificationService.stopWaterReminders();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Water reminders stopped!")),
                );
              },
              child: const Text("Stop Water Reminders"),
            ),

            const SizedBox(height: 30),

            // ------------------------------
            // CANCEL ALL
            // ------------------------------
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                NotificationService.cancelAllNotifications();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("All notifications cancelled")),
                );
              },
              child: const Text("Cancel All Notifications"),
            ),
          ],
        ),
      ),
    );
  }
}
