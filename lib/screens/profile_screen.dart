
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'saved_screen.dart';
import 'chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String userName = 'Traveller';
  String userEmail = '';
  String userPhone = '';
  String? profileImagePath;

  bool notificationsEnabled = true;
  bool isLoading = true;

  final ImagePicker _picker = ImagePicker();

  static const String _photoKey = 'profile_photo_path';
  static const String _notificationKey = 'notifications_enabled';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Load customer profile details
  Future<void> _loadProfile() async {
    try {
      final name = await AuthService.getUserName();
      final email = await AuthService.getUserEmail();
      final phone = await AuthService.getUserPhone();

      final prefs = await SharedPreferences.getInstance();

      final savedPath = prefs.getString(_photoKey);
      final savedNotifications =
          prefs.getBool(_notificationKey) ?? true;

      String? validPath;

      if (savedPath != null && await File(savedPath).exists()) {
        validPath = savedPath;
      }

      if (!mounted) return;

      setState(() {
        userName = name;
        userEmail = email;
        userPhone = phone;
        profileImagePath = validPath;
        notificationsEnabled = savedNotifications;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // Select and save profile photo
  Future<void> _pickProfilePhoto() async {
    try {
      final XFile? selectedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (selectedImage == null) return;

      final directory = await getApplicationDocumentsDirectory();

      final extension = selectedImage.path.contains('.')
          ? selectedImage.path.split('.').last
          : 'jpg';

      final savedFile = File(
        '${directory.path}/profile_photo.$extension',
      );

      await File(selectedImage.path).copy(savedFile.path);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_photoKey, savedFile.path);

      if (!mounted) return;

      setState(() {
        profileImagePath = savedFile.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile photo updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update photo: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Edit complete customer profile
  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: userName);
    final emailController = TextEditingController(text: userEmail);
    final phoneController = TextEditingController(text: userPhone);

    final editFormKey = GlobalKey<FormState>();

    final updatedProfile = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Edit Profile',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: editFormKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your email';
                      }

                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(value.trim())) {
                        return 'Enter a valid email';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your phone number';
                      }

                      if (!RegExp(r'^\+?[0-9]{9,15}$')
                          .hasMatch(value.trim())) {
                        return 'Enter a valid phone number';
                      }

                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (editFormKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );

    if (updatedProfile == true) {
      try {
        await AuthService.updateUserProfile(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          phone: phoneController.text.trim(),
        );

        if (!mounted) return;

        setState(() {
          userName = nameController.text.trim();
          userEmail = emailController.text.trim();
          userPhone = phoneController.text.trim();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to update profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
  }

  // Open Saved Places
  void _openSavedPlaces() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SavedScreen(),
      ),
    );
  }

  // Settings
  Future<void> _openSettings() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    bool currentValue =
        prefs.getBool(_notificationKey) ?? true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Settings',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.primaryBlue,
                    ),
                    title: const Text(
                      'Notifications',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Receive travel updates and reminders',
                    ),
                    value: currentValue,
                    activeThumbColor: AppColors.primaryBlue,
                    onChanged: (value) async {
                      setDialogState(() {
                        currentValue = value;
                      });

                      await prefs.setBool(
                        _notificationKey,
                        value,
                      );

                      if (!mounted) return;

                      setState(() {
                        notificationsEnabled = value;
                      });
                    },
                  ),
                  const Divider(),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.info_outline,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text('App Name'),
                    subtitle: Text('RoamMe Travel Application'),
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.language,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text('Language'),
                    subtitle: Text('English'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Help and Support
  Future<void> _openHelpSupport() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Help & Support',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'How can we help you?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 15),

                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('How can I save a place?'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Open a destination and tap the bookmark '
                            'icon to save it to your Saved Places.',
                      ),
                    ),
                  ],
                ),

                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('How can I update my profile?'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Open My Profile, select Edit Profile, '
                            'update your information and tap Save Changes.',
                      ),
                    ),
                  ],
                ),

                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('How can I contact support?'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Use Customer Chat to communicate '
                            'with the support team.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext);

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Customer Chat'),
            ),
          ],
        );
      },
    );
  }

  // Logout
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryBlue,
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 15),

            // Profile Photo
            Stack(
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                    color: AppColors.iceBlue,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: profileImagePath != null
                        ? Image.file(
                      File(profileImagePath!),
                      width: 110,
                      height: 110,
                      fit: BoxFit.cover,
                    )
                        : const Icon(
                      Icons.person_rounded,
                      size: 65,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: _pickProfilePhoto,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Text(
              userName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Welcome to RoamMe!',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 18),

            // Customer details
            if (userEmail.isNotEmpty || userPhone.isNotEmpty)
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      if (userEmail.isNotEmpty)
                        _detailRow(
                          Icons.email_outlined,
                          userEmail,
                        ),
                      if (userEmail.isNotEmpty &&
                          userPhone.isNotEmpty)
                        const Divider(height: 20),
                      if (userPhone.isNotEmpty)
                        _detailRow(
                          Icons.phone_outlined,
                          userPhone,
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            _profileOption(
              icon: Icons.person_outline,
              title: 'Edit Profile',
              subtitle: 'Update your personal information',
              onTap: _editProfile,
            ),

            _profileOption(
              icon: Icons.bookmark_border,
              title: 'Saved Places',
              subtitle: 'View your favourite destinations',
              onTap: _openSavedPlaces,
            ),

            _profileOption(
              icon: Icons.settings_outlined,
              title: 'Settings',
              subtitle: 'Manage your app preferences',
              onTap: _openSettings,
            ),

            _profileOption(
              icon: Icons.help_outline,
              title: 'Help & Support',
              subtitle: 'Get assistance and contact support',
              onTap: _openHelpSupport,
            ),

            const SizedBox(height: 20),

            // Logout
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Profile details row
  static Widget _detailRow(
      IconData icon,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppColors.primaryBlue,
          size: 21,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  // Profile option card
  static Widget _profileOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppColors.iceBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppColors.primaryBlue,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textGrey,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: AppColors.textGrey,
        ),
        onTap: onTap,
      ),
    );
  }
}
