import 'package:cloud_firestore/cloud_firestore.dart';

/// User roles enum - strictly enforced
enum UserRole {
  user,
  author,
  admin;

  String get value => name;

  String get displayName {
    switch (this) {
      case UserRole.user:
        return 'Người dùng';
      case UserRole.author:
        return 'Tác giả';
      case UserRole.admin:
        return 'Quản trị viên';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.user, // Default to user if invalid
    );
  }
}

/// User model for authentication and profile
/// Stored in Firestore at /users/{uid}
class UserModel {
  final String uid;
  final String email;
  final String username;
  final String? avatarUrl;
  final UserRole role;
  final int coins ; // Default to 0 coins
  final DateTime createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.username,
    this.avatarUrl,
    required this.role,
    required this.coins,
    required this.createdAt,
    this.updatedAt,
  });

  /// Create UserModel from Firestore document
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return UserModel(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      username: data['username'] as String? ?? '',
      avatarUrl: data['avatarUrl'] as String?,
      role: UserRole.fromString(data['role'] as String? ?? 'user'),
      coins: data['coins'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Create UserModel from Map
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      email: map['email'] as String? ?? '',
      username: map['username'] as String? ?? '',
      avatarUrl: map['avatarUrl'] as String?,
      role: UserRole.fromString(map['role'] as String? ?? 'user'),
      coins: map['coins'] as int? ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'role': role.value, // Always stored as string
      'coins': coins,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  /// Check if user is admin
  bool get isAdmin => role == UserRole.admin;

  /// Check if user is regular user
  bool get isUser => role == UserRole.user;

  /// Copy with updated fields
  UserModel copyWith({
    String? uid,
    String? email,
    String? username,
    String? avatarUrl,
    UserRole? role,
    int? coins,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      coins: coins ?? this.coins,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Create empty user (for initialization)
  static UserModel empty() {
    return UserModel(
      uid: '',
      email: '',
      username: '',
      avatarUrl: null,
      role: UserRole.user,
      coins: 0,
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'UserModel(uid: $uid, email: $email, username: $username, role: ${role.value})';
  }
}




