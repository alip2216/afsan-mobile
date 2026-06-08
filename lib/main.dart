import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/core/utils/date_formatter.dart';
import 'package:afsan_mobile/core/utils/notification_helper.dart';
import 'package:afsan_mobile/features/auth/controllers/auth_provider.dart';
import 'package:afsan_mobile/features/auth/views/login_view.dart';
import 'package:afsan_mobile/features/dashboard/controllers/queue_provider.dart';
import 'package:afsan_mobile/features/dashboard/controllers/prescription_provider.dart';
import 'package:afsan_mobile/features/dashboard/views/dashboard_view.dart';
import 'package:afsan_mobile/features/appointment/controllers/appointment_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Date Formatter (Indonesian locale)
  await DateFormatter.init();

  // 2. Initialize Local Notifications Alarm Handler
  await NotificationHelper.init();

  // 3. Initialize Firebase Messaging with fail-safe error block
  try {
    await Firebase.initializeApp();
    
    // Listen for FCM foreground messages and trigger local notification alerts
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        NotificationHelper.showInstantNotification(
          id: notification.hashCode,
          title: notification.title ?? 'Pemberitahuan Klinik AFSAN',
          body: notification.body ?? '',
        );
      }
    });
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => QueueProvider()),
        ChangeNotifierProvider(create: (_) => PrescriptionProvider()),
        ChangeNotifierProvider(create: (_) => AppointmentProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Afsan Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthSessionChecker(),
    );
  }
}

// Stateful checker to resolve active Sanctum session on boot
class AuthSessionChecker extends StatefulWidget {
  const AuthSessionChecker({super.key});

  @override
  State<AuthSessionChecker> createState() => _AuthSessionCheckerState();
}

class _AuthSessionCheckerState extends State<AuthSessionChecker> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isLoggedIn = await authProvider.tryAutoLogin();

    if (mounted) {
      if (isLoggedIn) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const DashboardView()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginView()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medical_services_rounded,
              size: 80,
              color: AppTheme.primaryDarkGreen,
            ),
            SizedBox(height: 24),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
            ),
          ],
        ),
      ),
    );
  }
}
