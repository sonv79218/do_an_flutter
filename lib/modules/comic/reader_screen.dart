import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../state/reader_controller.dart';
import '../../data/models/comic_model.dart';
import '../../data/models/reading_theme.dart';

/// Screen for reading comics/manga chapters
/// Supports both chapter-by-chapter and full book reading modes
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
  bool _showThemeSelector = false;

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
  /// Expected arguments:
  /// - 'comic': Comic object (required)
  /// - 'chapterIndex': Optional int (null if reading full book)
  /// - 'readFullBook': Optional bool (defaults to false)
  void _initializeFromArguments() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final arguments = ModalRoute.of(context)?.settings.arguments;
      
      if (arguments == null) {
        _showErrorDialog('Missing arguments', 'No comic data provided');
        Navigator.pop(context);
        return;
      }

      try {
        final args = arguments as Map<String, dynamic>;
        
        // Get Comic object
        Comic? comic;
        if (args['comic'] is Comic) {
          comic = args['comic'] as Comic;
        } else if (args['comic'] is Map<String, dynamic>) {
          comic = Comic.fromMap(args['comic'] as Map<String, dynamic>);
        } else {
          _showErrorDialog('Invalid arguments', 'Comic object is required');
          Navigator.pop(context);
          return;
        }

        if (comic == null) {
          _showErrorDialog('Invalid arguments', 'Comic object is required');
          Navigator.pop(context);
          return;
        }

        // Get optional parameters
        final chapterIndex = args['chapterIndex'] as int?;
        final readFullBook = args['readFullBook'] as bool? ?? false;

        await _readerController.initialize(
          comic: comic,
          chapterIndex: chapterIndex,
          readFullBook: readFullBook,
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
      child: Consumer<ReaderController>(
        builder: (context, controller, child) {
          // Determine background color based on chapter type and theme
          final backgroundColor = controller.chapterType == ChapterType.image
              ? Colors.black
              : AppColors.getReadingBackgroundColor(controller.readingTheme);

          return Scaffold(
            backgroundColor: backgroundColor,
            body: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              color: backgroundColor,
              child: controller.hasError
                  ? _buildErrorView(controller.errorMessage)
                  : Stack(
                      children: [
                        // Main content
                        _buildContent(controller),
                        
                        // Top bar with title and chapter name
                        if (_showControls) _buildTopBar(controller),
                        
                        // Theme selector (only for text chapters)
                        if (_showThemeSelector && controller.chapterType == ChapterType.text)
                          _buildThemeSelector(controller),
                        
                        // Bottom navigation controls
                        if (_showControls && !controller.isReadingFullBook) 
                          _buildBottomControls(controller),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  /// Build error view
  Widget _buildErrorView(String message) {
    return Consumer<ReaderController>(
      builder: (context, controller, child) {
        final textColor = controller.chapterType == ChapterType.image
            ? Colors.white
            : AppColors.getReadingTextColor(controller.readingTheme);
        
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
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: textColor.withOpacity(0.8),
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
      },
    );
  }

  /// Build main content area
  /// Displays different UI based on chapter type (image vs text)
  Widget _buildContent(ReaderController controller) {
    if (controller.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (!controller.hasContent) {
      final textColor = controller.chapterType == ChapterType.image
          ? Colors.white70
          : AppColors.getReadingTextColor(controller.readingTheme);
      
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              controller.chapterType == ChapterType.image
                  ? Icons.image_not_supported
                  : Icons.text_fields,
              size: 64,
              color: controller.chapterType == ChapterType.image 
                  ? Colors.white54 
                  : textColor.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'No content available',
              style: TextStyle(
                fontSize: 18,
                color: textColor,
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
    final textColor = AppColors.getReadingTextColor(controller.readingTheme);
    
    return GestureDetector(
      onTap: () {
        if (_showThemeSelector) {
          setState(() {
            _showThemeSelector = false;
          });
        } else {
          _toggleControls();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        color: AppColors.getReadingBackgroundColor(controller.readingTheme),
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SelectableText(
            controller.currentChapterText,
            style: TextStyle(
              fontSize: 18,
              height: 1.8,
              color: textColor,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.justify,
          ),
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
    final iconColor = controller.chapterType == ChapterType.image
        ? Colors.white
        : AppColors.getReadingIconColor(controller.readingTheme);
    final textColor = controller.chapterType == ChapterType.image
        ? Colors.white
        : AppColors.getReadingTextColor(controller.readingTheme);
    final secondaryTextColor = controller.chapterType == ChapterType.image
        ? Colors.white70
        : AppColors.getReadingSecondaryTextColor(controller.readingTheme);
    final controlColor = controller.chapterType == ChapterType.image
        ? Colors.black
        : AppColors.getReadingControlColor(controller.readingTheme);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                controlColor,
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: iconColor),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.comicTitle,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      controller.currentChapterName,
                      style: TextStyle(
                        color: secondaryTextColor,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Theme switcher button (only for text chapters)
              if (controller.chapterType == ChapterType.text)
                IconButton(
                  icon: Icon(Icons.palette, color: iconColor),
                  onPressed: () {
                    setState(() {
                      _showThemeSelector = !_showThemeSelector;
                    });
                  },
                  tooltip: 'Reading Theme',
                ),
              if (!controller.isReadingFullBook && controller.totalChapters > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Text(
                    '${controller.currentChapterIndex + 1}/${controller.totalChapters}',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build bottom navigation controls
  /// Only shown in chapter-by-chapter mode
  Widget _buildBottomControls(ReaderController controller) {
    final iconColor = controller.chapterType == ChapterType.image
        ? Colors.white
        : AppColors.getReadingIconColor(controller.readingTheme);
    final controlColor = controller.chapterType == ChapterType.image
        ? Colors.black
        : AppColors.getReadingControlColor(controller.readingTheme);

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                controlColor,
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
                icon: Icon(Icons.list, color: iconColor),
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

  /// Build theme selector overlay
  Widget _buildThemeSelector(ReaderController controller) {
    final backgroundColor = AppColors.getReadingBackgroundColor(controller.readingTheme);
    final textColor = AppColors.getReadingTextColor(controller.readingTheme);
    final iconColor = AppColors.getReadingIconColor(controller.readingTheme);

    return Positioned(
      top: 80,
      right: 16,
      child: AnimatedOpacity(
        opacity: _showThemeSelector ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !_showThemeSelector,
          child: Container(
            width: 200,
            decoration: BoxDecoration(
              color: backgroundColor.withOpacity(0.95),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    'Reading Theme',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                ...ReadingTheme.values.map((theme) {
                  final isSelected = controller.readingTheme == theme;
                  return InkWell(
                    onTap: () async {
                      await controller.changeReadingTheme(theme);
                      setState(() {
                        _showThemeSelector = false;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withOpacity(0.1)
                            : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: AppColors.getReadingBackgroundColor(theme),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.grey.withOpacity(0.3),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              theme.displayName,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check,
                              color: AppColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
