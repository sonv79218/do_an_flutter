import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import '../../../core/services/chapter_service.dart';
import 'chapter_form_screen.dart';

/// Chapter List Screen for Admin
/// Manage chapters for a specific comic
class ChapterListScreen extends StatelessWidget {
  final Comic comic;
  final bool isAdmin;

  const ChapterListScreen({
    super.key,
    required this.comic,
    this.isAdmin = true,
  });

  @override
  Widget build(BuildContext context) {
    final chapterService = ChapterService();

    return Scaffold(
      appBar: AppBar(
        title: Text(comic.title),
      ),
      body: StreamBuilder<List<Chapter>>(
        stream: chapterService.getChaptersByComic(comic.id),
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

          final chapters = snapshot.data ?? [];

          if (chapters.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.library_books_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chưa có chương nào',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _addChapter(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm chương đầu tiên'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return _buildChapterCard(context, chapter);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addChapter(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm chương'),
      ),
    );
  }

  Widget _buildChapterCard(BuildContext context, Chapter chapter) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          child: Text('${chapter.number}'),
        ),
        title: Text(
          chapter.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${chapter.imageCount} ảnh'),
            const SizedBox(height: 4),
            Row(
              children: [
                if (chapter.isFree)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Miễn phí',
                      style: TextStyle(fontSize: 10, color: Colors.green),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${chapter.coin} xu',
                      style: const TextStyle(fontSize: 10, color: Colors.amber),
                    ),
                  ),
                const SizedBox(width: 8),
                _buildApprovalBadge(chapter.approvalStatus),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    _editChapter(context, chapter);
                    break;
                  case 'delete':
                    _deleteChapter(context, chapter);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit),
                    title: Text('Chỉnh sửa'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete, color: Colors.red),
                    title: Text('Xóa', style: TextStyle(color: Colors.red)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalBadge(ChapterApprovalStatus status) {
    Color backgroundColor;
    Color textColor;
    String text;
    IconData icon;

    switch (status) {
      case ChapterApprovalStatus.approved:
        backgroundColor = Colors.green.withOpacity(0.15);
        textColor = Colors.green[800]!;
        text = 'Đã duyệt';
        icon = Icons.check_circle;
        break;
      case ChapterApprovalStatus.pending:
        backgroundColor = Colors.orange.withOpacity(0.15);
        textColor = Colors.orange[800]!;
        text = 'Chờ duyệt';
        icon = Icons.pending;
        break;
      case ChapterApprovalStatus.rejected:
        backgroundColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red[800]!;
        text = 'Từ chối';
        icon = Icons.cancel;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 10, color: textColor),
          ),
        ],
      ),
    );
  }

  void _addChapter(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterFormScreen(
          comic: comic,
          isAdmin: isAdmin,
        ),
      ),
    );
  }

  void _editChapter(BuildContext context, Chapter chapter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterFormScreen(
          comic: comic,
          chapter: chapter,
          isAdmin: isAdmin,
        ),
      ),
    );
  }

  Future<void> _deleteChapter(BuildContext context, Chapter chapter) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc muốn xóa chương ${chapter.number}: "${chapter.title}"?\n\n'
          'Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final chapterService = ChapterService();
        await chapterService.deleteChapter(comic.id, chapter.id);

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã xóa chương thành công'),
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
}
