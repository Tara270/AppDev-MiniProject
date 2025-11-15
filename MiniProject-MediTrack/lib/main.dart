import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'utils/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/add_medicine_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/health_tracker_screen.dart';
import 'screens/water_reminder_screen.dart';
import 'screens/diet_tips_screen.dart';
import 'screens/medicine_reports_screen.dart';
import 'services/notification_service.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/help_support_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/subscription_screen.dart';
import 'test_notification_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialization
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Notification setup
  await NotificationService.initialize();

  // Show a test notification after launch
  Future.delayed(const Duration(seconds: 3), () {
    NotificationService.showInstantNotification(
      "🔔 Notifications Active",
      "Your MediTrack reminders are ready to go!",
    );
  });

  runApp(const MediTrackApp());
}

class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediTrack',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => SplashScreen(),
        '/login': (context) => LoginScreen(),
        '/signup': (context) => SignupScreen(),
        '/home': (context) => HomeScreen(),
        '/addMedicine': (context) => AddMedicineScreen(),
        '/calendar': (context) => CalendarScreen(),
        '/profile': (context) => ProfileScreen(),
        '/health': (context) => HealthTrackerScreen(),
        '/water': (context) => WaterReminderScreen(),
        '/diet': (context) => DietTipsScreen(),
        '/reports': (context) => MedicineReportsScreen(),
        '/selfcare': (context) => const SelfCareScreen(),
        '/editProfile': (context) => const EditProfileScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/helpSupport': (context) => const HelpSupportScreen(),
        '/privacyPolicy': (context) => const PrivacyPolicyScreen(),
        '/subscription': (context) => const ManageSubscriptionScreen(),
        '/notificationTest': (context) => const NotificationTestScreen(),
      },
    );
  }
}
