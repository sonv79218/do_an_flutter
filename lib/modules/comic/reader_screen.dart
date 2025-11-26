import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../state/reader_controller.dart';

/// Screen for reading comics/manga chapters
/// Supports both image-based and text-based chapters
/// - Image-based: ListView with images and pinch-to-zoom
/// - Text-based: Scrollable SelectableText with proper formatting
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late ReaderController _readerController;
  final ScrollController _scrollController = ScrollController();
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _readerController = ReaderController();
    _initializeFromArguments();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _readerController.dispose();
    super.dispose();
  }

  /// Initialize controller from navigation arguments
  void _initializeFromArguments() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final arguments = ModalRoute.of(context)?.settings.arguments;
      
      if (arguments == null) {
        _showErrorDialog('Missing arguments', 'No comic data provided');
        Navigator.pop(context);
        return;
      }

      try {
        final args = arguments as Map<String, dynamic>;
        
        final comicTitle = args['comicTitle'] as String?;
        final comicId = args['comicId'] as String?;
        final chapter = args['chapter'] as String?;
        final chapterIndex = args['chapterIndex'] as int?;
        final chapters = args['chapters'] as List<String>?;
        final images = args['images'] as List<String>?;
        final textContent = args['textContent'] as String?;
        final chapterTypeStr = args['chapterType'] as String?;

        // Validate required arguments
        if (comicTitle == null || comicTitle.isEmpty) {
          _showErrorDialog('Invalid arguments', 'Comic title is required');
          Navigator.pop(context);
          return;
        }

        if (chapter == null || chapter.isEmpty) {
          _showErrorDialog('Invalid arguments', 'Chapter name is required');
          Navigator.pop(context);
          return;
        }

        // Parse chapter type if provided
        ChapterType? chapterType;
        if (chapterTypeStr != null) {
          if (chapterTypeStr.toLowerCase() == 'text') {
            chapterType = ChapterType.text;
          } else if (chapterTypeStr.toLowerCase() == 'image') {
            chapterType = ChapterType.image;
          } else {
            _showErrorDialog('Invalid arguments', 'Invalid chapter type. Use "image" or "text"');
            Navigator.pop(context);
            return;
          }
        }

        _readerController.initialize(
          comicTitle: comicTitle,
          comicId: comicId ?? '',
          chapterName: chapter,
          chapterIndex: chapterIndex ?? 0,
          chapters: chapters,
          images: images,
          textContent: textContent,
          chapterType: chapterType,
        );
      } catch (e) {
        _showErrorDialog('Error', 'Failed to load reader: ${e.toString()}');
        Navigator.pop(context);
      }
    });
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Toggle controls visibility
  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _readerController,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Consumer<ReaderController>(
          builder: (context, controller, child) {
            if (controller.hasError) {
              return _buildErrorView(controller.errorMessage);
            }

            return Stack(
              children: [
                // Main content
                _buildContent(controller),
                
                // Top bar with title and chapter name
                if (_showControls) _buildTopBar(controller),
                
                // Bottom navigation controls
                if (_showControls) _buildBottomControls(controller),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Build error view
  Widget _buildErrorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Error',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build main content area
  /// Displays different UI based on chapter type (image vs text)
  Widget _buildContent(ReaderController controller) {
    if (controller.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (!controller.hasContent) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              controller.chapterType == ChapterType.image
                  ? Icons.image_not_supported
                  : Icons.text_fields,
              size: 64,
              color: Colors.white54,
            ),
            const SizedBox(height: 16),
            const Text(
              'No content available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      );
    }

    // Display content based on chapter type
    if (controller.chapterType == ChapterType.image) {
      return _buildImageContent(controller);
    } else {
      return _buildTextContent(controller);
    }
  }

  /// Build image-based content with ListView and zoom support
  Widget _buildImageContent(ReaderController controller) {
    return GestureDetector(
      onTap: _toggleControls,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.zero,
        itemCount: controller.currentChapterImages.length,
        itemBuilder: (context, index) {
          return _buildImageItem(controller.currentChapterImages[index], index);
        },
      ),
    );
  }

  /// Build text-based content with SelectableText and proper formatting
  Widget _buildTextContent(ReaderController controller) {
    return GestureDetector(
      onTap: _toggleControls,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SelectableText(
          controller.currentChapterText,
          style: const TextStyle(
            fontSize: 18,
            height: 1.8,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.justify,
        ),
      ),
    );
  }

  /// Build individual image item with zoom support
  Widget _buildImageItem(String imageUrl, int index) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 2),
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Image.network(
          imageUrl,
          width: double.infinity,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: 400,
              color: Colors.grey[900],
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                  color: AppColors.primary,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 400,
              color: Colors.grey[900],
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.broken_image,
                    size: 48,
                    color: Colors.white54,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load image ${index + 1}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Build top bar with comic title and chapter name
  Widget _buildTopBar(ReaderController controller) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.8),
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.comicTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      controller.currentChapterName,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (controller.totalChapters > 0)
                Text(
                  '${controller.currentChapterIndex + 1}/${controller.totalChapters}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build bottom navigation controls
  Widget _buildBottomControls(ReaderController controller) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.8),
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Previous Chapter Button
              ElevatedButton.icon(
                onPressed: controller.hasPreviousChapter
                    ? () async {
                        await controller.goToPreviousChapter();
                        _scrollController.jumpTo(0);
                      }
                    : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
              
              // Chapter List Button (optional - can navigate to chapters screen)
              IconButton(
                icon: const Icon(Icons.list, color: Colors.white),
                onPressed: () {
                  // Could navigate to chapters list screen
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Chapter ${controller.currentChapterIndex + 1} of ${controller.totalChapters}'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                tooltip: 'Chapter List',
              ),
              
              // Next Chapter Button
              ElevatedButton.icon(
                onPressed: controller.hasNextChapter
                    ? () async {
                        await controller.goToNextChapter();
                        _scrollController.jumpTo(0);
                      }
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
