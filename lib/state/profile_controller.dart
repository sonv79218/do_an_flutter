import 'package:flutter/foundation.dart';
import '../modules/profile/profile_service.dart';

/// Controller for managing profile state and business logic
class ProfileController extends ChangeNotifier {
  final ProfileService _profileService = ProfileService();

  // State
  String _username = '';
  String _email = '';
  String? _avatarPath;
  bool _isLoading = false;
  bool _isSaving = false;

  // Getters
  String get username => _username;
  String get email => _email;
  String? get avatarPath => _avatarPath;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasAvatar => _avatarPath != null;

  ProfileController() {
    _loadUserInfo();
  }

  /// Load user information from SharedPreferences
  Future<void> _loadUserInfo() async {
    _isLoading = true;
    notifyListeners();

    try {
      _username = await _profileService.getUsername();
      _email = await _profileService.getEmail();
      _avatarPath = await _profileService.getAvatarPath();

      // Verify avatar file exists
      if (_avatarPath != null) {
        final exists = await _profileService.avatarExists(_avatarPath!);
        if (!exists) {
          _avatarPath = null;
          await _profileService.saveAvatarPath(null);
        }
      }
    } catch (e) {
      // Handle error silently or log it
      _username = 'User';
      _email = 'user@example.com';
      _avatarPath = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Update username
  Future<void> updateUsername(String newUsername) async {
    if (newUsername.trim().isEmpty) return;

    _isSaving = true;
    notifyListeners();

    try {
      await _profileService.saveUsername(newUsername.trim());
      _username = newUsername.trim();
    } catch (e) {
      // Handle error
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Update email
  Future<void> updateEmail(String newEmail) async {
    if (newEmail.trim().isEmpty) return;

    _isSaving = true;
    notifyListeners();

    try {
      await _profileService.saveEmail(newEmail.trim());
      _email = newEmail.trim();
    } catch (e) {
      // Handle error
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Save both username and email
  Future<void> saveUserInfo(String username, String email) async {
    _isSaving = true;
    notifyListeners();

    try {
      await Future.wait([
        _profileService.saveUsername(username.trim()),
        _profileService.saveEmail(email.trim()),
      ]);
      _username = username.trim();
      _email = email.trim();
    } catch (e) {
      // Handle error
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Pick image from gallery
  Future<bool> pickImageFromGallery() async {
    try {
      final path = await _profileService.pickImageFromGallery();
      if (path != null) {
        _avatarPath = path;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Delete avatar
  Future<void> deleteAvatar() async {
    try {
      await _profileService.deleteAvatar();
      _avatarPath = null;
      notifyListeners();
    } catch (e) {
      // Handle error
      rethrow;
    }
  }

  /// Refresh user info
  Future<void> refresh() async {
    await _loadUserInfo();
  }
}

