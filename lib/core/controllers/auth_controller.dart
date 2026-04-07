import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Save FCM token to Firestore for a user
/// Uses merge: true to avoid overwriting other fields
Future<void> saveFcmToken(String userId) async {
  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) {
      print('[FCM] No token available');
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .set({'fcmToken': token}, SetOptions(merge: true));

    print('[FCM] Token saved for user: $userId');
  } catch (e) {
    print('[FCM] Error saving token: $e');
  }
}

/// Listen for FCM token refresh and update Firestore
/// Call this once when app starts
void listenForFcmTokenRefresh(String userId) {
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    print('[FCM] Token refreshed');
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .set({'fcmToken': newToken}, SetOptions(merge: true));
    print('[FCM] Refreshed token saved for user: $userId');
  });
}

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
// khi đc khởi tạo sẽ chạy hàm _initialize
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
  String? get avatarUrl => _user?.avatarUrl;
  UserRole get userRole => _user?.role ?? UserRole.user;

  // khi nào trạng thái auth thay đổi (đăng nhập, đăng xuất) thì sẽ gọi hàm _onAuthStateChanged để cập nhật thông tin user
  void _initialize() {
    // Firebase sẽ emit User? khi có thay đổi.
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }


  Future<void> _onAuthStateChanged(firebase_auth.User? firebaseUser) async {
    // nếu đọc được firebaseUser là null thì có nghĩa là user đã đăng xuất hoặc chưa đăng nhập, lúc này
    // ta sẽ set _user = null và _isInitialized = true để thông báo rằng controller đã sẵn sàng nhưng không có user nào đăng nhập
    if (firebaseUser == null) {
      // User logged out
      _user = null;
      _isInitialized = true;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    // nêu firebaseUser không null thì có nghĩa là user đã đăng nhập,
    // lúc này ta sẽ fetch thông tin user từ Firestore để lấy role và các thông tin khác
    try {
      final userProfile = await _authService.getUserProfile(firebaseUser.uid);
      // nếu không tìm thấy document user trong Firestore thì có thể là do user đã đăng nhập nhưng chưa có profile (ví dụ: user được tạo trực tiếp từ Firebase Console mà không qua registration flow),
      // ta sẽ xử lý trường hợp này bằng cách hiển thị lỗi và không set user
      if (userProfile == null) {
        _errorMessage = 'Tài khoản không tồn tại. Vui lòng liên hệ hỗ trợ.';
        _user = null;
        _isInitialized = true;
        notifyListeners();
        return;
      }

      // nếu tìm thấy profile thì set user và thông báo đã khởi tạo xong
      _user = userProfile;
      _errorMessage = null;
      _isInitialized = true;
      notifyListeners();

      // Save FCM token to Firestore
      await saveFcmToken(firebaseUser.uid);
      // Listen for token refresh
      listenForFcmTokenRefresh(firebaseUser.uid);
    } catch (e) {
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : 'Lỗi tải thông tin người dùng';
      _setError(cleanMessage);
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
      // Clean error message - remove "Exception: " prefix
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : errorMsg;
      _setError(cleanMessage);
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
      // Clean error message
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : 'Lỗi làm mới thông tin';
      _setError(cleanMessage);
    }
  }

  // ==================== AVATAR ====================

  /// Update user's avatar URL in Firestore and refresh local state.
  Future<bool> updateAvatarUrl(String avatarUrl) async {
    if (_user == null) return false;

    try {
      _setLoading(true);
      _clearError();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .update({
        'avatarUrl': avatarUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update local state
      _user = _user!.copyWith(avatarUrl: avatarUrl);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      final errorMsg = e.toString();
      final cleanMessage = errorMsg.startsWith('Exception: ')
          ? errorMsg.substring(11)
          : 'Lỗi cập nhật ảnh đại diện';
      _setError(cleanMessage);
      _setLoading(false);
      return false;
    }
  }
}
