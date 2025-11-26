import 'package:flutter/foundation.dart';

/// Enum to represent chapter content type
enum ChapterType {
  image, // Image-based chapter (manga/comics)
  text,  // Text-based chapter (novels/text content)
}

/// Controller for managing reader state and chapter navigation
/// Supports both image-based and text-based chapters
class ReaderController extends ChangeNotifier {
  // Comic information
  String _comicTitle = '';
  String _comicId = '';
  List<String> _chapters = [];
  
  // Current chapter state
  int _currentChapterIndex = 0;
  String _currentChapterName = '';
  ChapterType _chapterType = ChapterType.image;
  
  // Image-based chapter content
  List<String> _currentChapterImages = [];
  
  // Text-based chapter content
  String _currentChapterText = '';
  
  // UI state
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';

  // Getters
  String get comicTitle => _comicTitle;
  String get comicId => _comicId;
  List<String> get chapters => _chapters;
  int get currentChapterIndex => _currentChapterIndex;
  String get currentChapterName => _currentChapterName;
  ChapterType get chapterType => _chapterType;
  List<String> get currentChapterImages => _currentChapterImages;
  String get currentChapterText => _currentChapterText;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String get errorMessage => _errorMessage;
  
  bool get hasPreviousChapter => _currentChapterIndex > 0;
  bool get hasNextChapter => _currentChapterIndex < _chapters.length - 1;
  int get totalChapters => _chapters.length;
  
  /// Check if current chapter has content
  bool get hasContent {
    if (_chapterType == ChapterType.image) {
      return _currentChapterImages.isNotEmpty;
    } else {
      return _currentChapterText.isNotEmpty;
    }
  }

  /// Initialize reader with comic data
  /// Supports both image-based and text-based chapters
  void initialize({
    required String comicTitle,
    required String comicId,
    required String chapterName,
    required int chapterIndex,
    List<String>? chapters,
    List<String>? images,
    String? textContent,
    ChapterType? chapterType,
  }) {
    _comicTitle = comicTitle;
    _comicId = comicId;
    _currentChapterName = chapterName;
    _currentChapterIndex = chapterIndex;
    
    // Use provided chapters or generate dummy list
    _chapters = chapters ?? _generateDummyChapters();
    
    // Ensure chapter index is valid
    if (_currentChapterIndex < 0 || _currentChapterIndex >= _chapters.length) {
      _currentChapterIndex = 0;
      _currentChapterName = _chapters.isNotEmpty ? _chapters[0] : 'Chapter 1';
    }
    
    // Detect or set chapter type
    if (chapterType != null) {
      _chapterType = chapterType;
    } else {
      // Auto-detect: if images provided, use image type; if text provided, use text type
      if (images != null && images.isNotEmpty) {
        _chapterType = ChapterType.image;
      } else if (textContent != null && textContent.isNotEmpty) {
        _chapterType = ChapterType.text;
      } else {
        // Default to image type if nothing provided
        _chapterType = ChapterType.image;
      }
    }
    
    // Load chapter content based on type
    _loadChapterContent(images: images, textContent: textContent);
    
    notifyListeners();
  }

  /// Load content for current chapter
  /// Handles both image-based and text-based chapters
  void _loadChapterContent({
    List<String>? images,
    String? textContent,
  }) {
    _isLoading = true;
    _hasError = false;
    _errorMessage = '';
    notifyListeners();

    try {
      if (_chapterType == ChapterType.image) {
        // Load image-based content
        if (images != null && images.isNotEmpty) {
          _currentChapterImages = images;
          _currentChapterText = ''; // Clear text content
        } else {
          _currentChapterImages = _generateDummyImages();
          _currentChapterText = '';
        }
      } else {
        // Load text-based content
        if (textContent != null && textContent.isNotEmpty) {
          _currentChapterText = textContent;
          _currentChapterImages = []; // Clear image content
        } else {
          _currentChapterText = _generateDummyText();
          _currentChapterImages = [];
        }
      }
      
      _isLoading = false;
    } catch (e) {
      _hasError = true;
      _errorMessage = 'Failed to load chapter content: ${e.toString()}';
      _isLoading = false;
      _currentChapterImages = [];
      _currentChapterText = '';
    }
    
    notifyListeners();
  }

  /// Navigate to previous chapter
  /// Maintains current chapter type
  Future<void> goToPreviousChapter() async {
    if (!hasPreviousChapter) return;
    
    _currentChapterIndex--;
    _currentChapterName = _chapters[_currentChapterIndex];
    _loadChapterContent(); // Will use current type and generate dummy content
  }

  /// Navigate to next chapter
  /// Maintains current chapter type
  Future<void> goToNextChapter() async {
    if (!hasNextChapter) return;
    
    _currentChapterIndex++;
    _currentChapterName = _chapters[_currentChapterIndex];
    _loadChapterContent(); // Will use current type and generate dummy content
  }

  /// Navigate to specific chapter by index
  /// Maintains current chapter type
  Future<void> goToChapter(int index) async {
    if (index < 0 || index >= _chapters.length) return;
    
    _currentChapterIndex = index;
    _currentChapterName = _chapters[index];
    _loadChapterContent(); // Will use current type and generate dummy content
  }

  /// Generate dummy chapters list if not provided
  List<String> _generateDummyChapters() {
    return List.generate(
      10,
      (index) => 'Chapter ${index + 1}',
    );
  }

  /// Generate dummy images for image-based chapters
  List<String> _generateDummyImages() {
    // Generate dummy image URLs or placeholder content
    return List.generate(
      15,
      (index) => 'https://picsum.photos/800/1200?random=${_comicId.hashCode + _currentChapterIndex * 100 + index}',
    );
  }

  /// Generate dummy text content for text-based chapters
  String _generateDummyText() {
    // Generate dummy paragraphs for text-based chapters
    final paragraphs = List.generate(
      20,
      (index) => _generateDummyParagraph(index + 1),
    );
    return paragraphs.join('\n\n');
  }

  /// Generate a single dummy paragraph
  String _generateDummyParagraph(int paragraphNumber) {
    return 'This is paragraph $paragraphNumber of Chapter ${_currentChapterIndex + 1} in "$_comicTitle". '
           'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore '
           'et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut '
           'aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum '
           'dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui '
           'officia deserunt mollit anim id est laborum. Sed ut perspiciatis unde omnis iste natus error sit '
           'voluptatem accusantium doloremque laudantium, totam rem aperiam, eaque ipsa quae ab illo inventore '
           'veritatis et quasi architecto beatae vitae dicta sunt explicabo.';
  }

  /// Refresh current chapter
  Future<void> refreshChapter() async {
    _loadChapterContent();
  }

  /// Clear all state
  void clear() {
    _comicTitle = '';
    _comicId = '';
    _chapters = [];
    _currentChapterIndex = 0;
    _currentChapterName = '';
    _chapterType = ChapterType.image;
    _currentChapterImages = [];
    _currentChapterText = '';
    _isLoading = false;
    _hasError = false;
    _errorMessage = '';
    notifyListeners();
  }
}

