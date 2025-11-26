import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';

/// Service class for handling profile-related data persistence
/// Uses SharedPreferences for user info and local file storage for avatar
class ProfileService {
  // SharedPreferences keys
  static const String _keyUsername = 'profile_username';
  static const String _keyEmail = 'profile_email';
  static const String _keyAvatarPath = 'profile_avatar_path';

  // Default values
  static const String _defaultUsername = 'User';
  static const String _defaultEmail = 'user@example.com';

  /// Load username from SharedPreferences
  Future<String> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUsername) ?? _defaultUsername;
  }

  /// Load email from SharedPreferences
  Future<String> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail) ?? _defaultEmail;
  }

  /// Load avatar path from SharedPreferences
  Future<String?> getAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAvatarPath);
  }

  /// Save username to SharedPreferences
  Future<void> saveUsername(String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsername, username);
  }

  /// Save email to SharedPreferences
  Future<void> saveEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyEmail, email);
  }

  /// Save avatar path to SharedPreferences
  Future<void> saveAvatarPath(String? path) async {
    final prefs = await SharedPreferences.getInstance();
    if (path != null) {
      await prefs.setString(_keyAvatarPath, path);
    } else {
      await prefs.remove(_keyAvatarPath);
    }
  }

  /// Pick image from gallery and save to app directory
  Future<String?> pickImageFromGallery() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null) return null;

      // Get app documents directory
      final directory = await getApplicationDocumentsDirectory();
      final avatarDir = Directory('${directory.path}/avatars');
      
      // Create directory if it doesn't exist
      if (!await avatarDir.exists()) {
        await avatarDir.create(recursive: true);
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'avatar_$timestamp.jpg';
      final savedPath = '${avatarDir.path}/$fileName';

      // Copy file to app directory
      final savedFile = File(savedPath);
      await File(pickedFile.path).copy(savedPath);

      // Delete old avatar if exists
      final oldPath = await getAvatarPath();
      if (oldPath != null && oldPath != savedPath) {
        try {
          final oldFile = File(oldPath);
          if (await oldFile.exists()) {
            await oldFile.delete();
          }
        } catch (e) {
          // Ignore errors when deleting old file
        }
      }

      // Save new path
      await saveAvatarPath(savedPath);
      return savedPath;
    } catch (e) {
      return null;
    }
  }

  /// Delete avatar image and remove from SharedPreferences
  Future<void> deleteAvatar() async {
    final avatarPath = await getAvatarPath();
    if (avatarPath != null) {
      try {
        final file = File(avatarPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        // Ignore errors when deleting file
      }
      await saveAvatarPath(null);
    }
  }

  /// Check if avatar file exists
  Future<bool> avatarExists(String path) async {
    try {
      final file = File(path);
      return await file.exists();
    } catch (e) {
      return false;
    }
  }
}

