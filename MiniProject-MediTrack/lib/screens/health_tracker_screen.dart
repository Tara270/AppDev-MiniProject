import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'premium_screen.dart'; // for navigation

class HealthTrackerScreen extends StatefulWidget {
  @override
  _HealthTrackerScreenState createState() => _HealthTrackerScreenState();
}

class _HealthTrackerScreenState extends State<HealthTrackerScreen> {
  final stepsController = TextEditingController();
  final sleepController = TextEditingController();
  String mood = "😊";
  bool loading = false;
  bool isPremium = false;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _checkPremiumStatus();
  }

  /// ✅ Check and listen for premium status changes in Firestore
  void _checkPremiumStatus() {
    final user = _auth.currentUser;
    if (user == null) return;

    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((doc) {
      if (!mounted) return;
      setState(() {
        isPremium = doc.data()?['isPremium'] == true;
      });
    });
  }

  Future<void> _saveData() async {
    if (stepsController.text.isEmpty || sleepController.text.isEmpty) return;
    setState(() => loading = true);

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Please sign in first.")));
      return;
    }

    await FirebaseFirestore.instance.collection('health_tracker').add({
      'userId': user.uid,
      'steps': double.tryParse(stepsController.text) ?? 0,
      'sleep': double.tryParse(sleepController.text) ?? 0,
      'mood': mood,
      'createdAt': FieldValue.serverTimestamp(),
    });

    setState(() {
      loading = false;
      stepsController.clear();
      sleepController.clear();
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("✅ Health data saved!")));
  }

  void _goToPremiumScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PremiumScreen()),
    );
  }

  Future<void> _refresh() async {
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F8),
      appBar: AppBar(
        title:
            const Text("Health Tracker", style: TextStyle(color: Colors.green)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.green),
      ),
      body: RefreshIndicator(
  onRefresh: _refresh,
  child: user == null
      ? const Center(child: Text("Please sign in to track your health."))
      : StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('health_tracker')
              .where('userId', isEqualTo: user.uid)
              .orderBy('createdAt', descending: true)
              .limit(7)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data?.docs ?? [];

            double totalSteps = 0;
            double totalSleep = 0;
            final List<FlSpot> stepSpots = [];
            List<String> moods = [];

            for (int i = 0; i < docs.length; i++) {
              final d = docs[i].data() as Map<String, dynamic>;
              final steps = double.tryParse(d['steps'].toString()) ?? 0;
              final sleep = double.tryParse(d['sleep'].toString()) ?? 0;
              totalSteps += steps;
              totalSleep += sleep;
              stepSpots.add(FlSpot((docs.length - i).toDouble(), steps / 1000));
              moods.add(d['mood']?.toString() ?? "😊");
            }

            double avgSteps = docs.isEmpty ? 0 : totalSteps / docs.length;
            double avgSleep = docs.isEmpty ? 0 : totalSleep / docs.length;

            String moodReport = "";
            if (isPremium) {
              final happyCount =
                  moods.where((m) => m == "😊").length.toDouble();
              final sadCount = moods.where((m) => m == "😢").length.toDouble();
              moodReport = happyCount > sadCount
                  ? "You're mostly in a good mood! Keep it up 🌞"
                  : "Try to rest and stay positive 💚";
            }

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _weeklySummaryCard(avgSteps, avgSleep, stepSpots),
                  const SizedBox(height: 16),

                  // Show premium or upgrade banner below graph
                  if (isPremium)
                    _premiumInsights(avgSteps, avgSleep, moods, moodReport)
                  else
                    _upgradeToPremiumBanner(),

                  const SizedBox(height: 16),
                  _inputField(stepsController, "Steps walked today",
                      Icons.directions_walk),
                  const SizedBox(height: 16),
                  _inputField(sleepController, "Sleep hours", Icons.bedtime),
                  const SizedBox(height: 16),
                  _moodSelector(),
                  const SizedBox(height: 30),
                  loading
                      ? const CircularProgressIndicator(color: Colors.green)
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 60),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _saveData,
                          child: const Text("Save",
                              style: TextStyle(color: Colors.white)),
                        ),
                ],
              ),
            );
          },
        ),
),

    );
  }

  /// ✅ Separate clean Premium Insights widget
  Widget _premiumInsights(double avgSteps, double avgSleep, List<String> moods,
      String moodReport) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("🌟 Premium Insights",
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
          const SizedBox(height: 8),
          Text(
              "Average Sleep: ${avgSleep.toStringAsFixed(1)} hrs\n"
              "Average Steps: ${avgSteps.toStringAsFixed(0)}\n$moodReport",
              style: const TextStyle(fontSize: 14, height: 1.4)),
          const SizedBox(height: 8),
          const Text(
            "💡 Tip: Try walking 15 mins after dinner for better digestion!",
            style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          const Text("📈 Mood Trend",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    color: Colors.green,
                    belowBarData: BarAreaData(
                        show: true, color: Colors.green.withOpacity(0.15)),
                    spots: List.generate(moods.length, (i) {
                      double val;
                      switch (moods[i]) {
                        case "😊":
                          val = 4;
                          break;
                        case "😐":
                          val = 3;
                          break;
                        case "😢":
                          val = 2;
                          break;
                        case "😴":
                          val = 1;
                          break;
                        default:
                          val = 3;
                      }
                      return FlSpot(i.toDouble(), val);
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text("🧘‍♀️ Daily Motivation",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
          const SizedBox(height: 8),
          Text(
            _getDailyQuote(),
            style: const TextStyle(
                fontSize: 14,
                fontStyle: FontStyle.italic,
                color: Colors.black87),
          ),
        ],
      ),
    );
  }

  /// ✅ Banner for non-premium users
  Widget _upgradeToPremiumBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: Colors.green),
          const SizedBox(width: 10),
          const Expanded(
              child: Text("Unlock detailed mood trends & tips — Go Premium!",
                  style: TextStyle(fontSize: 14))),
          TextButton(
            onPressed: _goToPremiumScreen,
            child: const Text("Upgrade →",
                style: TextStyle(color: Colors.green)),
          )
        ],
      ),
    );
  }

  /// ✅ Daily motivational quote helper
  String _getDailyQuote() {
    final quotes = [
      "Health is wealth — take care of yourself 💚",
      "Small steps daily lead to big results 🌿",
      "Rest well, eat right, move more 🌞",
      "Stay hydrated and smile often 😊",
      "Discipline is the best form of self-love 💪",
      "Every day is a chance to get stronger 🌸",
      "Take care of your body; it's your only home 🏡"
    ];
    final index = DateTime.now().day % quotes.length;
    return quotes[index];
  }

  // ---- existing unchanged widgets ----
  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.insert_chart_outlined,
              color: Colors.green, size: 80),
          const SizedBox(height: 20),
          const Text("No data yet — start by adding your steps and sleep!",
              style: TextStyle(color: Colors.grey, fontSize: 16),
              textAlign: TextAlign.center),
          const SizedBox(height: 40),
          _inputField(
              stepsController, "Steps walked today", Icons.directions_walk),
          const SizedBox(height: 16),
          _inputField(sleepController, "Sleep hours", Icons.bedtime),
          const SizedBox(height: 16),
          _moodSelector(),
          const SizedBox(height: 30),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 60),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _saveData,
            child:
                const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _weeklySummaryCard(
      double avgSteps, double avgSleep, List<FlSpot> stepSpots) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("📊 Weekly Summary",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.green)),
          const SizedBox(height: 12),
          _progressRow("Average Steps", avgSteps, 10000,
              Icons.directions_walk, Colors.green),
          const SizedBox(height: 10),
          _progressRow("Average Sleep (hrs)", avgSleep, 8, Icons.bedtime,
              Colors.blue),
          const SizedBox(height: 16),
          SizedBox(height: 150, child: _miniChart(stepSpots)),
        ],
      ),
    );
  }

  Widget _progressRow(
      String title, double value, double max, IconData icon, Color color) {
    double progress = (value / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500)),
            const Spacer(),
            Text(value.toStringAsFixed(1),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey[200],
          color: color,
          minHeight: 8,
          borderRadius: BorderRadius.circular(10),
        ),
      ],
    );
  }

  Widget _miniChart(List<FlSpot> spots) {
    return LineChart(
      LineChartData(
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.green,
            dotData: FlDotData(show: false),
            belowBarData:
                BarAreaData(show: true, color: Colors.green.withOpacity(0.15)),
          )
        ],
      ),
    );
  }

  Widget _inputField(TextEditingController c, String hint, IconData icon) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: hint,
        prefixIcon: Icon(icon, color: Colors.green),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _moodSelector() {
    final moods = ["😊", "😐", "😢", "😴"];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: moods
          .map(
            (m) => GestureDetector(
              onTap: () => setState(() => mood = m),
              child: CircleAvatar(
                radius: 26,
                backgroundColor:
                    mood == m ? Colors.green[100] : Colors.grey[200],
                child: Text(m, style: const TextStyle(fontSize: 24)),
              ),
            ),
          )
          .toList(),
    );
  }
}
