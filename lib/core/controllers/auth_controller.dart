import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Authentication Controller
/// 
/// Responsibilities:
/// - Manage authentication state
/// - Fetch user profile with role from Firestore
/// - Expose getters for UI consumption
/// 
/// Does NOT:
/// - Perform navigation (handled by AuthWrapper)
/// - Make routing decisions
class AuthController extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _user;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _initialize();
  }

  // ==================== GETTERS ====================

  /// Current user model with role information
  UserModel? get user => _user;

  /// Check if user is authenticated
  bool get isAuthenticated => _user != null;

  /// Check if user is admin
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Check if user is regular user
  bool get isUser => _user?.isUser ?? false;

  /// Check if controller is initialized
  bool get isInitialized => _isInitialized;

  /// Check if operation is loading
  bool get isLoading => _isLoading;

  /// Get error message
  String? get errorMessage => _errorMessage;

  // User info getters
  String get username => _user?.username ?? '';
  String get email => _user?.email ?? '';
  String get userId => _user?.uid ?? '';
  UserRole get userRole => _user?.role ?? UserRole.user;

  // ==================== INITIALIZATION ====================

  /// Initialize auth controller and listen to auth state changes
  void _initialize() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  /// Handle auth state changes
  /// Fetches user profile with role from Firestore
  Future<void> _onAuthStateChanged(firebase_auth.User? firebaseUser) async {
    if (firebaseUser == null) {
      // User logged out
      _user = null;
      _isInitialized = true;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    try {
      // Fetch user profile with role from Firestore
      final userProfile = await _authService.getUserProfile(firebaseUser.uid);

      if (userProfile == null) {
        // User document doesn't exist - shouldn't happen with proper registration
        // But handle gracefully for backward compatibility
        _errorMessage = 'User profile not found. Please contact support.';
        _user = null;
        _isInitialized = true;
        notifyListeners();
        return;
      }

      _user = userProfile;

      _errorMessage = null;
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load user profile: ${e.toString()}';
      _user = null;
      _isInitialized = true;
      notifyListeners();
    }
  }

  // ==================== SIGN IN ====================

  /// Sign in with email and password
  /// Fetches user profile with role from Firestore after authentication
  /// Returns true on success, false on failure
  Future<bool> signInWithEmail(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();

      final userModel = await _authService.loginWithEmailPassword(
        email: email,
        password: password,
      );

      if (userModel != null) {
        // User will be set automatically by auth state listener
        _setLoading(false);
        return true;
      }

      _setLoading(false);
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  /// Sign in with Google
  /// Fetches user profile with role from Firestore after authentication
  Future<bool> signInWithGoogle() async {
    try {
      _setLoading(true);
      _clearError();

      // Note: Implement Google sign-in in AuthService if needed
      // For now, this is a placeholder
      _setError('Google sign-in not implemented yet');
      _setLoading(false);
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ==================== REGISTER ====================

  /// Register new user
  /// Creates Firebase Auth user + Firestore user document with role = "user"
  Future<bool> register({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final userModel = await _authService.registerWithEmailPassword(
        email: email,
        password: password,
        username: username,
      );

      if (userModel != null) {
        // User will be set automatically by auth state listener
        _setLoading(false);
        return true;
      }

      _setLoading(false);
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ==================== SIGN OUT ====================

  /// Sign out current user


  Future<void> logout() async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.logout();
      _user = null;

      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
    }
  }

  // ==================== PASSWORD ====================

  /// Send password reset email
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.sendPasswordResetEmail(email);

      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  /// Change password
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }



  // ==================== HELPERS ====================

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  /// Clear error (for UI)
  void clearError() {
    _clearError();
    notifyListeners();
  }

  /// Refresh user profile
  Future<void> refreshUserProfile() async {
    if (_user == null) return;

    try {
      final updatedProfile = await _authService.getUserProfile(_user!.uid);
      if (updatedProfile != null) {
        _user = updatedProfile;
        notifyListeners();
      }
    } catch (e) {
      _setError('Failed to refresh profile: ${e.toString()}');
    }
  }
}
