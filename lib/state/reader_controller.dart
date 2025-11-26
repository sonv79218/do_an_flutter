import 'package:flutter/foundation.dart';
import '../data/models/comic_model.dart';
import '../data/models/reading_theme.dart';
import '../modules/comic/reading_theme_service.dart';

/// Controller for managing reader state and chapter navigation
/// Supports both chapter-by-chapter and full book reading modes
class ReaderController extends ChangeNotifier {
  // Comic information
  Comic? _comic;
  bool _isReadingFullBook = false;
  
  // Current chapter state
  int _currentChapterIndex = 0;
  Chapter? _currentChapter;
  ChapterType _chapterType = ChapterType.image;
  
  // Image-based chapter content
  List<String> _currentChapterImages = [];
  
  // Text-based chapter content
  String _currentChapterText = '';
  
  // Reading theme (only applies to text-based chapters)
  ReadingTheme _readingTheme = ReadingTheme.light;
  final ReadingThemeService _themeService = ReadingThemeService();
  bool _isThemeInitialized = false;
  
  // UI state
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';

  // Getters
  Comic? get comic => _comic;
  bool get isReadingFullBook => _isReadingFullBook;
  int get currentChapterIndex => _currentChapterIndex;
  Chapter? get currentChapter => _currentChapter;
  ChapterType get chapterType => _chapterType;
  List<String> get currentChapterImages => _currentChapterImages;
  String get currentChapterText => _currentChapterText;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String get errorMessage => _errorMessage;
  ReadingTheme get readingTheme => _readingTheme;
  
  String get comicTitle => _comic?.title ?? '';
  String get comicId => _comic?.id ?? '';
  String get currentChapterName => _currentChapter?.title ?? '';
  List<Chapter> get chapters => _comic?.chapters ?? [];
  
  bool get hasPreviousChapter {
    if (_isReadingFullBook) return false;
    return _currentChapterIndex > 0;
  }
  
  bool get hasNextChapter {
    if (_isReadingFullBook) return false;
    return _currentChapterIndex < chapters.length - 1;
  }
  
  int get totalChapters => chapters.length;
  
  /// Check if current chapter has content
  bool get hasContent {
    if (_chapterType == ChapterType.image) {
      return _currentChapterImages.isNotEmpty;
    } else {
      return _currentChapterText.isNotEmpty;
    }
  }

  /// Initialize reader with Comic object
  /// Supports both chapter-by-chapter and full book reading
  /// 
  /// Parameters:
  /// - comic: Comic object (required)
  /// - chapterIndex: Optional chapter index (null if reading full book)
  /// - readFullBook: Optional flag to read full book (defaults to false)
  Future<void> initialize({
    required Comic comic,
    int? chapterIndex,
    bool readFullBook = false,
  }) async {
    _comic = comic;
    _isReadingFullBook = readFullBook;
    
    _isLoading = true;
    _hasError = false;
    _errorMessage = '';
    notifyListeners();

    // Load reading theme preference (only for text chapters)
    if (!_isThemeInitialized) {
      _readingTheme = await _themeService.getReadingTheme();
      _isThemeInitialized = true;
    }

    try {
      if (comic.chapters.isEmpty) {
        _hasError = true;
        _errorMessage = 'Comic has no chapters available';
        _isLoading = false;
        notifyListeners();
        return;
      }

      if (readFullBook) {
        _readFullBook();
      } else {
        // Reading by chapter
        final index = chapterIndex ?? 0;
        if (index < 0 || index >= comic.chapters.length) {
          _hasError = true;
          _errorMessage = 'Invalid chapter index';
          _isLoading = false;
          notifyListeners();
          return;
        }
        _currentChapterIndex = index;
        _loadChapter(comic.chapters[index]);
      }
    } catch (e) {
      _hasError = true;
      _errorMessage = 'Failed to initialize reader: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Read full book by combining all chapters
  void _readFullBook() {
    if (_comic == null || _comic!.chapters.isEmpty) return;
    
    // Determine book type from first chapter
    final firstChapter = _comic!.chapters.first;
    _chapterType = firstChapter.type;
    
    if (_chapterType == ChapterType.image) {
      // Combine all images from all chapters
      _currentChapterImages = [];
      for (final chapter in _comic!.chapters) {
        if (chapter.images != null && chapter.images!.isNotEmpty) {
          _currentChapterImages.addAll(chapter.images!);
        } else {
          // Generate dummy images if chapter has no images
          _currentChapterImages.addAll(_generateDummyImagesForChapter(chapter));
        }
      }
      _currentChapterText = '';
    } else {
      // Combine all text content from all chapters
      _currentChapterText = '';
      for (final chapter in _comic!.chapters) {
        if (chapter.textContent != null && chapter.textContent!.isNotEmpty) {
          _currentChapterText += '${chapter.title}\n\n${chapter.textContent}\n\n---\n\n';
        } else {
          // Generate dummy text if chapter has no text
          _currentChapterText += '${chapter.title}\n\n${_generateDummyTextForChapter(chapter)}\n\n---\n\n';
        }
      }
      _currentChapterImages = [];
    }
    
    // Create a virtual "full book" chapter
    _currentChapter = Chapter(
      id: 'full_book',
      title: 'Full Book',
      type: _chapterType,
      images: _chapterType == ChapterType.image ? _currentChapterImages : null,
      textContent: _chapterType == ChapterType.text ? _currentChapterText : null,
    );
    
    _currentChapterIndex = 0; // Not used in full book mode
    _isLoading = false;
    notifyListeners();
  }

  /// Load a specific chapter
  void _loadChapter(Chapter chapter) {
    _currentChapter = chapter;
    _chapterType = chapter.type;
    
    if (_chapterType == ChapterType.image) {
      if (chapter.images != null && chapter.images!.isNotEmpty) {
        _currentChapterImages = chapter.images!;
      } else {
        _currentChapterImages = _generateDummyImagesForChapter(chapter);
      }
      _currentChapterText = '';
    } else {
      if (chapter.textContent != null && chapter.textContent!.isNotEmpty) {
        _currentChapterText = chapter.textContent!;
      } else {
        _currentChapterText = _generateDummyTextForChapter(chapter);
      }
      _currentChapterImages = [];
    }
    
    _isLoading = false;
    notifyListeners();
  }

  /// Navigate to previous chapter
  /// Only works in chapter-by-chapter mode
  Future<void> goToPreviousChapter() async {
    if (_isReadingFullBook || !hasPreviousChapter || _comic == null) return;
    
    _currentChapterIndex--;
    _loadChapter(_comic!.chapters[_currentChapterIndex]);
  }

  /// Navigate to next chapter
  /// Only works in chapter-by-chapter mode
  Future<void> goToNextChapter() async {
    if (_isReadingFullBook || !hasNextChapter || _comic == null) return;
    
    _currentChapterIndex++;
    _loadChapter(_comic!.chapters[_currentChapterIndex]);
  }

  /// Navigate to specific chapter by index
  /// Only works in chapter-by-chapter mode
  Future<void> goToChapter(int index) async {
    if (_isReadingFullBook || _comic == null) return;
    if (index < 0 || index >= _comic!.chapters.length) return;
    
    _currentChapterIndex = index;
    _loadChapter(_comic!.chapters[index]);
  }

  /// Switch to full book reading mode
  void readFullBook() {
    if (_comic == null) return;
    _isReadingFullBook = true;
    _readFullBook();
  }

  /// Generate dummy images for a chapter
  List<String> _generateDummyImagesForChapter(Chapter chapter) {
    return List.generate(
      15,
      (index) => 'https://picsum.photos/800/1200?random=${chapter.id.hashCode + index}',
    );
  }

  /// Generate dummy text content for a chapter
  String _generateDummyTextForChapter(Chapter chapter) {
    final paragraphs = List.generate(
      20,
      (index) => _generateDummyParagraph(chapter, index + 1),
    );
    return paragraphs.join('\n\n');
  }

  /// Generate a single dummy paragraph
  String _generateDummyParagraph(Chapter chapter, int paragraphNumber) {
    return 'This is paragraph $paragraphNumber of "${chapter.title}" in "$comicTitle". '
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
    if (_isReadingFullBook) {
      _readFullBook();
    } else if (_currentChapter != null) {
      _loadChapter(_currentChapter!);
    }
  }

  /// Change reading theme (only applies to text-based chapters)
  /// Theme is persisted and will be remembered for future sessions
  Future<void> changeReadingTheme(ReadingTheme theme) async {
    if (_readingTheme == theme) return;
    
    _readingTheme = theme;
    await _themeService.saveReadingTheme(theme);
    notifyListeners();
  }

  /// Clear all state
  void clear() {
    _comic = null;
    _isReadingFullBook = false;
    _currentChapterIndex = 0;
    _currentChapter = null;
    _chapterType = ChapterType.image;
    _currentChapterImages = [];
    _currentChapterText = '';
    _isLoading = false;
    _hasError = false;
    _errorMessage = '';
    notifyListeners();
  }
}
