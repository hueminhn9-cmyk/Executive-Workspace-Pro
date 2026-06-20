import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../providers/user_provider.dart';
import 'register_screen.dart';
import 'workspace_select_screen.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  void _handleLogin() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      setState(() { _error = "Please fill in all fields."; });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await _firebaseService.checkLogin(
          _emailController.text.trim(),
          _passwordController.text.trim()
      );

      setState(() { _isLoading = false; });

      if (user != null) {
        if (mounted) {
          // Nạp dữ liệu tên thật và email động từ Firebase lên tầng Provider quản lý toàn cục
          Provider.of<UserProvider>(context, listen: false).setUser(
              user.fullName,
              _emailController.text.trim(),
              avatarUrl: user.avatarUrl,
              jobTitle: user.jobTitle,
              department: user.department,
              bio: user.bio,
              phoneNumber: user.phoneNumber,
          );

          // Điều hướng chuẩn: Sang trang chọn Nhóm tổng quan cá nhân riêng lẻ trước
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const WorkspaceSelectScreen())
          );
        }
      } else {
        setState(() { _error = "Invalid email or password!"; });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = "Connection error. Please try again later.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Welcome Back", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                const SizedBox(height: 32),
                CustomTextField(
                  controller: _emailController,
                  labelText: "EMAIL ADDRESS",
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  labelText: "PASSWORD",
                  obscureText: true,
                  prefixIcon: Icons.lock_outline,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
                const SizedBox(height: 32),
                CustomButton(
                  text: "LOG IN",
                  isLoading: _isLoading,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account? ", style: TextStyle(color: Colors.grey[600])),
                    GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen())),
                        child: const Text("Sign Up", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E)))
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}