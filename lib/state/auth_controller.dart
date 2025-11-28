import 'package:flutter/foundation.dart';
import '../data/models/user_model.dart';
import '../modules/auth/auth_service.dart';

/// Controller for managing authentication state
/// Listens to auth state changes and manages loading/error states
class AuthController extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;

  // Getters
  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;

  // Computed properties
  String get displayName => _user?.displayName ?? _user?.email ?? 'User';
  String get email => _user?.email ?? '';
  String? get photoURL => _user?.photoURL;
  String get uid => _user?.uid ?? '';

  AuthController() {
    _initialize();
  }

  /// Initialize auth controller and listen to auth state changes
  void _initialize() {
    _authService.authStateChanges().listen((user) {
      _user = user;
      _isInitialized = true;
      _errorMessage = null;
      notifyListeners();
    });
  }

  /// Sign in with email and password
  Future<bool> signInWithEmail(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();
      
      final user = await _authService.signInWithEmail(email, password);
      if (user != null) {
        _user = user;
        _setLoading(false);
        notifyListeners();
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

  /// Register with email and password
  Future<bool> registerWithEmail(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();
      
      final user = await _authService.registerWithEmail(email, password);
      if (user != null) {
        _user = user;
        _setLoading(false);
        notifyListeners();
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
  Future<bool> signInWithGoogle() async {
    try {
      _setLoading(true);
      _clearError();
      
      final user = await _authService.signInWithGoogle();
      if (user != null) {
        _user = user;
        _setLoading(false);
        notifyListeners();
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

  /// Sign in with Facebook
  Future<bool> signInWithFacebook() async {
    try {
      _setLoading(true);
      _clearError();
      
      final user = await _authService.signInWithFacebook();
      if (user != null) {
        _user = user;
        _setLoading(false);
        notifyListeners();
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

  /// Sign out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      _clearError();
      
      await _authService.signOut();
      _user = null;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Set loading state
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Set error message
  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Clear error manually (for UI)
  void clearError() {
    _clearError();
  }
}

