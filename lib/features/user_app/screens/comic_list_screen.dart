import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../data/models/comic.dart';
import 'comic_detail_screen.dart';
import 'recharge_screen.dart';
import 'package:my_app/features/user_app/screens/topup_history_screen.dart';

/// Comic List Screen for User App (Read-only)
/// Shows all available comics
class ComicListScreen extends StatefulWidget {
  const ComicListScreen({super.key});

  @override
  State<ComicListScreen> createState() => _ComicListScreenState();
}

class _ComicListScreenState extends State<ComicListScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = '';
  String? _selectedGenre;
  Set<String> _availableGenres = {};
  
  // Stable stream - created once in initState
  late final Stream<QuerySnapshot> _comicStream;

  @override
  void initState() {
    super.initState();
    // Create stream once, never recreate
    _comicStream = _firestore
        .collection('comics')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Truyện Tranh'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Welcome Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor,
                  Theme.of(context).primaryColor.withOpacity(0.7),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xin chào, ${authController.username}!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
            ElevatedButton(
              onPressed: () {
                // TODO: gọi hàm tạo đơn ZaloPay sandbox
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RechargeScreen()),
                );
              },
              child: const Text('Nạp coin'),
            ),

            const Text(
                  'Khám phá những bộ truyện mới nhất',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Filter Chips
          if (_selectedGenre != null || _searchQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_selectedGenre != null)
                    Chip(
                      label: Text('Thể loại: $_selectedGenre'),
                      onDeleted: () {
                        setState(() {
                          _selectedGenre = null;
                        });
                      },
                    ),
                  if (_searchQuery.isNotEmpty)
                    Chip(
                      label: Text('Tìm: "$_searchQuery"'),
                      onDeleted: () {
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    ),
                ],
              ),
            ),

          ListTile(
            leading: Icon(Icons.history),
            title: Text('Lịch sử nạp xu'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TopUpHistoryScreen()),
              );
            },
          ),

          // Comic Grid
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _comicStream,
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

                // Extract unique genres (only update if not already populated)
                // This runs once when data first arrives
                if (_availableGenres.isEmpty && docs.isNotEmpty) {
                  final genres = <String>{};
                  for (final doc in docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final comicGenres = (data['genres'] as List<dynamic>?) ?? [];
                    for (final genre in comicGenres) {
                      if (genre is String && genre.isNotEmpty) {
                        genres.add(genre);
                      }
                    }
                  }
                  if (genres.isNotEmpty) {
                    _availableGenres = genres;
                  }
                }

                // Client-side filtering: genre
                List<QueryDocumentSnapshot> filteredDocs = docs;
                if (_selectedGenre != null) {
                  filteredDocs = filteredDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final comicGenres = (data['genres'] as List<dynamic>?) ?? [];
                    return comicGenres.contains(_selectedGenre);
                  }).toList();
                }

                // Client-side filtering: search query
                if (_searchQuery.isNotEmpty) {
                  final searchLower = _searchQuery.toLowerCase();
                  filteredDocs = filteredDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final title = (data['title'] as String?)?.toLowerCase() ?? '';
                    final author = (data['author'] as String?)?.toLowerCase() ?? '';
                    return title.contains(searchLower) || author.contains(searchLower);
                  }).toList();
                }

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isNotEmpty || _selectedGenre != null 
                              ? Icons.search_off 
                              : Icons.book_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty || _selectedGenre != null
                              ? 'Không tìm thấy truyện nào'
                              : 'Chưa có truyện nào',
                          style: const TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        if (_searchQuery.isNotEmpty || _selectedGenre != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                                _selectedGenre = null;
                              });
                            },
                            child: const Text('Xóa bộ lọc'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final comic = Comic.fromMap(
                      doc.data() as Map<String, dynamic>,
                      doc.id,
                    );
                    return _buildComicCard(comic);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComicCard(Comic comic) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ComicDetailScreen(comic: comic),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  comic.coverUrl.isNotEmpty
                      ? Image.network(
                          comic.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.broken_image,
                                size: 48,
                                color: Colors.grey,
                              ),
                            );
                          },
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.book,
                            size: 48,
                            color: Colors.grey,
                          ),
                        ),
                  // Free Badge
                  if (comic.isFree)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'MIỄN PHÍ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Comic Info
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comic.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comic.author,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.remove_red_eye,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${comic.viewCount}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.favorite,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${comic.likeCount}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSearchDialog() {
    final TextEditingController controller = TextEditingController(text: _searchQuery);
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tìm kiếm truyện'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Tên truyện',
              prefixIcon: Icon(Icons.search),
              hintText: 'Nhập tên truyện...',
            ),
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              setState(() {
                _searchQuery = value.trim();
              });
              Navigator.pop(context);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchQuery = controller.text.trim();
                });
                Navigator.pop(context);
              },
              child: const Text('Tìm'),
            ),
          ],
        );
      },
    );
  }

  void _showFilterDialog() {
    // Build genre list from available genres
    final sortedGenres = _availableGenres.toList()..sort();
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Lọc theo thể loại'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                // "Tất cả" option
                ListTile(
                  leading: Icon(
                    Icons.all_inclusive,
                    color: _selectedGenre == null ? Theme.of(context).primaryColor : null,
                  ),
                  title: Text(
                    'Tất cả',
                    style: TextStyle(
                      fontWeight: _selectedGenre == null ? FontWeight.bold : FontWeight.normal,
                      color: _selectedGenre == null ? Theme.of(context).primaryColor : null,
                    ),
                  ),
                  selected: _selectedGenre == null,
                  onTap: () {
                    setState(() {
                      _selectedGenre = null;
                    });
                    Navigator.pop(dialogContext);
                  },
                ),
                const Divider(),
                // Dynamic genre options
                if (sortedGenres.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Chưa có thể loại nào',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ...sortedGenres.map((genre) => ListTile(
                    leading: Icon(
                      Icons.category,
                      color: _selectedGenre == genre ? Theme.of(context).primaryColor : null,
                    ),
                    title: Text(
                      genre,
                      style: TextStyle(
                        fontWeight: _selectedGenre == genre ? FontWeight.bold : FontWeight.normal,
                        color: _selectedGenre == genre ? Theme.of(context).primaryColor : null,
                      ),
                    ),
                    selected: _selectedGenre == genre,
                    onTap: () {
                      setState(() {
                        _selectedGenre = genre;
                      });
                      Navigator.pop(dialogContext);
                    },
                  )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }
}




