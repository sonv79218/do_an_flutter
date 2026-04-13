import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/controllers/recharge_controller.dart';
import '../../../core/services/library_service.dart';
import '../../../core/services/unlock_service.dart';
import '../../../core/services/history_service.dart';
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
  final LibraryService _libraryService = LibraryService();
  final UnlockService _unlockService = UnlockService();
  final HistoryService _historyService = HistoryService();

  // Track unlocked chapter IDs
  Set<String> _unlockedChapterIds = {};
  // bool _isLoadingUnlocks = true;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _incrementViewCount();
    _saveReadingHistory();
    // _loadUnlockedChapters();
    _loadFavoriteStatus();
  }

  Future<void> _saveReadingHistory() async {
    final authController = context.read<AuthController>();
    final userId = authController.user?.uid;
    
    if (userId != null) {
      await _historyService.saveReadingHistory(
        comic: widget.comic,
        userId: userId,
      );
    }
  }

  // Future<void> _loadUnlockedChapters() async {
  //   try {
  //     final unlockedIds = await _unlockService.getUnlockedChapterIds(widget.comic.id);
  //     if (mounted) {
  //       setState(() {
  //         _unlockedChapterIds = unlockedIds;
  //         _isLoadingUnlocks = false;
  //       });
  //     }
  //   } catch (e) {
  //     if (mounted) {
  //       setState(() {
  //         _isLoadingUnlocks = false;
  //       });
  //     }
  //   }
  // }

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
                    runSpacing: 8,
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
                        )
                      // else
                      //   Chip(
                      //     label: Text('${widget.comic.coin} xu'),
                      //     backgroundColor: Colors.amber,
                      //     labelStyle: const TextStyle(
                      //       color: Colors.black87,
                      //       fontWeight: FontWeight.bold,
                      //     ),
                      //     avatar: const Icon(
                      //       Icons.monetization_on,
                      //       size: 16,
                      //       color: Colors.black87,
                      //     ),
                      //   ),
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
                      // if (!widget.comic.isFree)
                      //   IconButton.filled(
                      //     onPressed: _showPurchaseDialog,
                      //     icon: const Icon(Icons.lock_open),
                      //     tooltip: 'Mua truyện (${widget.comic.coin} xu)',
                      //   ),
                      IconButton.filled(
                        onPressed: _toggleFavorite,
                        icon: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: _isFavorite ? Colors.red : null,
                        ),
                        tooltip: _isFavorite ? 'Xóa khỏi yêu thích' : 'Thêm vào yêu thích',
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

          // Chapters List (only approved chapters for users)
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('comics')
                .doc(widget.comic.id)
                .collection('chapters')
                .where('approvalStatus', isEqualTo: 'approved')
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
    final isUnlocked = _unlockedChapterIds.contains(chapter.id);
    final isLocked = !chapter.isFree && !isUnlocked;
    
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isLocked ? Colors.grey[400] : null,
        child: isLocked
            ? const Icon(Icons.lock, size: 20)
            : Text('${chapter.number}'),
      ),
      title: Text(
        chapter.title,
        style: TextStyle(
          color: isLocked ? Colors.grey : null,
        ),
      ),
      subtitle: Text(
        'Ngày đăng: ${_formatDate(chapter.createdAt)}',
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
      trailing: _buildChapterBadge(chapter, isUnlocked, isLocked),
      onTap: () => _onChapterTapped(chapter, isLocked),
    );
  }

  /// Build badge showing chapter price/status
  Widget _buildChapterBadge(Chapter chapter, bool isUnlocked, bool isLocked) {
    if (chapter.isFree ) {
      // Free or unlocked - show green badge
      return const Chip(
        label: Text('Miễn phí', style: TextStyle(fontSize: 10)),
        backgroundColor: Colors.green,
        labelStyle: TextStyle(color: Colors.white),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    } else if (isLocked) {
      // Locked - show price with lock icon
      return Chip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock, size: 12, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              '${chapter.coin} xu',
              style: const TextStyle(fontSize: 10, color: Colors.white),
            ),
          ],
        ),
        backgroundColor: Colors.amber[700],
        labelStyle: const TextStyle(color: Colors.white),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    } else {
      // Paid but unlocked - show price
      return Chip(
        label: Text('${chapter.coin} xu', style: const TextStyle(fontSize: 10)),
        backgroundColor: Colors.amber,
        labelStyle: const TextStyle(color: Colors.black87),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    }
  }

  /// Handle chapter tap - check if need to unlock
  void _onChapterTapped(Chapter chapter, bool isLocked) {
    if (isLocked) {
      _showUnlockDialog(chapter);
    } else {
      _openChapter(chapter);
    }
  }

  /// Show dialog to unlock chapter
  void _showUnlockDialog(Chapter chapter) {
    final rechargeController = context.read<RechargeController>();
    final userCoins = rechargeController.currentCoins;
    final canAfford = userCoins >= chapter.coin;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mở khóa chương'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chương ${chapter.number}: ${chapter.title}'),
            const SizedBox(height: 8),
            Text('Giá: ${chapter.coin} xu'),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Số dư: '),
                Text(
                  '$userCoins xu',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: canAfford ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            if (!canAfford) ...[
              const SizedBox(height: 12),
              Text(
                'Bạn không đủ xu',
                style: TextStyle(
                  color: Colors.red[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          if (canAfford)
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _unlockChapter(chapter);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Mở khóa'),
            )
          else
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showInsufficientCoinsDialog();
              },
              child: const Text('Nạp xu'),
            ),
        ],
      ),
    );
  }

  /// Unlock chapter - deduct coins
  Future<void> _unlockChapter(Chapter chapter) async {
    try {
      final success = await _unlockService.unlockChapter(
        chapterId: chapter.id,
        coinCost: chapter.coin,
        comicId: widget.comic.id,
        comicTitle: widget.comic.title,
        chapterNumber: chapter.number,
      );

      if (!mounted) return;

      if (success) {
        // Update local state
        setState(() {
          _unlockedChapterIds.add(chapter.id);
        });

        // Update local coin balance
        final rechargeController = context.read<RechargeController>();
        rechargeController.updateCoins(
          rechargeController.currentCoins - chapter.coin,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã mở khóa chương ${chapter.number} (-${chapter.coin} xu)'),
            backgroundColor: Colors.green,
          ),
        );

        // Open the chapter
        _openChapter(chapter);
      }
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

  /// Open chapter in reader
  void _openChapter(Chapter chapter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChapterReaderScreen(
          comic: widget.comic,
          chapter: chapter,
        ),
      ),
    );
  }

  /// Show dialog when insufficient coins
  void _showInsufficientCoinsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thông báo'),
        content: const Text('Bạn cần nạp thêm xu để mở chương này.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to recharge screen
              // TODO: Add navigation to RechargeScreen
            },
            child: const Text('Nạp xu ngay'),
          ),
        ],
      ),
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
          .where('approvalStatus', isEqualTo: 'approved')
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

      // Check lock status and delegate to existing logic
      final isUnlocked = _unlockedChapterIds.contains(chapter.id);
      final isLocked = !chapter.isFree && !isUnlocked;
      _onChapterTapped(chapter, isLocked);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  Future<void> _loadFavoriteStatus() async {
    final userId = context.read<AuthController>().user?.uid;
    if (userId == null) return;

    try {
      final libraryItem = await _libraryService.getLibraryItem(userId, widget.comic.id);
      if (mounted) {
        setState(() {
          _isFavorite = libraryItem?.isFavorite ?? false;
        });
      }
    } catch (e) {
      // Silently fail - favorite status will default to false
    }
  }

  Future<void> _toggleFavorite() async {
    final userId = context.read<AuthController>().user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đăng nhập để sử dụng tính năng này'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final newFavoriteStatus = !_isFavorite;

    setState(() {
      _isFavorite = newFavoriteStatus;
    });

    try {
      await _libraryService.toggleFavorite(
        userId: userId,
        comicId: widget.comic.id,
        isFavorite: newFavoriteStatus,
        comicGenres: widget.comic.genres,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newFavoriteStatus
                ? 'Đã thêm vào yêu thích'
                : 'Đã xóa khỏi yêu thích',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isFavorite = !newFavoriteStatus;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Show purchase dialog to buy comic with coins
  // void _showPurchaseDialog() {
  //   final authController = context.read<AuthController>();
  //   final rechargeController = context.read<RechargeController>();
  //
  //   final userCoins = rechargeController.currentCoins;
  //   final comicPrice = widget.comic.coin;
  //   final canAfford = userCoins >= comicPrice;
  //
  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('Mua truyện'),
  //       shape: RoundedRectangleBorder(
  //         borderRadius: BorderRadius.circular(16),
  //       ),
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         crossAxisAlignment: CrossAxisAlignment.start,
  //         children: [
  //           Text('Truyện: ${widget.comic.title}'),
  //           const SizedBox(height: 8),
  //           Text('Giá: ${widget.comic.coin} xu'),
  //           const SizedBox(height: 8),
  //           Row(
  //             children: [
  //               const Text('Số dư: '),
  //               Text(
  //                 '$userCoins xu',
  //                 style: TextStyle(
  //                   fontWeight: FontWeight.bold,
  //                   color: canAfford ? Colors.green : Colors.red,
  //                 ),
  //               ),
  //             ],
  //           ),
  //           if (!canAfford) ...[
  //             const SizedBox(height: 12),
  //             Text(
  //               'Bạn không đủ xu',
  //               style: TextStyle(
  //                 color: Colors.red[700],
  //                 fontWeight: FontWeight.w500,
  //               ),
  //             ),
  //           ],
  //         ],
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: const Text('Hủy'),
  //         ),
  //         if (canAfford)
  //           ElevatedButton(
  //             onPressed: () async {
  //               Navigator.pop(context);
  //               await _purchaseComic();
  //             },
  //             style: ElevatedButton.styleFrom(
  //               backgroundColor: Colors.green,
  //               foregroundColor: Colors.white,
  //             ),
  //             child: const Text('Mua ngay'),
  //           )
  //         else
  //           TextButton(
  //             onPressed: () {
  //               Navigator.pop(context);
  //               _showInsufficientCoinsDialog();
  //             },
  //             child: const Text('Nạp xu'),
  //           ),
  //       ],
  //     ),
  //   );
  // }

  /// Purchase comic - deduct coins from user
  // Future<void> _purchaseComic() async {
  //   try {
  //     final rechargeController = context.read<RechargeController>();
  //
  //     // Show loading
  //     if (!mounted) return;
  //
  //     // TODO: Implement actual purchase logic
  //     // For now, show success message
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Đã mua thành công! -${widget.comic.coin} xu'),
  //         backgroundColor: Colors.green,
  //       ),
  //     );
  //
  //     // Update local coins (in real app, this would be done via Firestore)
  //     rechargeController.updateCoins(
  //       rechargeController.currentCoins - widget.comic.coin,
  //     );
  //
  //   } catch (e) {
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Lỗi mua truyện: $e'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }
}




