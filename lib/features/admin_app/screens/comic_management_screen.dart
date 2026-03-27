import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/comic.dart';
import 'comic_form_screen.dart';
import 'chapter_list_screen.dart';

/// Comic Management Screen for Admin
/// Shows all comics with CRUD operations
class ComicManagementScreen extends StatefulWidget {
  const ComicManagementScreen({super.key});

  @override
  State<ComicManagementScreen> createState() => _ComicManagementScreenState();
}

class _ComicManagementScreenState extends State<ComicManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm kiếm truyện...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Comics List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('comics')
                  .orderBy('createdAt', descending: true)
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
                          Icons.book_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Chưa có truyện nào',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _createNewComic,
                          icon: const Icon(Icons.add),
                          label: const Text('Thêm truyện đầu tiên'),
                        ),
                      ],
                    ),
                  );
                }

                // Filter by search query
                final filteredDocs = docs.where((doc) {

                  final comic = Comic.fromMap(doc.data() as Map<String, dynamic>,  doc.id,);
                  return _searchQuery.isEmpty ||
                      comic.title.toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final comic = Comic.fromMap(
                      filteredDocs[index].data() as Map<String, dynamic>, doc.id,
                    );
                    return _buildComicCard(comic);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewComic,
        icon: const Icon(Icons.add),
        label: const Text('Thêm truyện'),
      ),
    );
  }

  Widget _buildComicCard(Comic comic) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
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
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Tác giả: ${comic.author}'),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildChip(
                  Icons.book,
                  '${comic.totalChapters} chương',
                ),
                const SizedBox(width: 8),
                _buildChip(
                  Icons.visibility,
                  '${comic.viewCount}',
                ),
                const SizedBox(width: 8),
                if (comic.isFree)
                  _buildChip(
                    Icons.check_circle,
                    'Miễn phí',
                    color: Colors.green,
                  ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'chapters':
                _viewChapters(comic);
                break;
              case 'edit':
                _editComic(comic);
                break;
              case 'delete':
                _deleteComic(comic);
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'chapters',
              child: ListTile(
                leading: Icon(Icons.library_books),
                title: Text('Quản lý chương'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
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
      ),
    );
  }

  Widget _buildChip(IconData icon, String label, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color ?? Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color ?? Colors.grey[600],
          ),
        ),
      ],
    );
  }

  void _createNewComic() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ComicFormScreen(isAdmin: true),
      ),
    );
  }

  void _viewChapters(Comic comic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterListScreen(comic: comic),
      ),
    );
  }

  void _editComic(Comic comic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComicFormScreen(comic: comic, isAdmin: true),
      ),
    );
  }

  Future<void> _deleteComic(Comic comic) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc muốn xóa truyện "${comic.title}"?\n\n'
          'Hành động này không thể hoàn tác và sẽ xóa tất cả chương liên quan.',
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
        // Delete comic document
        await _firestore.collection('comics').doc(comic.id).delete();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã xóa truyện thành công'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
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




