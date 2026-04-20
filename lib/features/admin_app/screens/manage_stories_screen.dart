import 'package:flutter/material.dart';
import '../../../core/services/comic_service.dart';
import '../../../core/services/notification_service.dart';
import 'package:my_app/core/services/comic_notification_service.dart';
import '../../../data/models/comic.dart';
import 'package:my_app/core/services/backend_service.dart';

/// Screen for admins to manage story approvals
/// Shows all pending stories with approve/reject actions
class ManageStoriesScreen extends StatefulWidget {
  const ManageStoriesScreen({super.key});

  @override
  State<ManageStoriesScreen> createState() => _ManageStoriesScreenState();
}

class _ManageStoriesScreenState extends State<ManageStoriesScreen> {
  final ComicService _comicService = ComicService();
  final NotificationService _notificationService = NotificationService();
  final ComicNotificationService _comicNotificationService = ComicNotificationService();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Comic>>(
        stream: _comicService.getPendingComics(),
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

          final comics = snapshot.data ?? [];

          if (comics.isEmpty) {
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
                    'Không có truyện chờ duyệt',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tất cả truyện đã được xử lý',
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
            itemCount: comics.length,
            itemBuilder: (context, index) {
              return _buildStoryCard(comics[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildStoryCard(Comic comic) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: comic.coverUrl.isNotEmpty
                  ? Image.network(
                      comic.coverUrl,
                      width: 60,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 60,
                          height: 80,
                          color: Colors.grey[300],
                          child: const Icon(Icons.broken_image),
                        );
                      },
                    )
                  : Container(
                      width: 60,
                      height: 80,
                      color: Colors.grey[300],
                      child: const Icon(Icons.book),
                    ),
            ),
            title: Text(
              comic.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'Tác giả: ${comic.author}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 4),
                Text(
                  'Thể loại: ${comic.genres.join(", ")}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              comic.description,
              style: TextStyle(color: Colors.grey[700]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectStory(comic),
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
                    onPressed: () => _approveStory(comic),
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

  Future<void> _approveStory(Comic comic) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận duyệt truyện'),
        content: Text('Bạn có chắc muốn duyệt "${comic.title}"?'),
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

    if (confirm == true && mounted) {
      try {
        setState(() => _isLoading = true);

        // Step 1: Update comic approval status
        await _comicService.updateApprovalStatus(
          comic.id,
          ApprovalStatus.approved,
        );

        // Step 2: Send approval notification to author
        await _notificationService.createApprovalNotification(
          authorId: comic.authorId,
          comicTitle: comic.title,
          comicId: comic.id,
        );

        // Step 3: Send backend notification to author (optional, keep if needed)
        await BackendService().sendApproveStoryNotification(
          authorId: comic.authorId,
          comicTitle: comic.title,
          comicId: comic.id,
        );

        // Step 4: Send notification to users who like matching genres
        // Uses genrePairs to find interested users
        Future.microtask(() {
          _comicNotificationService.notifyUsersForNewComic(
            comicId: comic.id,
            comicTitle: comic.title,
            comicGenres: comic.genres,
          );
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã duyệt "${comic.title}"'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _rejectStory(Comic comic) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận từ chối truyện'),
        content: Text('Bạn có chắc muốn từ chối "${comic.title}"?'),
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

    if (confirm == true && mounted) {
      try {
        // Update comic status
        await _comicService.updateApprovalStatus(
          comic.id,
          ApprovalStatus.rejected,
        );

        // Send notification to author
        await _notificationService.createRejectionNotification(
          authorId: comic.authorId,
          comicTitle: comic.title,
          comicId: comic.id,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã từ chối "${comic.title}"'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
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
}
