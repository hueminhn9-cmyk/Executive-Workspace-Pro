import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

class UserProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  String _currentUserName = "Loading...";
  String _currentUserEmail = "";
  String _currentUserAvatarUrl = "";
  String _currentUserJobTitle = "Team Member";
  String _currentUserDepartment = "Engineering";
  String _currentUserBio = "Collaborating on Executive Workspace Pro";
  String _currentUserPhoneNumber = "";

  String get currentUserName => _currentUserName;
  String get currentUserEmail => _currentUserEmail;
  String get currentUserAvatarUrl => _currentUserAvatarUrl;
  String get currentUserJobTitle => _currentUserJobTitle;
  String get currentUserDepartment => _currentUserDepartment;
  String get currentUserBio => _currentUserBio;
  String get currentUserPhoneNumber => _currentUserPhoneNumber;

  // Nhận dữ liệu động hoàn toàn từ màn hình đăng nhập trả về
  void setUser(
    String name,
    String email, {
    String avatarUrl = '',
    String jobTitle = 'Team Member',
    String department = 'Engineering',
    String bio = 'Collaborating on Executive Workspace Pro',
    String phoneNumber = '',
  }) {
    _currentUserName = name.isNotEmpty ? name : "User Pro";
    _currentUserEmail = email;
    _currentUserAvatarUrl = avatarUrl;
    _currentUserJobTitle = jobTitle.isNotEmpty ? jobTitle : "Team Member";
    _currentUserDepartment = department.isNotEmpty ? department : "Engineering";
    _currentUserBio = bio.isNotEmpty ? bio : "Collaborating on Executive Workspace Pro";
    _currentUserPhoneNumber = phoneNumber;
    notifyListeners();
  }

  Future<bool> updateProfileSecure({
    required String currentPassword,
    required String newName,
    required String newPassword,
  }) async {
    try {
      bool isVerified = await _firebaseService.updateUserProfileWithVerification(
        email: _currentUserEmail,
        currentPassword: currentPassword,
        newName: newName,
        newPassword: newPassword,
      );

      if (isVerified) {
        _currentUserName = newName;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print("Error secure profile upgrade: $e");
      return false;
    }
  }

  Future<bool> updateProfileFull({
    required String currentPassword,
    required String newName,
    required String newPassword,
    required String avatarUrl,
    required String jobTitle,
    required String department,
    required String bio,
    required String phoneNumber,
  }) async {
    try {
      bool isVerified = await _firebaseService.updateUserProfileFull(
        email: _currentUserEmail,
        currentPassword: currentPassword,
        newName: newName,
        newPassword: newPassword,
        avatarUrl: avatarUrl,
        jobTitle: jobTitle,
        department: department,
        bio: bio,
        phoneNumber: phoneNumber,
      );

      if (isVerified) {
        _currentUserName = newName;
        _currentUserAvatarUrl = avatarUrl;
        _currentUserJobTitle = jobTitle;
        _currentUserDepartment = department;
        _currentUserBio = bio;
        _currentUserPhoneNumber = phoneNumber;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print("Error profile full upgrade: $e");
      return false;
    }
  }
}