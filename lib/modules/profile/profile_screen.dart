import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../state/theme_controller.dart';
import '../../config/app_routes.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _username = 'sonv';
  String _email = 'sonv@example.com';
  String? _avatarPath;

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username') ?? 'sonv';
      _email = prefs.getString('email') ?? 'sonv@example.com';
      _avatarPath = prefs.getString('avatarPath');
      _usernameController.text = _username;
      _emailController.text = _email;
    });
  }

  Future<void> _saveUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', _usernameController.text);
    await prefs.setString('email', _emailController.text);
    if (_avatarPath != null) {
      await prefs.setString('avatarPath', _avatarPath!);
    }
    setState(() {
      _username = _usernameController.text;
      _email = _emailController.text;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('User info saved')),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _avatarPath = picked.path;
      });
    }
  }

  void _logout(BuildContext context) {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.remove_red_eye),
                title: const Text('View Photo'),
                onTap: () {
                  Navigator.pop(context);
                  if (_avatarPath != null) {
                    showDialog(
                      context: context,
                      builder: (_) => Dialog(
                        child: Image.file(File(_avatarPath!)),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Change Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Delete Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() {
                    _avatarPath = null;
                  });
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('avatarPath');
                },
              ),
            ],
          ),
        );
      },
    );
  }
  void _showAccountOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.remove_red_eye),
                title: const Text('View Photo'),
                onTap: () {
                  Navigator.pop(context);
                  if (_avatarPath != null) {
                    showDialog(
                      context: context,
                      builder: (_) => Dialog(
                        child: Image.file(File(_avatarPath!)),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Change Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Delete Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() {
                    _avatarPath = null;
                  });
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('avatarPath');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeController = Provider.of<ThemeController>(context);

    return Scaffold(

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar
            GestureDetector(
              onTap: _showAvatarOptions,
              child: CircleAvatar(
                radius: 50,
                backgroundImage: _avatarPath != null
                    ? FileImage(File(_avatarPath!))
                    : const AssetImage('assets/images/avatar_placeholder.jpg') as ImageProvider,
                child: _avatarPath == null
                    ? const Icon(Icons.person, size: 50)
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            // Username
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: 'Username',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Email
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Save button
            ElevatedButton(
              onPressed: _saveUserInfo,
              child: const Text('Save Info'),
            ),
            const SizedBox(height: 20),

            // Toggle theme
            ListTile(
              leading: const Icon(Icons.manage_accounts),
              title: const Text('Account Settings'),
              onTap: _showAccountOptions,

            ),
            // Toggle theme
            ListTile(
              leading: const Icon(Icons.color_lens),
              title: const Text('Toggle Theme'),
              trailing: Switch(
                value: themeController.themeMode == ThemeMode.dark,
                onChanged: (_) => themeController.toggleTheme(),
              ),
            ),

            // Logout
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}
