import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../state/full_book_reader_controller.dart';

/// Screen for reading full books (not chapter-based)
/// Supports both image-based and text-based books
/// - Image-based: ListView with images and pinch-to-zoom
/// - Text-based: Scrollable SelectableText with proper formatting
class FullBookReaderScreen extends StatefulWidget {
  const FullBookReaderScreen({super.key});

  @override
  State<FullBookReaderScreen> createState() => _FullBookReaderScreenState();
}

class _FullBookReaderScreenState extends State<FullBookReaderScreen> {
  late FullBookReaderController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _controller = FullBookReaderController();
    _initializeFromArguments();
    
    // Listen to scroll position
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Initialize controller from navigation arguments
  void _initializeFromArguments() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final arguments = ModalRoute.of(context)?.settings.arguments;
      
      if (arguments == null) {
        _showErrorDialog('Missing arguments', 'No book data provided');
        Navigator.pop(context);
        return;
      }

      try {
        final args = arguments as Map<String, dynamic>;
        
        final comicId = args['comicId'] as String? ?? '';
        final comicTitle = args['comicTitle'] as String? ?? 'Unknown Book';
        final bookType = args['bookType'] as String?;
        final images = args['images'] as List<String>?;
        final textContent = args['textContent'] as String?;

        _controller.initializeFullBook(
          bookId: comicId,
          bookTitle: comicTitle,
          bookType: bookType,
          images: images,
          textContent: textContent,
        );
      } catch (e) {
        _showErrorDialog('Error', 'Failed to load book: ${e.toString()}');
        Navigator.pop(context);
      }
    });
  }

  /// Handle scroll position updates
  void _onScroll() {
    if (_scrollController.hasClients) {
      _controller.updateScrollPosition(_scrollController.offset);
      
      // Auto-hide controls when scrolling down, show when at top
      if (_scrollController.offset > 100 && _showControls) {
        setState(() {
          _showControls = false;
        });
      } else if (_scrollController.offset <= 100 && !_showControls) {
        setState(() {
          _showControls = true;
        });
      }
    }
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

  /// Scroll to top
  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      _controller.resetScroll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Consumer<FullBookReaderController>(
          builder: (context, controller, child) {
            if (controller.hasError) {
              return _buildErrorView(controller.errorMessage);
            }

            return Stack(
              children: [
                // Main content
                _buildContent(controller),
                
                // Top bar with title
                if (_showControls) _buildTopBar(controller),
                
                // Bottom controls
                if (_showControls && _scrollController.hasClients && _scrollController.offset > 100)
                  _buildBottomControls(),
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
            const Text(
              'Error',
              style: TextStyle(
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
  /// Displays different UI based on book type (image vs text)
  Widget _buildContent(FullBookReaderController controller) {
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
              controller.bookType == BookType.image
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

    // Display content based on book type
    if (controller.bookType == BookType.image) {
      return _buildImageContent(controller);
    } else {
      return _buildTextContent(controller);
    }
  }

  /// Build image-based content with ListView and zoom support
  Widget _buildImageContent(FullBookReaderController controller) {
    return GestureDetector(
      onTap: _toggleControls,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.zero,
        itemCount: controller.bookImages.length,
        itemBuilder: (context, index) {
          return _buildImageItem(controller.bookImages[index], index);
        },
      ),
    );
  }

  /// Build text-based content with SelectableText and proper formatting
  Widget _buildTextContent(FullBookReaderController controller) {
    return GestureDetector(
      onTap: _toggleControls,
      child: Container(
        color: Colors.white,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SelectableText(
            controller.bookTextContent,
            style: const TextStyle(
              fontSize: 18,
              height: 1.8,
              color: Colors.black87,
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
    // Check if it's a network URL or asset path
    final isNetworkUrl = imageUrl.startsWith('http://') || 
                        imageUrl.startsWith('https://');
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 2),
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: isNetworkUrl
            ? Image.network(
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
                  return _buildImageError(index);
                },
              )
            : Image.asset(
                imageUrl,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return _buildImageError(index);
                },
              ),
      ),
    );
  }

  /// Build image error placeholder
  Widget _buildImageError(int index) {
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
  }

  /// Build top bar with book title
  Widget _buildTopBar(FullBookReaderController controller) {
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
                child: Text(
                  controller.bookTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build bottom controls
  Widget _buildBottomControls() {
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
          child: Center(
            child: ElevatedButton.icon(
              onPressed: _scrollToTop,
              icon: const Icon(Icons.arrow_upward),
              label: const Text('Scroll to Top'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

