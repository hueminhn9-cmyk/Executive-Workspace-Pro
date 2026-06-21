import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/task_provider.dart';
import 'providers/user_provider.dart';
import 'providers/personal_event_provider.dart';
import 'views/login_screen.dart';
import 'views/workspace_select_screen.dart';
import 'models/user_model.dart';
import 'services/firebase_service.dart' as custom_service;
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Firebase
  try {
    await Firebase.initializeApp();
    debugPrint('✅ Firebase initialized successfully');
  } catch (e) {
    debugPrint('❌ Firebase init error: $e');
  }

  // Khởi tạo Notification Service (bao gồm timezone)
  await NotificationService.init();

  // Kiểm tra session đăng nhập đã lưu
  final prefs = await SharedPreferences.getInstance();
  final String? savedEmail = prefs.getString('session_email');
  final String? savedPassword = prefs.getString('session_password');

  User? loggedInUser;
  if (savedEmail != null && savedPassword != null) {
    final firebaseService = custom_service.FirebaseService();
    loggedInUser = await firebaseService.checkLogin(savedEmail, savedPassword);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => PersonalEventProvider()),
      ],
      child: MyApp(initialUser: loggedInUser),
    ),
  );
}

class MyApp extends StatelessWidget {
  final User? initialUser;
  const MyApp({super.key, this.initialUser});

  @override
  Widget build(BuildContext context) {
    if (initialUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Restore user session
        Provider.of<UserProvider>(context, listen: false).setUser(
          initialUser!.fullName,
          initialUser!.email,
          avatarUrl: initialUser!.avatarUrl,
          jobTitle: initialUser!.jobTitle,
          department: initialUser!.department,
          bio: initialUser!.bio,
          phoneNumber: initialUser!.phoneNumber,
        );

        // Khởi tạo personal events listener
        Provider.of<PersonalEventProvider>(context, listen: false)
            .initEventsListener(initialUser!.email);
      });
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Executive Workspace Pro',
      theme: ThemeData(
        primaryColor: const Color(0xFF1A237E),
        scaffoldBackgroundColor: const Color(0xFFF4F7FE),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A237E),
          brightness: Brightness.light,
        ),
        useMaterial3: false,
      ),
      home: initialUser != null
          ? const WorkspaceSelectScreen()
          : const LoginScreen(),
    );
  }
}