import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import 'chapter_reader_screen.dart';

/// Comic Detail Screen for User App
/// Shows comic information and chapter list
class ComicDetailScreen extends StatefulWidget {
  final Comic comic;

  const ComicDetailScreen({
    super.key,
    required this.comic,
  });

  @override
  State<ComicDetailScreen> createState() => _ComicDetailScreenState();
}

class _ComicDetailScreenState extends State<ComicDetailScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _incrementViewCount();
  }

  Future<void> _incrementViewCount() async {
    try {
      await _firestore.collection('comics').doc(widget.comic.id).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      // Ignore errors
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Cover Image
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.comic.title,
                style: const TextStyle(
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  widget.comic.coverUrl.isNotEmpty
                      ? Image.network(
                          widget.comic.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.broken_image,
                                size: 64,
                                color: Colors.grey,
                              ),
                            );
                          },
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.book,
                            size: 64,
                            color: Colors.grey,
                          ),
                        ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Comic Info
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats Row
                  Row(
                    children: [
                      _buildStatItem(
                        Icons.remove_red_eye,
                        '${widget.comic.viewCount} lượt xem',
                      ),
                      const SizedBox(width: 16),
                      _buildStatItem(
                        Icons.favorite,
                        '${widget.comic.likeCount} lượt thích',
                      ),
                      const SizedBox(width: 16),
                      _buildStatItem(
                        Icons.book,
                        '${widget.comic.totalChapters} chương',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Author & Artist
                  Text(
                    'Tác giả: ${widget.comic.author}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Họa sĩ: ${widget.comic.artist}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  // Status Badge
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(
                        label: Text(_getStatusText(widget.comic.status)),
                        avatar: Icon(
                          _getStatusIcon(widget.comic.status),
                          size: 16,
                        ),
                      ),
                      if (widget.comic.isFree)
                        const Chip(
                          label: Text('Miễn phí'),
                          backgroundColor: Colors.green,
                          labelStyle: TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Genres
                  if (widget.comic.genres.isNotEmpty) ...[
                    const Text(
                      'Thể loại:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.comic.genres
                          .map((genre) => Chip(
                                label: Text(genre),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Description
                  const Text(
                    'Mô tả:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.comic.description,
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Start reading from first chapter
                            _readFirstChapter();
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Đọc ngay'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        onPressed: _toggleFavorite,
                        icon: const Icon(Icons.favorite_border),
                        tooltip: 'Thêm vào yêu thích',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Chapters Header
                  const Text(
                    'Danh sách chương',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // Chapters List
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('comics')
                .doc(widget.comic.id)
                .collection('chapters')
                .orderBy('number')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SliverToBoxAdapter(
                  child: Center(
                    child: Text('Lỗi: ${snapshot.error}'),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Chưa có chương nào'),
                    ),
                  ),
                );
              }

              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final doc = docs[index];
                    final chapter = Chapter.fromMap(
                      docs[index].data() as Map<String, dynamic>,  doc.id,
                    );
                    return _buildChapterTile(chapter);
                  },
                  childCount: docs.length,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildChapterTile(Chapter chapter) {
    return ListTile(
      leading: CircleAvatar(
        child: Text('${chapter.number}'),
      ),
      title: Text(chapter.title),
      subtitle: Text(
        'Ngày đăng: ${_formatDate(chapter.createdAt)}',
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
      trailing: chapter.isFree
          ? const Chip(
              label: Text('Miễn phí', style: TextStyle(fontSize: 10)),
              backgroundColor: Colors.green,
              labelStyle: TextStyle(color: Colors.white),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChapterReaderScreen(
              comic: widget.comic,
              chapter: chapter,
            ),
          ),
        );
      },
    );
  }

  String _getStatusText(ComicStatus status) {
    switch (status) {
      case ComicStatus.ongoing:
        return 'Đang tiến hành';
      case ComicStatus.completed:
        return 'Hoàn thành';
      case ComicStatus.hiatus:
        return 'Tạm ngưng';
    }
  }

  IconData _getStatusIcon(ComicStatus status) {
    switch (status) {
      case ComicStatus.ongoing:
        return Icons.update;
      case ComicStatus.completed:
        return Icons.check_circle;
      case ComicStatus.hiatus:
        return Icons.pause_circle;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _readFirstChapter() async {
    try {
      final snapshot = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
          .orderBy('number')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Truyện chưa có chương nào')),
        );
        return;
      }

      final chapter = Chapter.fromMap(
        snapshot.docs.first.data(),
        snapshot.docs.first.id,
      );

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChapterReaderScreen(
            comic: widget.comic,
            chapter: chapter,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  Future<void> _toggleFavorite() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tính năng đang phát triển')),
    );
  }
}




