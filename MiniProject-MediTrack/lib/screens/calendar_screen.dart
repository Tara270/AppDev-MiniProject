import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart'; // Ensure this path is correct
// 💡 Ensure this path points to your PremiumScreen.dart
import 'premium_screen.dart'; 

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // State variable to hold the premium status fetched from Firestore
  bool isPremium = false; 

  Stream<QuerySnapshot>? notesStream;
  late final Stream<User?> _authStateChanges;

  @override
  void initState() {
    super.initState();
    selectedDay = focusedDay;
    _authStateChanges = _auth.authStateChanges();
    _authStateChanges.listen((user) {
      if (user != null) {
        // Load data and check premium status when user logs in/changes
        _checkPremiumStatus();
      } else {
        setState(() => notesStream = null);
      }
    });

    if (_auth.currentUser != null) {
      // Initial checks if already logged in
      _checkPremiumStatus();
    }
    
    // ✅ Initialize notifications
    NotificationService.initialize();
  }

  // Helper to ensure user document exists
  Future<void> _ensureUserDocumentExists(User user) async {
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final doc = await userDocRef.get();
    if (!doc.exists) {
      await userDocRef.set({
        'uid': user.uid,
        'isPremium': false, // Default status
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  // 🚀 Fetches Premium Status from Firestore and reloads notes
  Future<void> _checkPremiumStatus() async {
    final user = _auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => isPremium = false);
      return;
    }

    await _ensureUserDocumentExists(user);

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final bool newPremiumStatus = userDoc.data()?['isPremium'] ?? false;
      
      if (mounted) {
        setState(() {
          isPremium = newPremiumStatus;
        });
      }
    } catch (e) {
      print("Error checking premium status: $e");
    }
    
    // Crucial: Load notes based on the new (or old) premium status
    _loadAllNotes();
  }

  String _formattedDate(DateTime day) {
    return "${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}";
  }

  // Logic to filter notes based on premium status
  void _loadAllNotes() {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => notesStream = null);
      return;
    }

    Query query = _firestore
        .collection('calendar_notes')
        .where('userId', isEqualTo: user.uid);

    if (isPremium) {
      // PREMIUM: See all notes in reverse chronological order
      query = query.orderBy('timestamp', descending: true);
    } else if (selectedDay != null) {
      // NON-PREMIUM: Only see notes for the selected day
      query = query.where('date', isEqualTo: _formattedDate(selectedDay!))
                   .orderBy('timestamp', descending: true);
    } else {
        query = query.orderBy('timestamp', descending: true).limit(0); 
    }

    setState(() {
      notesStream = query.snapshots();
    });
  }
  
  void _onDaySelected(DateTime selected, DateTime focused) {
    setState(() {
      selectedDay = selected;
      focusedDay = focused;
    });
    // Reload notes if selected day changes
    _loadAllNotes(); 
  }

  // ... (Other functions like _addNoteForDay, _deleteNote, _showAddNoteDialog are omitted for brevity, 
  // assume they are the same as the previous version) ...

  Future<void> _addNoteForDay(DateTime day, String note) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to add notes.')),
      );
      return;
    }

    await _firestore.collection('calendar_notes').add({
      'userId': user.uid,
      'date': _formattedDate(day),
      'note': note,
      'timestamp': FieldValue.serverTimestamp(),
    });

    final scheduledTime = DateTime(day.year, day.month, day.day, 9, 0);
    await NotificationService.scheduleNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: "📅 Reminder for Today",
      body: note,
      scheduledTime: scheduledTime,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🗓️ Note added & reminder scheduled')),
    );
  }

  Future<void> _deleteNote(String noteId) async {
    try {
      await _firestore.collection('calendar_notes').doc(noteId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🗑️ Note deleted'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  void _showAddNoteDialog() {
    final TextEditingController noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Note'),
        content: TextField(
          controller: noteController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter appointment or reminder...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final note = noteController.text.trim();
              if (note.isNotEmpty && selectedDay != null) {
                await _addNoteForDay(selectedDay!, note);
                _loadAllNotes();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ⭐️ UI Widget for Non-Premium Users, including the correct navigation
  Widget _buildUpgradePrompt() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade400, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber, size: 24),
              const SizedBox(width: 8),
              Text(
                'Unlock Calendar Pro',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.amber.shade900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Get **Cross-Month View** to see all notes instantly and get more reminder features!',
            style: TextStyle(fontSize: 14, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            // 🚀 Correct Navigation to PremiumScreen
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PremiumScreen()),
              );
              // Call the function to re-read premium status from Firestore
              // after returning from the PremiumScreen.
              _checkPremiumStatus(); 
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Go Premium Now'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine Calendar'),
        backgroundColor: const Color(0xFFC3D2E5),
      ),
      body: Stack(
        children: [
          // Background Layer
          Positioned.fill(
            child: Opacity(
              opacity: 0.25,
              child: Image.asset(
                'assets/images/calendar_bg.jpg', // Replace with your image asset path
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Content Layer
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TableCalendar(
                  focusedDay: focusedDay,
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  selectedDayPredicate: (day) => isSameDay(selectedDay, day),
                  onDaySelected: _onDaySelected, 
                  calendarStyle: const CalendarStyle(
                    selectedTextStyle: TextStyle(color: Colors.white), 
                    todayDecoration: BoxDecoration(
                      color: Color(0xFF81C784),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: BoxDecoration(
                      color: Color(0xFF4CAF50),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Show Upgrade Prompt only if NOT premium
                if (!isPremium) _buildUpgradePrompt(),

                // Header changes based on status
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    isPremium 
                        ? 'All Notes (Premium View)'
                        : 'Notes for Selected Day (${selectedDay != null ? _formattedDate(selectedDay!) : 'N/A'})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: notesStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            isPremium 
                                ? 'No notes across all dates.'
                                : 'No notes added for this date.',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      final notes = snapshot.data!.docs;

                      return ListView.builder(
                        itemCount: notes.length,
                        itemBuilder: (context, index) {
                          final doc = notes[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final note = data['note'] ?? '';
                          final date = data['date'] ?? '';
                          
                          // Widget for displaying note, allowing delete
                          return Container( /* ... Note Card Widget ... */ 
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: Colors.green.shade200),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(note, style: const TextStyle(fontSize: 16)),
                                      const SizedBox(height: 4),
                                      if (isPremium)
                                        Text(
                                          "📅 Date: $date",
                                          style: const TextStyle(
                                              fontSize: 13, color: Colors.grey),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent),
                                  onPressed: () => _deleteNote(doc.id),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddNoteDialog,
        backgroundColor: const Color(0xFF4CAF50),
        child: const Icon(Icons.add),
      ),
    );
  }
}