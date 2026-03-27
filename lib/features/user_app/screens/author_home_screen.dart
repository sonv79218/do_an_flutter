import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/comic_service.dart';
import '../../../data/models/comic.dart';
import '../../admin_app/screens/admin_profile_screen.dart';
import '../../admin_app/screens/comic_form_screen.dart';

/// Home screen for users with author role
/// Allows authors to create and manage their own comics
class AuthorHomeScreen extends StatefulWidget {
  const AuthorHomeScreen({super.key});

  @override
  State<AuthorHomeScreen> createState() => _AuthorHomeScreenState();
}

class _AuthorHomeScreenState extends State<AuthorHomeScreen> {
  final ComicService _comicService = ComicService();

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final currentUserId = authController.user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tác giả'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Chip(
                avatar: const Icon(Icons.edit_document, size: 16),
                label: Text(authController.username),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                color: Colors.green[700],
              ),
              accountName: Text(authController.username),
              accountEmail: Text(authController.email),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.green[200],
                child: const Icon(Icons.edit_document, size: 32),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Tài khoản'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminProfileScreen(),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Đăng xuất'),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Đăng xuất'),
                    content: const Text('Bạn có chắc muốn đăng xuất?'),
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
                        child: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                );

                if (confirm == true && mounted) {
                  await authController.logout();
                }
              },
            ),
          ],
        ),
      ),
      body: currentUserId == null
          ? const Center(child: Text('Không tìm thấy thông tin người dùng'))
          : StreamBuilder<List<Comic>>(
              stream: _comicService.getComicsByAuthor(currentUserId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final comics = snapshot.data ?? [];

                if (comics.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.edit_document,
                          size: 80,
                          color: Colors.green[300],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Chào mừng bạn, Tác giả!',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Nhấn nút tạo truyện để bắt đầu',
                          style: TextStyle(
                            fontSize: 16,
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createStory,
        icon: const Icon(Icons.add),
        label: const Text('Tạo truyện'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildStoryCard(Comic comic) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: comic.coverUrl.isNotEmpty
              ? Image.network(
                  comic.coverUrl,
                  width: 50,
                  height: 70,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 50,
                      height: 70,
                      color: Colors.grey[300],
                      child: const Icon(Icons.broken_image),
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
          comic.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            _buildStatusBadge(comic.approvalStatus),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(ApprovalStatus status) {
    String text;
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case ApprovalStatus.pending:
        text = 'Đang chờ duyệt ⏳';
        backgroundColor = Colors.orange.withOpacity(0.15);
        textColor = Colors.orange[800]!;
        break;
      case ApprovalStatus.approved:
        text = 'Đã duyệt ✅';
        backgroundColor = Colors.green.withOpacity(0.15);
        textColor = Colors.green[800]!;
        break;
      case ApprovalStatus.rejected:
        text = 'Bị từ chối ❌';
        backgroundColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red[800]!;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  void _createStory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ComicFormScreen(isAdmin: false),
      ),
    );
  }
}
