import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'premium_screen.dart'; // 🔹 for navigation to upgrade screen

class WaterReminderScreen extends StatefulWidget {
  final bool isGuest;

  const WaterReminderScreen({this.isGuest = false, Key? key}) : super(key: key);

  @override
  _WaterReminderScreenState createState() => _WaterReminderScreenState();
}

class _WaterReminderScreenState extends State<WaterReminderScreen> {
  int glasses = 0;
  int dailyGoal = 8;
  bool _isLoading = true;
  bool isPremium = false;
  int streakCount = 0;

  List<Map<String, dynamic>> last7DaysData = [];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ✅ FIX 1 — Correct loading sequence
  @override
  void initState() {
    super.initState();
    if (!widget.isGuest) {
      _initLoad();
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _initLoad() async {
    await _checkPremiumStatus();
    await _loadTodayData();
    await _loadLast7Days();
    if (mounted) setState(() => _isLoading = false);
  }

  // ✅ FIX 2 — No stream; clean async premium check
  Future<void> _checkPremiumStatus() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    setState(() {
      isPremium = doc.data()?['isPremium'] == true;
    });
  }

  String _todayDate() {
    final now = DateTime.now();
    return "${now.year}-${now.month}-${now.day}";
  }

  String _formatDate(DateTime d) => "${d.year}-${d.month}-${d.day}";

  Future<void> _loadTodayData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }

      final docId = "${user.uid}_${_todayDate()}";
      final doc = await _firestore.collection('water_reminders').doc(docId).get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          glasses = data['glasses'] ?? 0;
          dailyGoal = data['goal'] ?? 8;
        });
      } else {
        await _firestore.collection('water_reminders').doc(docId).set({
          'userId': user.uid,
          'date': _todayDate(),
          'glasses': 0,
          'goal': dailyGoal,
          'timestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("🔥 Error loading today’s data: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLast7Days() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final now = DateTime.now();
      final List<Map<String, dynamic>> data = [];

      int streak = 0;
      bool ongoing = true;

      for (int i = 6; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final formattedDate = _formatDate(date);
        final docId = "${user.uid}_$formattedDate";

        final doc = await _firestore.collection('water_reminders').doc(docId).get();

        if (doc.exists) {
          final d = doc.data()!;
          final g = (d['goal'] ?? dailyGoal).toDouble();
          final w = (d['glasses'] ?? 0).toDouble();

          bool achieved = w >= g;
          if (achieved && ongoing) {
            streak++;
          } else {
            ongoing = false;
          }

          data.add({
            'day': date.day.toString(),
            'glasses': w,
            'goal': g,
          });
        } else {
          // Always add a default entry so the chart has 7 items
          data.add({
            'day': date.day.toString(),
            'glasses': 0.0,
            'goal': dailyGoal.toDouble(),
          });

          ongoing = false;

          // Create the doc so future loads have consistent data
          await _firestore.collection('water_reminders').doc(docId).set({
            'userId': user.uid,
            'date': formattedDate,
            'glasses': 0,
            'goal': dailyGoal,
            'timestamp': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }

      if (mounted) {
        setState(() {
          last7DaysData = data;
          streakCount = streak;
        });
      }
    } catch (e) {
      debugPrint("🔥 Error loading 7 days: $e");
      if (mounted) {
        setState(() {
          last7DaysData = [];
          streakCount = 0;
        });
      }
    }
  }

  // ✅ FIX 3 — Reload 7 days after saving
  Future<void> _saveWater() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final docId = "${user.uid}_${_todayDate()}";
    final docRef = _firestore.collection('water_reminders').doc(docId);

    await docRef.set({
      'userId': user.uid,
      'date': _todayDate(),
      'glasses': glasses,
      'goal': dailyGoal,
      'timestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _loadTodayData();
    await _loadLast7Days();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("💧 Water progress saved successfully!"),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.blueAccent,
        ),
      );
    }
  }

  void _showGoalDialog() {
    if (widget.isGuest) {
      _showGuestMessage();
      return;
    }

    final controller = TextEditingController(text: dailyGoal.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Set Daily Water Goal",
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "Enter glasses per day (e.g. 8)",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              final newGoal = int.tryParse(controller.text.trim());
              if (newGoal != null && newGoal > 0) {
                setState(() => dailyGoal = newGoal);
                _saveWater();
              }
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showGuestMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text("Guest mode active — please log in to use the water reminder."),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.blueAccent,
      ),
    );
  }

  // 💎 Premium insights widget
  Widget _premiumInsights() {
    double avg = 0;

    if (last7DaysData.isNotEmpty) {
      final total = last7DaysData.fold<double>(0, (a, b) => a + b['glasses']);
      avg = total / last7DaysData.length;
    }

    String tip = avg >= dailyGoal
        ? "👏 Excellent! Keep your hydration streak alive!"
        : avg >= (dailyGoal * 0.7)
            ? "💧 You're almost there. Drink a bit more each day!"
            : "🚰 Try setting reminders — staying hydrated helps boost focus.";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("🌟 Premium Hydration Insights",
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
          const SizedBox(height: 8),
          Text("🔥 Hydration Streak: $streakCount days",
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text("💧 Average intake: ${avg.toStringAsFixed(1)} glasses/day",
              style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 10),
          Text(tip,
              style: const TextStyle(
                  fontSize: 13, fontStyle: FontStyle.italic, color: Colors.black87)),
        ],
      ),
    );
  }

  // 🚀 Upgrade banner for non-premium users
  Widget _upgradeBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blueAccent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: Colors.blueAccent),
          const SizedBox(width: 10),
          const Expanded(
            child: Text("Unlock detailed hydration insights — Go Premium!",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumScreen()),
              );
            },
            child: const Text("Upgrade →", style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) {
      return Scaffold(
        backgroundColor: const Color(0xFFF7FAFF),
        appBar: AppBar(
          title: const Text("Water Intake",
              style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.blueAccent),
        ),
        body: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
            ),
            child: const Text(
              "Guest mode active — please log in to use the water reminder feature.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.blueAccent,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      appBar: AppBar(
        title: const Text("Water Intake",
            style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.blueAccent),
        actions: [
          IconButton(icon: const Icon(Icons.flag_outlined), onPressed: _showGoalDialog),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : RefreshIndicator(
              onRefresh: () async {
                await _loadTodayData();
                await _loadLast7Days();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    children: [
                      // ✅ Original hydration UI
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.blueAccent.shade100.withOpacity(0.4),
                              Colors.white
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blueAccent.withOpacity(0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text("$glasses / $dailyGoal Glasses",
                                style: const TextStyle(
                                    fontSize: 34, fontWeight: FontWeight.bold, color: Colors.black87)),
                            const SizedBox(height: 16),
                            Text(
                              glasses >= dailyGoal
                                  ? "🎉 Goal reached! Stay hydrated!"
                                  : "Keep going 💪 ${dailyGoal - glasses} more to go!",
                              style: TextStyle(
                                  color: glasses >= dailyGoal ? Colors.green : Colors.blueAccent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  onPressed: glasses > 0 ? () => setState(() => glasses--) : null,
                                  icon: const Icon(Icons.remove_circle, color: Colors.blueAccent, size: 44),
                                ),
                                const SizedBox(width: 40),
                                IconButton(
                                  onPressed: glasses < dailyGoal ? () => setState(() => glasses++) : null,
                                  icon: const Icon(Icons.add_circle, color: Colors.blueAccent, size: 44),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              onPressed: _saveWater,
                              child: const Text("Save Progress",
                                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            colors: [Colors.blueAccent.shade100.withOpacity(0.35), Colors.white],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text("This Week Overview",
                                style:
                                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                            const SizedBox(height: 6),
                            Text(
                              "Track your daily hydration progress for the last 7 days.",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54, fontSize: 14),
                            ),
                          ],
                        ),
                      ),

                      // ✅ Weekly chart
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Weekly Hydration Progress",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 220,
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  barGroups: List.generate(
                                    last7DaysData.length,
                                    (index) {
                                      final e = last7DaysData[index];
                                      return BarChartGroupData(
                                        x: index,
                                        barRods: [
                                          BarChartRodData(
                                            toY: e['glasses'].toDouble(),
                                            color: e['glasses'] >= e['goal'] ? Colors.green : Colors.blueAccent,
                                            width: 18,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  titlesData: FlTitlesData(
                                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          final index = value.toInt();
                                          if (index < 0 || index >= last7DaysData.length) {
                                            return const SizedBox();
                                          }
                                          return Text(
                                            last7DaysData[index]['day'],
                                            style: const TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  gridData: const FlGridData(show: false),
                                  borderData: FlBorderData(show: false),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 💎 Show Premium or Upgrade
                      if (isPremium) _premiumInsights() else _upgradeBanner(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
