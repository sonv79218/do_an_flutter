import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

/// User Service for user profile management
/// Handles CRUD operations on user documents in Firestore
/// 
/// Security:
/// - Users can only read/write their own profile
/// - Role field is READ-ONLY for users (enforced by Firestore rules)
/// - Admin role assignment must be done manually via Console
class UserService {
  final FirebaseFirestore _firestore;

  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ==================== READ ====================

  /// Get user profile by UID
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();

      if (!doc.exists) return null;

      return UserModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get user profile: ${e.toString()}');
    }
  }

  /// Stream of user profile
  Stream<UserModel?> getUserProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  // ==================== UPDATE ====================

  /// Update user profile
  /// Note: Role field CANNOT be updated by users (enforced by Firestore rules)
  Future<void> updateUserProfile({
    required String uid,
    String? username,
    String? email,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'updatedAt': Timestamp.now(),
      };

      if (username != null && username.trim().isNotEmpty) {
        updates['username'] = username.trim();
      }

      if (email != null && email.trim().isNotEmpty) {
        updates['email'] = email.trim();
      }

      await _firestore.collection('users').doc(uid).update(updates);
    } catch (e) {
      throw Exception('Failed to update profile: ${e.toString()}');
    }
  }

  /// Update username only
  Future<void> updateUsername(String uid, String username) async {
    try {
      if (username.trim().isEmpty) {
        throw Exception('Username cannot be empty');
      }

      await _firestore.collection('users').doc(uid).update({
        'username': username.trim(),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update username: ${e.toString()}');
    }
  }

  // ==================== DELETE ====================

  /// Delete user profile
  /// Should be used carefully - consider soft delete instead
  Future<void> deleteUserProfile(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).delete();
    } catch (e) {
      throw Exception('Failed to delete profile: ${e.toString()}');
    }
  }

  // ==================== ROLE MANAGEMENT ====================

  /// Update user role (for admin use)
  Future<void> updateUserRole(String uid, UserRole newRole) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'role': newRole.value,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update user role: ${e.toString()}');
    }
  }

  /// Grant author role to a user
  Future<void> grantAuthorRole(String uid) async {
    await updateUserRole(uid, UserRole.author);
  }

  /// Remove author role from a user (revert to user)
  Future<void> removeAuthorRole(String uid) async {
    await updateUserRole(uid, UserRole.user);
  }

  /// Get all users (for admin management)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get all users: ${e.toString()}');
    }
  }

  /// Stream of all users
  Stream<List<UserModel>> getAllUsersStream() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  // ==================== VALIDATION ====================

  /// Check if username is available
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final query = await _firestore
          .collection('users')
          .where('username', isEqualTo: username.trim())
          .limit(1)
          .get();

      return query.docs.isEmpty;
    } catch (e) {
      throw Exception('Failed to check username: ${e.toString()}');
    }
  }

  /// Validate username format
  static bool isValidUsername(String username) {
    if (username.trim().isEmpty) return false;
    if (username.length < 3) return false;
    if (username.length > 30) return false;

    // Allow letters, numbers, underscore, hyphen
    final regex = RegExp(r'^[a-zA-Z0-9_-]+$');
    return regex.hasMatch(username);
  }

  // ==================== STATS ====================

  /// Get user statistics (optional feature)
  Future<Map<String, dynamic>> getUserStats(String uid) async {
    try {
      // This is a placeholder - implement based on your needs
      // Example: reading history, favorites count, etc.
      return {
        'uid': uid,
        'totalReadingTime': 0,
        'favoritesCount': 0,
        'readChaptersCount': 0,
      };
    } catch (e) {
      throw Exception('Failed to get user stats: ${e.toString()}');
    }
  }
}




