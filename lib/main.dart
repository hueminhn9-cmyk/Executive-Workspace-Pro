import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/task_provider.dart';
import 'providers/user_provider.dart';
import 'views/login_screen.dart';
import 'views/workspace_select_screen.dart';
import 'models/user_model.dart';
import 'services/firebase_service.dart' as custom_service;
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize centralized local notifications service
  await NotificationService.init();

  // Check SharedPreferences for active login session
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
        Provider.of<UserProvider>(context, listen: false)
            .setUser(
              initialUser!.fullName,
              initialUser!.email,
              avatarUrl: initialUser!.avatarUrl,
              jobTitle: initialUser!.jobTitle,
              department: initialUser!.department,
              bio: initialUser!.bio,
              phoneNumber: initialUser!.phoneNumber,
            );
      });
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Executive Workspace Pro',
      theme: ThemeData(
        primaryColor: const Color(0xFF1A237E),
        scaffoldBackgroundColor: const Color(0xFFF4F7FE),
      ),
      // Auto-bypass login screen thẳng tới màn hình chọn nhóm riêng lẻ
      home: initialUser != null ? const WorkspaceSelectScreen() : const LoginScreen(),
    );
  }
}