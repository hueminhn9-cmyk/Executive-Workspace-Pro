import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';

class ProfileEditView extends StatefulWidget {
  const ProfileEditView({super.key});

  @override
  State<ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<ProfileEditView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _jobTitleCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _currentPasswordCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  String _selectedAvatar = '';
  bool _isLoading = false;

  final List<String> _avatarPresets = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=150',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?q=80&w=150',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=150',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?q=80&w=150',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?q=80&w=150',
  ];

  @override
  void initState() {
    super.initState();
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    _nameCtrl.text = userProvider.currentUserName;
    _jobTitleCtrl.text = userProvider.currentUserJobTitle;
    _deptCtrl.text = userProvider.currentUserDepartment;
    _bioCtrl.text = userProvider.currentUserBio;
    _phoneCtrl.text = userProvider.currentUserPhoneNumber;
    _selectedAvatar = userProvider.currentUserAvatarUrl;
    if (_selectedAvatar.isEmpty) {
      _selectedAvatar = _avatarPresets[0];
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _jobTitleCtrl.dispose();
    _deptCtrl.dispose();
    _bioCtrl.dispose();
    _phoneCtrl.dispose();
    _currentPasswordCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Choose Profile Photo",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A237E),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _avatarPresets.length,
                itemBuilder: (context, index) {
                  final avatar = _avatarPresets[index];
                  final isSelected = _selectedAvatar == avatar;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedAvatar = avatar;
                      });
                      Navigator.pop(context);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? const Color(0xFF1A237E) : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 32,
                        backgroundImage: NetworkImage(avatar),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_currentPasswordCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🛡️ Current password is required for security verification!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final success = await userProvider.updateProfileFull(
      currentPassword: _currentPasswordCtrl.text.trim(),
      newName: _nameCtrl.text.trim(),
      newPassword: _newPasswordCtrl.text.trim(),
      avatarUrl: _selectedAvatar,
      jobTitle: _jobTitleCtrl.text.trim(),
      department: _deptCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Profile updated successfully!"),
          backgroundColor: Color(0xFF1A237E),
        ),
      );
      Navigator.pop(context);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Incorrect current password! Verification failed."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      appBar: AppBar(
        title: const Text("Edit Professional Profile", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A237E),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar Header
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF1A237E), Color(0xFFE8EAF6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 54,
                        backgroundColor: Colors.white,
                        backgroundImage: _selectedAvatar.isNotEmpty ? NetworkImage(_selectedAvatar) : null,
                        child: _selectedAvatar.isEmpty
                            ? const Icon(Icons.person, size: 50, color: Color(0xFF1A237E))
                            : null,
                      ),
                    ),
                    GestureDetector(
                      onTap: _showAvatarPicker,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A237E),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  userProvider.currentUserEmail,
                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 24),

                // Form Fields
                CustomTextField(
                  controller: _nameCtrl,
                  labelText: "FULL NAME",
                  prefixIcon: Icons.person_outline,
                  validator: (val) => val == null || val.isEmpty ? "Name is required" : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _jobTitleCtrl,
                        labelText: "JOB TITLE",
                        prefixIcon: Icons.work_outline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        controller: _deptCtrl,
                        labelText: "DEPARTMENT",
                        prefixIcon: Icons.business_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneCtrl,
                  labelText: "PHONE NUMBER",
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_android_outlined,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _bioCtrl,
                  labelText: "SHORT BIO",
                  prefixIcon: Icons.description_outlined,
                ),
                const SizedBox(height: 24),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "SECURITY VERIFICATION",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A237E),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _currentPasswordCtrl,
                  labelText: "CURRENT PASSWORD (*)",
                  obscureText: true,
                  prefixIcon: Icons.lock_outline,
                  hintText: "Enter password to verify save",
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _newPasswordCtrl,
                  labelText: "NEW PASSWORD (OPTIONAL)",
                  obscureText: true,
                  prefixIcon: Icons.lock_reset_outlined,
                  hintText: "Leave blank to keep same",
                ),
                const SizedBox(height: 32),

                CustomButton(
                  text: "SAVE PROFESSIONAL PROFILE",
                  isLoading: _isLoading,
                  onPressed: _saveProfile,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
