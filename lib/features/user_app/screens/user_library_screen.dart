import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/library_service.dart';
import '../../../data/models/library_item.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import 'chapter_reader_screen.dart';

/// User Library Screen
/// Shows currently reading, favorites, and completed comics
class UserLibraryScreen extends StatefulWidget {
  const UserLibraryScreen({super.key});

  @override
  State<UserLibraryScreen> createState() => _UserLibraryScreenState();
}

class _UserLibraryScreenState extends State<UserLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final LibraryService _libraryService = LibraryService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String? _getUserId() {
    final authController = context.read<AuthController>();
    return authController.user?.uid;
  }

  @override
  Widget build(BuildContext context) {
    final userId = _getUserId();

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Thư viện')),
        body: const Center(
          child: Text('Vui lòng đăng nhập'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thư viện'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Đang đọc'),
            Tab(text: 'Yêu thích'),
            Tab(text: 'Đã hoàn thành'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCurrentlyReading(userId),
          _buildFavorites(userId),
          _buildCompleted(userId),
        ],
      ),
    );
  }

  /// Build Currently Reading tab
  Widget _buildCurrentlyReading(String userId) {
    return StreamBuilder<List<LibraryItem>>(
      stream: _libraryService.getCurrentlyReading(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Lỗi: ${snapshot.error}'),
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return _buildEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Chưa có truyện đang đọc',
            subtitle: 'Bắt đầu đọc để thêm vào đây',
          );
        }

        return _buildLibraryList(userId, items);
      },
    );
  }

  /// Build Favorites tab
  Widget _buildFavorites(String userId) {
    return StreamBuilder<List<LibraryItem>>(
      stream: _libraryService.getFavorites(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Lỗi: ${snapshot.error}'),
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return _buildEmptyState(
            icon: Icons.favorite_border,
            title: 'Chưa có truyện yêu thích',
            subtitle: 'Thêm truyện vào yêu thích để xem lại',
          );
        }

        return _buildLibraryList(userId, items);
      },
    );
  }

  /// Build Completed tab
  Widget _buildCompleted(String userId) {
    return StreamBuilder<List<LibraryItem>>(
      stream: _libraryService.getCompleted(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Lỗi: ${snapshot.error}'),
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return _buildEmptyState(
            icon: Icons.check_circle_outline,
            title: 'Chưa có truyện hoàn thành',
            subtitle: 'Truyện sẽ xuất hiện khi bạn đọc xong',
          );
        }

        return _buildLibraryList(userId, items);
      },
    );
  }

  /// Build empty state widget
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// Build library list with comic details
  Widget _buildLibraryList(String userId, List<LibraryItem> items) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Dismissible(
          key: ValueKey(item.comicId),
          direction: DismissDirection.endToStart,
          confirmDismiss: (direction) => _showDeleteConfirmation(context),
          onDismissed: (direction) {
            _deleteLibraryItem(userId, item.comicId);
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.delete,
              color: Colors.white,
            ),
          ),
          child: _LibraryComicCard(
            userId: userId,
            libraryItem: item,
            libraryService: _libraryService,
          ),
        );
      },
    );
  }

  Future<bool> _showDeleteConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa truyện?'),
        content: const Text('Bạn có chắc muốn xóa truyện này khỏi thư viện không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _deleteLibraryItem(String userId, String comicId) async {
    try {
      await _libraryService.removeFromLibrary(
        userId: userId,
        comicId: comicId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa khỏi thư viện')),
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

/// Individual comic card in library
class _LibraryComicCard extends StatefulWidget {
  final String userId;
  final LibraryItem libraryItem;
  final LibraryService libraryService;

  const _LibraryComicCard({
    required this.userId,
    required this.libraryItem,
    required this.libraryService,
  });

  @override
  State<_LibraryComicCard> createState() => _LibraryComicCardState();
}

class _LibraryComicCardState extends State<_LibraryComicCard> {
  Comic? _comic;
  bool _isLoading = true;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _loadComic();
  }

  Future<void> _loadComic() async {
    try {
      // Fetch comic data from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('comics')
          .doc(widget.libraryItem.comicId)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _comic = Comic.fromFirestore(doc);
          _isFavorite = widget.libraryItem.isFavorite;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      final newFavoriteStatus = !_isFavorite;
      await widget.libraryService.toggleFavorite(
        userId: widget.userId,
        comicId: widget.libraryItem.comicId,
        isFavorite: newFavoriteStatus,
      );
      if (mounted) {
        setState(() {
          _isFavorite = newFavoriteStatus;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newFavoriteStatus ? 'Đã thêm vào yêu thích' : 'Đã xóa khỏi yêu thích',
            ),
            duration: const Duration(seconds: 1),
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

  Future<void> _navigateToChapter() async {
    if (_comic == null) return;

    try {
      // Fetch the chapter data
      final chapterDoc = await FirebaseFirestore.instance
          .collection('comics')
          .doc(widget.libraryItem.comicId)
          .collection('chapters')
          .doc(widget.libraryItem.lastChapterId)
          .get();

      if (chapterDoc.exists && mounted) {
        final chapter = Chapter.fromFirestore(chapterDoc);

        // Convert 1-based page number to 0-based index with safety bounds
        final savedPage = widget.libraryItem.currentPage; // 1-based from Firestore
        final totalPages = chapter.imageUrls.length;
        final initialPage = (savedPage - 1).clamp(0, totalPages - 1);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChapterReaderScreen(
              comic: _comic!,
              chapter: chapter,
              initialPage: initialPage,
            ),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chương không tồn tại')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_comic == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: InkWell(
        onTap: _navigateToChapter,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Comic Cover
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _comic!.coverUrl,
                  width: 60,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 60,
                      height: 80,
                      color: Colors.grey[300],
                      child: const Icon(Icons.image, color: Colors.grey),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              // Comic Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _comic!.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Chương ${widget.libraryItem.lastChapterNumber}' + 
                      (widget.libraryItem.chapterTotalPages > 0 
                          ? ' - Trang ${widget.libraryItem.currentPage + 1}/${widget.libraryItem.chapterTotalPages}'
                          : ''),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Progress bar (global progress across entire comic)
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: widget.libraryItem.progress,
                              backgroundColor: Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                widget.libraryItem.progress >= 1.0
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(widget.libraryItem.progress * 100).toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Favorite Button
              IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.grey,
                ),
                onPressed: _toggleFavorite,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
