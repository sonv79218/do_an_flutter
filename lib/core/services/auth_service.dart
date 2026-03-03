import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
// lớp làm việc với firebase auth và firestore để quản lý user, role, coins, v.v
/// Authentication Service with role-based authorization
/// Handles Firebase Auth + Firestore user profile creation
/// 
/// Security:
/// - Users always get role = "user" on registration
/// - Admin role can ONLY be set manually via Firestore Console
/// - Client cannot modify role field
class AuthService {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthService({
    firebase_auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // ==================== GETTERS ====================

  /// Get current Firebase Auth user
  firebase_auth.User? get currentFirebaseUser => _firebaseAuth.currentUser;

  /// Get current user ID
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  /// Check if user is authenticated
  bool get isAuthenticated => _firebaseAuth.currentUser != null;

  /// Stream of auth state changes
  Stream<firebase_auth.User?> get authStateChanges =>
      _firebaseAuth.authStateChanges();

  // ==================== REGISTER ====================

  /// Register new user with email and password
  /// Automatically creates Firestore user document with role = "user"
  /// 
  /// Returns: UserModel on success, null on failure
  /// Throws: Exception with error message
  Future<UserModel?> registerWithEmailPassword({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      // 1. Create Firebase Auth user
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to create user account');
      }

      // 2. Create Firestore user document with role = "user"
      final userModel = UserModel(
        uid: firebaseUser.uid,
        email: email.trim(),
        username: username.trim(),
        role: UserRole.user, // ← Always "user" for registration
        coins: 0,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(firebaseUser.uid).set(
            userModel.toMap(),
            SetOptions(merge: false), // Don't merge, create new
          );

      // 3. Update Firebase Auth display name
      await firebaseUser.updateDisplayName(username.trim());

      return userModel;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  // ==================== LOGIN ====================

  /// Login with email and password
  /// Fetches user profile + role from Firestore after authentication
  /// 
  /// Returns: UserModel with role information
  /// Throws: Exception with error message
  Future<UserModel?> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      // 1. Authenticate with Firebase Auth
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Failed to sign in');
      }

      // 2. Fetch user profile + role from Firestore
      final userDoc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (!userDoc.exists) {
        // If user document doesn't exist, create it (backward compatibility)
        final userModel = UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? email.trim(),
          username: firebaseUser.displayName ?? 'User',
          role: UserRole.user,
          coins: 0,
          createdAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(firebaseUser.uid).set(
              userModel.toMap(),
            );

        return userModel;
      }

      return UserModel.fromFirestore(userDoc);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  // ==================== LOGOUT ====================

  /// Sign out current user
  Future<void> logout() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw Exception('Logout failed: ${e.toString()}');
    }
  }

  // ==================== USER PROFILE ====================

  /// Get user profile from Firestore
  /// Returns null if document doesn't exist
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();

      if (!doc.exists) return null;

      return UserModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get user profile: ${e.toString()}');
    }
  }

  /// Stream of user profile changes
  Stream<UserModel?> userProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// Get current user profile
  Future<UserModel?> getCurrentUserProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    return getUserProfile(uid);
  }

  // ==================== PASSWORD ====================

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Change password for current user
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.email == null) {
        throw Exception('No user logged in');
      }

      // Re-authenticate before password change
      final credential = firebase_auth.EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ==================== ERROR HANDLING ====================

  /// Map Firebase Auth error codes to user-friendly Vietnamese messages
  /// Returns clean error message without "Exception:" prefix
  static String mapAuthErrorCode(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return 'Email không tồn tại';
      case 'wrong-password':
        return 'Mật khẩu không đúng';
      case 'invalid-email':
        return 'Email không hợp lệ';
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không đúng';
      case 'user-disabled':
        return 'Tài khoản đã bị vô hiệu hóa';
      case 'too-many-requests':
        return 'Bạn đã nhập sai quá nhiều lần. Vui lòng thử lại sau';
      case 'email-already-in-use':
        return 'Email này đã được đăng ký';
      case 'weak-password':
        return 'Mật khẩu quá yếu';
      case 'operation-not-allowed':
        return 'Thao tác này không được phép';
      case 'requires-recent-login':
        return 'Vui lòng đăng nhập lại để tiếp tục';
      case 'network-request-failed':
        return 'Lỗi kết nối mạng. Vui lòng kiểm tra internet';
      case 'popup-closed-by-user':
        return 'Cửa sổ đăng nhập đã bị đóng';
      default:
        return 'Đăng nhập thất bại. Vui lòng thử lại';
    }
  }

  /// Handle Firebase Auth exceptions - throws clean Vietnamese message
  Exception _handleAuthException(firebase_auth.FirebaseAuthException e) {
    final message = mapAuthErrorCode(e.code);
    return Exception(message);
  }

  // ==================== VALIDATION ====================

  /// Validate role for User app
  /// User app should ONLY allow users with role = "user"
  /// Returns true if user has "user" role, false otherwise
  static bool isValidUserRole(UserModel user) {
    return user.role == UserRole.user;
  }

  /// Validate if user should have access to User app
  static bool canAccessUserApp(UserModel user) {
    return user.role == UserRole.user;
  }
}




