import 'package:cloud_firestore/cloud_firestore.dart';

/// Notification type enum
enum NotificationType {
  system,
  payment,
  chapterUpdate,
  approved,
  rejected,
}

/// Extension to get display properties for notification type
extension NotificationTypeExtension on NotificationType {
  String get displayName {
    switch (this) {
      case NotificationType.system:
        return 'Thông báo';
      case NotificationType.payment:
        return 'Thanh toán';
      case NotificationType.chapterUpdate:
        return 'Chương mới';
      case NotificationType.approved:
        return 'Đã duyệt';
      case NotificationType.rejected:
        return 'Bị từ chối';
    }
  }

  String get iconName {
    switch (this) {
      case NotificationType.system:
        return 'campaign';
      case NotificationType.payment:
        return 'payments';
      case NotificationType.chapterUpdate:
        return 'menu_book';
      case NotificationType.approved:
        return 'check_circle';
      case NotificationType.rejected:
        return 'cancel';
    }
  }
}

/// Notification model for app notifications
class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? comicId;
  final String? chapterId;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.comicId,
    this.chapterId,
  });

  /// Create NotificationModel from Firestore document
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      message: data['message'] as String? ?? '',
      type: _typeFromString(data['type'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
      comicId: data['comicId'] as String?,
      chapterId: data['chapterId'] as String?,
    );
  }

  /// Create NotificationModel from Map
  factory NotificationModel.fromMap(Map<String, dynamic> map, String id) {
    return NotificationModel(
      id: id,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      type: _typeFromString(map['type'] as String?),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: map['isRead'] as bool? ?? false,
      comicId: map['comicId'] as String?,
      chapterId: map['chapterId'] as String?,
    );
  }

  /// Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'message': message,
      'type': type.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
      'comicId': comicId,
      'chapterId': chapterId,
    };
  }

  /// Copy with updated fields
  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    String? comicId,
    String? chapterId,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      comicId: comicId ?? this.comicId,
      chapterId: chapterId ?? this.chapterId,
    );
  }

  /// Convert notification type from string
  static NotificationType _typeFromString(String? type) {
    switch (type) {
      case 'payment':
        return NotificationType.payment;
      case 'chapterUpdate':
        return NotificationType.chapterUpdate;
      case 'approved':
        return NotificationType.approved;
      case 'rejected':
        return NotificationType.rejected;
      default:
        return NotificationType.system;
    }
  }

  /// Format timestamp for display
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Vừa xong';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }
}
