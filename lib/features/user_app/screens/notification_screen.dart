import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/notification_model.dart';
import 'comic_detail_screen.dart';

/// Notification Screen - displays user notifications with realtime updates
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final NotificationService _notificationService = NotificationService();

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final currentUserId = authController.user?.uid;

    if (currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Thông báo'),
          centerTitle: true,
        ),
        body: const Center(
          child: Text('Vui lòng đăng nhập để xem thông báo'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        centerTitle: true,
        elevation: 0,
        actions: [
          StreamBuilder<int>(
            stream: _notificationService.getUnreadCount(currentUserId),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              return PopupMenuButton<String>(
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  child: const Icon(Icons.more_vert),
                ),
                onSelected: (value) => _handleMenuAction(value, currentUserId),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'mark_all_read',
                    child: Row(
                      children: [
                        Icon(Icons.done_all, size: 20,
                            color: unreadCount > 0 ? null : Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          'Đánh dấu tất cả đã đọc',
                          style: TextStyle(
                            color: unreadCount > 0 ? null : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete_read',
                    child: Row(
                      children: [
                        Icon(Icons.delete_sweep, size: 20, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Xóa đã đọc', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _notificationService.getNotificationsByUser(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Lỗi: ${snapshot.error}',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          final unreadCount = notifications.where((n) => !n.isRead).length;
          return _buildNotificationList(notifications, unreadCount, currentUserId);
        },
      ),
    );
  }

  /// Handle menu actions
  void _handleMenuAction(String action, String userId) async {
    switch (action) {
      case 'mark_all_read':
        await _notificationService.markAllAsRead(userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã đánh dấu tất cả là đã đọc'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        break;
      case 'delete_read':
        await _notificationService.deleteReadNotifications(userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã xóa các thông báo đã đọc'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        break;
    }
  }

  /// Build empty state UI
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Không có thông báo nào',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Các thông báo mới sẽ xuất hiện ở đây',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  /// Build notification list
  Widget _buildNotificationList(
    List<NotificationModel> notifications,
    int unreadCount,
    String userId,
  ) {
    return Column(
      children: [
        // Unread count header
        if (unreadCount > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.blue.withOpacity(0.1),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$unreadCount chưa đọc',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Notification list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return NotificationItem(
                notification: notification,
                onTap: () => _handleNotificationTap(notification, userId),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Handle notification tap
  void _handleNotificationTap(NotificationModel notification, String userId) async {
    // Mark as read if unread
    if (!notification.isRead) {
      await _notificationService.markAsRead(userId, notification.id);
    }

    // Handle based on type
    switch (notification.type) {
      case NotificationType.topup:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nạp tiền thành công!'),
            duration: Duration(seconds: 2),
          ),
        );
        break;
      case NotificationType.purchase:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mua truyện thành công!'),
            duration: Duration(seconds: 2),
          ),
        );
        break;
      case NotificationType.approved:
      case NotificationType.rejected:
        if (notification.comicId != null) {
          _showComicStatusDialog(notification);
        }
        break;
      case NotificationType.chapterUpdate:
        if (notification.comicId != null && notification.chapterId != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Thông báo: ${notification.title}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
      case NotificationType.system:
        _showSystemNotificationDetail(notification);
        break;
    }
  }

  /// Show comic approval/rejection status dialog
  void _showComicStatusDialog(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              notification.type == NotificationType.approved
                  ? Icons.check_circle
                  : Icons.cancel,
              color: notification.type == NotificationType.approved
                  ? Colors.green
                  : Colors.red,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(notification.title)),
          ],
        ),
        content: Text(notification.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          if (notification.comicId != null)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // Could navigate to comic detail here
              },
              child: const Text('Xem truyện'),
            ),
        ],
      ),
    );
  }

  /// Show system notification detail dialog
  void _showSystemNotificationDetail(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notification.title),
        content: Text(notification.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }
}

/// Notification item widget
class NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const NotificationItem({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: notification.isRead ? 0 : 1,
      color: notification.isRead ? Colors.grey[50] : Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notification icon
              _buildIcon(),
              const SizedBox(width: 12),
              // Notification content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Title
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.bold,
                              color: notification.isRead
                                  ? Colors.grey[700]
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        // Unread indicator
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Message
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Timestamp and type badge
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          notification.formattedTime,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _buildTypeBadge(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build notification icon based on type
  Widget _buildIcon() {
    IconData iconData;
    Color iconColor;
    Color backgroundColor;

    switch (notification.type) {
      case NotificationType.topup:
        iconData = Icons.account_balance_wallet;
        iconColor = Colors.green;
        backgroundColor = Colors.green.withOpacity(0.1);
        break;
      case NotificationType.purchase:
        iconData = Icons.shopping_cart;
        iconColor = Colors.purple;
        backgroundColor = Colors.purple.withOpacity(0.1);
        break;
      case NotificationType.chapterUpdate:
        iconData = Icons.menu_book;
        iconColor = Colors.blue;
        backgroundColor = Colors.blue.withOpacity(0.1);
        break;
      case NotificationType.approved:
        iconData = Icons.check_circle;
        iconColor = Colors.green;
        backgroundColor = Colors.green.withOpacity(0.1);
        break;
      case NotificationType.rejected:
        iconData = Icons.cancel;
        iconColor = Colors.red;
        backgroundColor = Colors.red.withOpacity(0.1);
        break;
      case NotificationType.system:
        iconData = Icons.campaign;
        iconColor = Colors.orange;
        backgroundColor = Colors.orange.withOpacity(0.1);
        break;
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        iconData,
        color: iconColor,
        size: 24,
      ),
    );
  }

  /// Build type badge
  Widget _buildTypeBadge() {
    Color badgeColor;
    String badgeText;

    switch (notification.type) {
      case NotificationType.topup:
        badgeColor = Colors.green;
        badgeText = 'Nạp tiền';
        break;
      case NotificationType.purchase:
        badgeColor = Colors.purple;
        badgeText = 'Mua truyện';
        break;
      case NotificationType.chapterUpdate:
        badgeColor = Colors.blue;
        badgeText = 'Chương mới';
        break;
      case NotificationType.approved:
        badgeColor = Colors.green;
        badgeText = 'Đã duyệt';
        break;
      case NotificationType.rejected:
        badgeColor = Colors.red;
        badgeText = 'Bị từ chối';
        break;
      case NotificationType.system:
        badgeColor = Colors.orange;
        badgeText = 'Hệ thống';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        badgeText,
        style: TextStyle(
          fontSize: 11,
          color: badgeColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
