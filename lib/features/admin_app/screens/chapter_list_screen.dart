import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import 'chapter_form_screen.dart';

/// Chapter List Screen for Admin
/// Manage chapters for a specific comic
class ChapterListScreen extends StatelessWidget {
  final Comic comic;

  const ChapterListScreen({
    super.key,
    required this.comic,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(comic.title),
        // subtitle: const Text('Quản lý chương'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('comics')
            .doc(comic.id)
            .collection('chapters')
            .orderBy('number')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Lỗi: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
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
            itemCount: docs.length,
            // itemBuilder: (context, index) {
            //
            //   final chapter = Chapter.fromMap(
            //     docs[index].data() as Map<String, dynamic>,
            //   );
            //   return _buildChapterCard(context, chapter);
            // }
            itemBuilder: (context, index) {
              final doc = docs[index];

              final chapter = Chapter.fromMap(
                doc.data() as Map<String, dynamic>,
                doc.id,
              );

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
            // Text('${chapter.imageCount} ảnh • ${chapter.fileSizeMB.toStringAsFixed(1)} MB'),
            Text('${chapter.imageCount} ảnh'),
            const SizedBox(height: 4),
            Text(
              'Ngày tạo: ${_formatDate(chapter.createdAt)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (chapter.isFree)
              const Chip(
                label: Text('Miễn phí', style: TextStyle(fontSize: 10)),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _addChapter(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterFormScreen(comic: comic),
      ),
    );
  }

  void _editChapter(BuildContext context, Chapter chapter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterFormScreen(comic: comic, chapter: chapter),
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
        // Delete chapter document
        await FirebaseFirestore.instance
            .collection('comics')
            .doc(comic.id)
            .collection('chapters')
            .doc(chapter.id)
            .delete();

        // Update total chapters count
        await FirebaseFirestore.instance
            .collection('comics')
            .doc(comic.id)
            .update({
          'totalChapters': FieldValue.increment(-1),
        });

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




