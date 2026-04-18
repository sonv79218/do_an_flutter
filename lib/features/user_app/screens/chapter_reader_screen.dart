import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/controllers/recharge_controller.dart';
import '../../../core/services/library_service.dart';
import '../../../core/services/unlock_service.dart';

/// Chapter Reader Screen for User App
/// Full-screen reader with image viewing
class ChapterReaderScreen extends StatefulWidget {
  final Comic comic;
  final Chapter chapter;
  final int initialPage;

  const ChapterReaderScreen({
    super.key,
    required this.comic,
    required this.chapter,
    this.initialPage = 0,
  });

  @override
  State<ChapterReaderScreen> createState() => _ChapterReaderScreenState();
}

class _ChapterReaderScreenState extends State<ChapterReaderScreen> {
  bool _showUI = true;
  int _currentPage = 0;
  late PageController _pageController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoadingNextChapter = false;
  bool _isLoadingPreviousChapter = false;
  final LibraryService _libraryService = LibraryService();
  final UnlockService _unlockService = UnlockService();
  Set<String> _unlockedChapterIds = {};

  // Completion tracking
  bool _isLastChapter = false;
  int _maxChapterNumber = 0;
  bool _hasShownCompletionDialog = false; // Prevent spam

  @override
  void initState() {
    super.initState();
    // Set fullscreen mode
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    
    // Initialize page from parameter (zero-based index)
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: _currentPage);
    
    // Initialize reading progress (load then update timestamp)
    _initializeProgress();
    
    // Load unlocked chapters and check if last chapter
    _loadUnlockedChapters();
    _checkIfLastChapter();
  }

  /// Initialize reading progress: load from DB, then update timestamp
  Future<void> _initializeProgress() async {
    await _loadReadingProgress();
    if (mounted) {
      await _updateReadingProgress();
    }
  }

  /// Check if current chapter is the last chapter
  Future<void> _checkIfLastChapter() async {
    try {
      // Query to get the maximum chapter number
      final snapshot = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
          .where('approvalStatus', isEqualTo: 'approved')
          .orderBy('number', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty && mounted) {
        final maxChapterData = snapshot.docs.first.data();
        final maxChapter = maxChapterData['number'] as int? ?? 0;

        setState(() {
          _maxChapterNumber = maxChapter;
          _isLastChapter = widget.chapter.number >= maxChapter;
        });
      }
    } catch (e) {
      print('[ChapterReaderScreen] Error checking last chapter: $e');
      // Fallback: use comic.totalChapters if available
      if (mounted) {
        setState(() {
          _maxChapterNumber = widget.comic.totalChapters;
          _isLastChapter = widget.chapter.number >= widget.comic.totalChapters;
        });
      }
    }
  }

  /// Check if current page is the last page of current chapter
  bool get _isLastPage {
    return _currentPage >= widget.chapter.imageUrls.length - 1;
  }

  /// Check if user has completed the comic (last page of last chapter)
  bool get _isComicCompleted {
    return _isLastChapter && _isLastPage;
  }

  /// Load unlocked chapter IDs for this comic
  Future<void> _loadUnlockedChapters() async {
    try {
      final unlockedIds = await _unlockService.getUnlockedChapterIds(widget.comic.id);
      if (mounted) {
        setState(() {
          _unlockedChapterIds = unlockedIds;
        });
      }
    } catch (e) {
      // Silently fail - unlocked list will be empty
    }
  }

  /// Load reading progress from Firestore and restore correct page
  /// Firestore stores 1-based page numbers, we convert to 0-based index
  Future<void> _loadReadingProgress() async {
    try {
      final authController = context.read<AuthController>();
      final userId = authController.user?.uid;
      
      if (userId == null) return;

      final libraryItem = await _libraryService.getLibraryItem(userId, widget.comic.id);
      
      if (libraryItem != null && mounted) {
        // Check if this is the same chapter we're opening
        if (libraryItem.lastChapterId == widget.chapter.id) {
          final totalPages = widget.chapter.imageUrls.length;
          
          // Firestore stores 1-based page number, convert to 0-based index
          final savedPage = libraryItem.currentPage; // This is 1-based (1, 2, 3...)
          
          // Convert to 0-based and clamp to valid range
          final targetPage = (savedPage - 1).clamp(0, totalPages - 1);
          
          _currentPage = targetPage;
          _pageController.jumpToPage(_currentPage);
          
          print('[ChapterReaderScreen] Restored page: saved=$savedPage, currentPage=${_currentPage + 1}');
        }
      }
    } catch (e) {
      print('Error loading reading progress: $e');
    }
  }

  /// Update reading progress when user opens a chapter
  /// Also updates progress when page changes
  Future<void> _updateReadingProgress() async {
    await _saveCurrentProgress();
  }

  /// Save current reading progress to Firestore
  /// Stores 1-based page number (human-readable)
  Future<void> _saveCurrentProgress() async {
    try {
      final authController = context.read<AuthController>();
      final userId = authController.user?.uid;
      
      if (userId == null) return;

      // Convert zero-based index to 1-based page number for storage
      final pageToSave = _currentPage + 1;
      final totalPages = widget.chapter.imageUrls.length;

      await _libraryService.updateReadingProgress(
        userId: userId,
        comicId: widget.comic.id,
        chapterId: widget.chapter.id,
        chapterNumber: widget.chapter.number,
        totalChapters: widget.comic.totalChapters,
        currentPage: pageToSave, // Save 1-based page number
        chapterTotalPages: totalPages,
        comicGenres: widget.comic.genres, isCompleted: false,
      );
      
      print('Reading progress saved: Chapter ${widget.chapter.number}, page $pageToSave/$totalPages');
    } catch (e) {
      print('Error updating reading progress: $e');
    }
  }

  /// Mark comic as completed in Firestore
  Future<void> _markComicAsCompleted() async {
    try {
      final authController = context.read<AuthController>();
      final userId = authController.user?.uid;
      
      if (userId == null) return;

      await _libraryService.updateReadingProgress(
        userId: userId,
        comicId: widget.comic.id,
        chapterId: widget.chapter.id,
        chapterNumber: widget.chapter.number,
        totalChapters: widget.comic.totalChapters,
        currentPage: widget.chapter.imageUrls.length, // Last page
        chapterTotalPages: widget.chapter.imageUrls.length,
        comicGenres: widget.comic.genres,
        isCompleted: true, // Mark as completed
      );
      
      print('Comic marked as completed: ${widget.comic.title}');
    } catch (e) {
      print('Error marking comic as completed: $e');
    }
  }

  /// Handle comic completion - show dialog and mark as completed
  Future<void> _handleComicCompletion() async {
    // Prevent spam - only show once
    if (_hasShownCompletionDialog) return;
    
    _hasShownCompletionDialog = true;

    // Mark comic as completed in Firestore
    await _markComicAsCompleted();

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(Icons.celebration, color: Colors.amber, size: 32),
            SizedBox(width: 8),
            Text('Chúc mừng!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn đã đọc xong toàn bộ truyện:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              widget.comic.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Cảm ơn bạn đã theo dõi truyện đến trang cuối cùng!',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Ở lại'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext); // Close dialog
              Navigator.pop(context); // Go back to previous screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Quay về'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Save final reading progress before leaving
    _saveCurrentProgress();
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageController.dispose();
    // Return true to signal we returned from reader
    Navigator.of(context).maybePop(true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = widget.chapter.imageUrls;

    // Empty state
    if (imageUrls.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            'Chương ${widget.chapter.number}',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.image_not_supported,
                size: 80,
                color: Colors.grey[600],
              ),
              const SizedBox(height: 16),
              Text(
                'Chưa có ảnh cho chương này',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () {
          setState(() {
            _showUI = !_showUI;
          });
        },
        child: Stack(
          children: [
            // Image PageView
            PageView.builder(
              controller: _pageController,
              itemCount: imageUrls.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: Center(
                    child: Image.network(
                      imageUrls[index],
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 80,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Không thể tải ảnh',
                              style: TextStyle(
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),

            // Top Bar (overlays)
            if (_showUI)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.comic.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Chương ${widget.chapter.number}: ${widget.chapter.title}',
                                  style: TextStyle(
                                    color: Colors.grey[300],
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.settings, color: Colors.white),
                            onPressed: _showSettings,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Bottom Controls
            if (_showUI)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Page navigation
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.first_page, color: Colors.white),
                                onPressed: _goToFirstPage,
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_left, color: Colors.white),
                                onPressed: _previousPage,
                              ),
                              Text(
                                'Trang ${_currentPage + 1} / ${imageUrls.length}',
                                style: const TextStyle(color: Colors.white),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right, color: Colors.white),
                                onPressed: _nextPage,
                              ),
                              IconButton(
                                icon: const Icon(Icons.last_page, color: Colors.white),
                                onPressed: _goToLastPage,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Chapter navigation buttons
                          Row(
                            children: [
                              // Previous Chapter Button
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: widget.chapter.number > 1 && !_isLoadingPreviousChapter
                                      ? _goToPreviousChapter
                                      : null,
                                  icon: _isLoadingPreviousChapter
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.arrow_back),
                                  label: Text(
                                    _isLoadingPreviousChapter
                                        ? 'Đang tải...'
                                        : 'Chương trước',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueGrey,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Next Chapter / Completion Button
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _isLoadingNextChapter ? null : () {
                                    if (_isComicCompleted) {
                                      _handleComicCompletion();
                                    } else if (_isLastChapter && !_isLastPage) {
                                      // On last chapter but not last page - go to next page
                                      _nextPage();
                                    } else {
                                      // Go to next chapter
                                      _goToNextChapter();
                                    }
                                  },
                                  icon: _isLoadingNextChapter
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Icon(_isComicCompleted ? Icons.celebration : Icons.arrow_forward),
                                  label: Text(
                                    _isLoadingNextChapter
                                        ? 'Đang tải...'
                                        : (_isComicCompleted ? 'Hoàn thành truyện' : (_isLastChapter ? 'Trang tiếp' : 'Chương tiếp theo')),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _isComicCompleted ? Colors.purple : (_isLastChapter ? Colors.blue : Colors.orange),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      // Save progress when page changes
      _saveCurrentProgress();
    }
  }

  void _nextPage() {
    final imageCount = widget.chapter.imageUrls.length;

    // Check if we're on the last page
    if (_currentPage < imageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      // Save progress when page changes
      _saveCurrentProgress();
    } else {
      // We're on the last page of current chapter
      if (_isLastChapter) {
        // This is the last page of the last chapter - Comic completed!
        _handleComicCompletion();
      } else {
        // Not the last chapter - show dialog to go to next chapter
        _showNextChapterDialog();
      }
    }
  }

  void _goToFirstPage() {
    _pageController.jumpToPage(0);
  }

  void _goToLastPage() {
    _pageController.jumpToPage(widget.chapter.imageUrls.length - 1);
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.brightness_6, color: Colors.white),
                title: const Text(
                  'Độ sáng',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.zoom_in, color: Colors.white),
                title: const Text(
                  'Thu phóng',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.white),
                title: const Text(
                  'Danh sách chương',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pop(context); // Go back to detail screen
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNextChapterDialog() {
    // This dialog should only be shown when there's a next chapter
    // It's called from _nextPage() when not on last chapter
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Kết thúc chương'),
          content: const Text('Bạn đã đọc hết chương này. Chuyển sang chương tiếp theo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Ở lại'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _goToNextChapter();
              },
              child: const Text('Chương tiếp'),
            ),
          ],
        );
      },
    );
  }

  /// Navigate to next chapter with access control
  /// Query Firestore: comics/{comicId}/chapters where number > currentNumber orderBy asc limit 1
  Future<void> _goToNextChapter() async {
    if (_isLoadingNextChapter) return;

    // Save progress before leaving
    await _saveCurrentProgress();

    setState(() {
      _isLoadingNextChapter = true;
    });

    try {
      // Query Firestore for next chapter (only approved chapters)
      final querySnapshot = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
          .where('approvalStatus', isEqualTo: 'approved')
          .where('number', isGreaterThan: widget.chapter.number)
          .orderBy('number', descending: false)
          .limit(1)
          .get();

      if (!mounted) return;

      // Check if next chapter exists
      if (querySnapshot.docs.isEmpty) {
        // No next chapter found
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đây là chương mới nhất'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Get next chapter data
      final nextChapterDoc = querySnapshot.docs.first;
      final nextChapter = Chapter.fromFirestore(nextChapterDoc);

      // Check if chapter is locked
      final isUnlocked = _unlockedChapterIds.contains(nextChapter.id);
      final isLocked = !nextChapter.isFree && !isUnlocked;

      if (isLocked) {
        // Show unlock dialog instead of navigating
        setState(() => _isLoadingNextChapter = false);
        _showUnlockDialog(nextChapter);
        return;
      }

      // Reset page controller before navigating
      _pageController.jumpToPage(0);

      // Navigate to next chapter using pushReplacement
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ChapterReaderScreen(
            comic: widget.comic,
            chapter: nextChapter,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingNextChapter = false;
        });
      }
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
              child: const Text('Mua ngay'),
            )
          else
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                // Navigate to recharge screen
                // TODO: Navigate to recharge

              },
              child: const Text('Nạp xu'),
            ),
        ],
      ),
    );
  }

  /// Unlock chapter using coins
  Future<void> _unlockChapter(Chapter chapter) async {
    try {
      final success = await _unlockService.unlockChapter(
        chapterId: chapter.id,
        // coinCost: chapter.coin,
        comicId: widget.comic.id,
        comicTitle: widget.comic.title,
        chapterNumber: chapter.number,
      );

      if (success && mounted) {
        // Update local state
        setState(() {
          _unlockedChapterIds.add(chapter.id);
        });

        // Update recharge controller
        final rechargeController = context.read<RechargeController>();
        rechargeController.updateCoins(
          rechargeController.currentCoins - chapter.coin,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mở khóa thành công!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to chapter
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChapterReaderScreen(
              comic: widget.comic,
              chapter: chapter,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Navigate to previous chapter
  /// Query Firestore: comics/{comicId}/chapters where number < currentNumber orderBy number descending limit 1
  Future<void> _goToPreviousChapter() async {
    if (_isLoadingPreviousChapter) return;

    // Save progress before leaving
    await _saveCurrentProgress();

    setState(() {
      _isLoadingPreviousChapter = true;
    });

    try {
      // Query Firestore for previous chapter (only approved chapters)
      final querySnapshot = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
          .where('approvalStatus', isEqualTo: 'approved')
          .where('number', isLessThan: widget.chapter.number)
          .orderBy('number', descending: true)
          .limit(1)
          .get();

      if (!mounted) return;

      // Check if previous chapter exists
      if (querySnapshot.docs.isEmpty) {
        // No previous chapter found
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đây là chương đầu tiên'),
            backgroundColor: Colors.blueGrey,
          ),
        );
        return;
      }

      // Get previous chapter data
      final prevChapterDoc = querySnapshot.docs.first;
      final prevChapter = Chapter.fromFirestore(prevChapterDoc);

      // Reset page controller before navigating
      _pageController.jumpToPage(0);

      // Navigate to previous chapter using pushReplacement
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ChapterReaderScreen(
            comic: widget.comic,
            chapter: prevChapter,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPreviousChapter = false;
        });
      }
    }
  }
}



