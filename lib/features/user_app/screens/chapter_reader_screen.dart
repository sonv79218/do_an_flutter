import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/library_service.dart';

/// Chapter Reader Screen for User App
/// Full-screen reader with image viewing
class ChapterReaderScreen extends StatefulWidget {
  final Comic comic;
  final Chapter chapter;

  const ChapterReaderScreen({
    super.key,
    required this.comic,
    required this.chapter,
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
  final LibraryService _libraryService = LibraryService();

  @override
  void initState() {
    super.initState();
    // Set fullscreen mode
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _pageController = PageController();
    // Update reading progress in library
    _updateReadingProgress();
  }

  /// Update reading progress when user opens a chapter
  Future<void> _updateReadingProgress() async {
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
      );
      
      print('Reading progress updated: Chapter ${widget.chapter.number} of ${widget.comic.totalChapters}');
    } catch (e) {
      print('Error updating reading progress: $e');
    }
  }

  @override
  void dispose() {
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageController.dispose();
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
                          // Next Chapter Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isLoadingNextChapter ? null : _goToNextChapter,
                              icon: _isLoadingNextChapter
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : const Icon(Icons.arrow_forward),
                              label: Text(
                                _isLoadingNextChapter
                                    ? 'Đang tải...'
                                    : 'Chương tiếp theo',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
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
    }
  }

  void _nextPage() {
    final imageCount = widget.chapter.imageUrls.length;
    if (_currentPage < imageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _showNextChapterDialog();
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
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Kết thúc chương'),
          content: const Text('Bạn đã đọc hết chương này. Chuyển sang chương tiếp theo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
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

  /// Navigate to next chapter
  /// Query Firestore: comics/{comicId}/chapters where number > currentNumber orderBy asc limit 1
  Future<void> _goToNextChapter() async {
    if (_isLoadingNextChapter) return;

    setState(() {
      _isLoadingNextChapter = true;
    });

    try {
      // Query Firestore for next chapter
      final querySnapshot = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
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
}



