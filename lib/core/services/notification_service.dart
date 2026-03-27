import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:my_app/data/models/notification_model.dart';

/// Service class for notification operations
/// Handles Firestore CRUD operations for notifications
class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collectionName = 'notifications';

  /// Get reference to notifications collection
  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _firestore.collection(_collectionName);

  // ==================== CREATE ====================

  /// Create a new notification
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required NotificationType type,
    String? comicId,
    String? chapterId,
  }) async {
    try {
      final now = DateTime.now();
      final notification = NotificationModel(
        id: '', // Will be set by Firestore
        userId: userId,
        title: title,
        message: message,
        type: type,
        createdAt: now,
        isRead: false,
        comicId: comicId,
        chapterId: chapterId,
      );

      await _notificationsCollection.add(notification.toMap());
    } catch (e) {
      throw Exception('Failed to create notification: $e');
    }
  }

  /// Create approval notification for author
  Future<void> createApprovalNotification({
    required String authorId,
    required String comicTitle,
    required String comicId,
  }) async {
    await createNotification(
      userId: authorId,
      title: 'Truyện đã được duyệt! 🎉',
      message: 'Truyện "$comicTitle" của bạn đã được duyệt và hiển thị công khai.',
      type: NotificationType.approved,
      comicId: comicId,
    );
  }

  /// Create rejection notification for author
  Future<void> createRejectionNotification({
    required String authorId,
    required String comicTitle,
    required String comicId,
  }) async {
    await createNotification(
      userId: authorId,
      title: 'Truyện bị từ chối',
      message: 'Rất tiếc, truyện "$comicTitle" của bạn không được duyệt. Vui lòng chỉnh sửa và gửi lại.',
      type: NotificationType.rejected,
      comicId: comicId,
    );
  }

  // ==================== READ ====================

  /// Get all notifications for a specific user
  /// Returns stream for realtime updates
  Stream<List<NotificationModel>> getNotificationsByUser(String userId) {
    return _notificationsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get unread notification count for a user
  Stream<int> getUnreadCount(String userId) {
    return _notificationsCollection
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Get a single notification by ID
  Future<NotificationModel?> getNotificationById(String notificationId) async {
    try {
      final doc = await _notificationsCollection.doc(notificationId).get();
      if (!doc.exists) return null;
      return NotificationModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get notification: $e');
    }
  }

  // ==================== UPDATE ====================

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationsCollection.doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  /// Mark all notifications for a user as read
  Future<void> markAllAsRead(String userId) async {
    try {
      final querySnapshot = await _notificationsCollection
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to mark all notifications as read: $e');
    }
  }

  // ==================== DELETE ====================

  /// Delete a single notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationsCollection.doc(notificationId).delete();
    } catch (e) {
      throw Exception('Failed to delete notification: $e');
    }
  }

  /// Delete all read notifications for a user
  Future<void> deleteReadNotifications(String userId) async {
    try {
      final querySnapshot = await _notificationsCollection
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: true)
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete read notifications: $e');
    }
  }

  /// Delete all notifications for a user
  Future<void> deleteAllNotifications(String userId) async {
    try {
      final querySnapshot = await _notificationsCollection
          .where('userId', isEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete all notifications: $e');
    }
  }
}
