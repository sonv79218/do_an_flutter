import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/chapter_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/chapter.dart';
import '../../../data/models/notification_model.dart';

/// Screen for admins to manage chapter approvals
/// Shows all pending chapters from authors
/// Only accessible by admin users
class ManageChapterApprovalsScreen extends StatelessWidget {
  const ManageChapterApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Role guard - only allow admin access
    final authController = context.watch<AuthController>();
    final isAdmin = authController.userRole == UserRole.admin;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Duyệt chương'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.no_accounts,
                size: 80,
                color: Colors.red[300],
              ),
              const SizedBox(height: 16),
              const Text(
                'Không có quyền truy cập',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Chỉ quản trị viên mới có thể truy cập trang này',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final chapterService = ChapterService();

    return Scaffold(
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: chapterService.getAllPendingChapters(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Lỗi: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final pendingChapters = snapshot.data ?? [];

          if (pendingChapters.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: Colors.green[400],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Không có chương chờ duyệt',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tất cả chương đã được xử lý',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pendingChapters.length,
            itemBuilder: (context, index) {
              final data = pendingChapters[index];
              return _buildChapterCard(
                context,
                data['comicId'] as String,
                data['comicTitle'] as String,
                data['comicCoverUrl'] as String,
                data['chapter'] as Chapter,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildChapterCard(
    BuildContext context,
    String comicId,
    String comicTitle,
    String comicCoverUrl,
    Chapter chapter,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Comic Info Header
          ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: comicCoverUrl.isNotEmpty
                  ? Image.network(
                      comicCoverUrl,
                      width: 50,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 50,
                          height: 70,
                          color: Colors.grey[300],
                          child: const Icon(Icons.book),
                        );
                      },
                    )
                  : Container(
                      width: 50,
                      height: 70,
                      color: Colors.grey[300],
                      child: const Icon(Icons.book),
                    ),
            ),
            title: Text(
              comicTitle,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'Chương ${chapter.number}: ${chapter.title}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  '${chapter.imageCount} ảnh • ${_formatDate(chapter.createdAt)}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectChapter(
                      context,
                      comicId,
                      comicTitle,
                      chapter,
                    ),
                    icon: const Icon(Icons.close, color: Colors.red),
                    label: const Text(
                      'Từ chối',
                      style: TextStyle(color: Colors.red),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _approveChapter(
                      context,
                      comicId,
                      comicTitle,
                      chapter,
                    ),
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: const Text(
                      'Duyệt',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> _approveChapter(
    BuildContext context,
    String comicId,
    String comicTitle,
    Chapter chapter,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận duyệt chương'),
        content: Text(
          'Bạn có chắc muốn duyệt chương "${chapter.number}: ${chapter.title}"?\n\n'
          'Truyện: $comicTitle',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Duyệt'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final chapterService = ChapterService();
        final notificationService = NotificationService();

        // Update chapter status
        await chapterService.updateApprovalStatus(
          comicId: comicId,
          chapterId: chapter.id,
          status: ChapterApprovalStatus.approved,
        );

        // Send notification to author
        if (chapter.authorId != null) {
          await notificationService.createNotification(
            userId: chapter.authorId!,
            title: 'Chương đã được duyệt! 🎉',
            message: 'Chương ${chapter.number} "${chapter.title}" của bạn đã được duyệt.',
            type: NotificationType.approved,
            comicId: comicId,
          );
        }

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã duyệt chương "${chapter.title}"'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectChapter(
    BuildContext context,
    String comicId,
    String comicTitle,
    Chapter chapter,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận từ chối chương'),
        content: Text(
          'Bạn có chắc muốn từ chối chương "${chapter.number}: ${chapter.title}"?\n\n'
          'Truyện: $comicTitle',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Từ chối'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final chapterService = ChapterService();
        final notificationService = NotificationService();

        // Update chapter status
        await chapterService.updateApprovalStatus(
          comicId: comicId,
          chapterId: chapter.id,
          status: ChapterApprovalStatus.rejected,
        );

        // Send notification to author
        if (chapter.authorId != null) {
          await notificationService.createNotification(
            userId: chapter.authorId!,
            title: 'Chương bị từ chối',
            message: 'Chương ${chapter.number} "${chapter.title}" của bạn không được duyệt. Vui lòng chỉnh sửa và gửi lại.',
            type: NotificationType.rejected,
            comicId: comicId,
          );
        }

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã từ chối chương "${chapter.title}"'),
            backgroundColor: Colors.red,
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
