import 'package:flutter/foundation.dart';

/// Enum to represent book content type
enum BookType {
  image, // Image-based book (manga/comics)
  text,  // Text-based book (novels/text content)
}

/// Controller for managing full book reader state and business logic
/// Handles both image-based and text-based full books (not chapter-based)
class FullBookReaderController extends ChangeNotifier {
  // Book information
  String _bookId = '';
  String _bookTitle = '';
  BookType _bookType = BookType.image;
  
  // Image-based book content
  List<String> _bookImages = [];
  
  // Text-based book content
  String _bookTextContent = '';
  
  // UI state
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  
  // Scroll position tracking
  double _scrollPosition = 0.0;

  // Getters
  String get bookId => _bookId;
  String get bookTitle => _bookTitle;
  BookType get bookType => _bookType;
  List<String> get bookImages => _bookImages;
  String get bookTextContent => _bookTextContent;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String get errorMessage => _errorMessage;
  double get scrollPosition => _scrollPosition;
  
  /// Check if book has content
  bool get hasContent {
    if (_bookType == BookType.image) {
      return _bookImages.isNotEmpty;
    } else {
      return _bookTextContent.isNotEmpty;
    }
  }

  /// Initialize full book reader with book data
  /// 
  /// Parameters:
  /// - [bookId]: Unique identifier for the book
  /// - [bookTitle]: Title of the book
  /// - [bookType]: Type of book ('text' or 'image')
  /// - [images]: List of image URLs for image-based books
  /// - [textContent]: Full text content for text-based books
  Future<void> initializeFullBook({
    required String bookId,
    required String bookTitle,
    String? bookType,
    List<String>? images,
    String? textContent,
  }) async {
    _isLoading = true;
    _hasError = false;
    _errorMessage = '';
    notifyListeners();

    try {
      _bookId = bookId;
      _bookTitle = bookTitle;
      
      // Parse book type
      if (bookType != null) {
        if (bookType.toLowerCase() == 'text') {
          _bookType = BookType.text;
        } else if (bookType.toLowerCase() == 'image') {
          _bookType = BookType.image;
        } else {
          _bookType = BookType.image; // Default to image
        }
      } else {
        // Auto-detect from provided content
        if (textContent != null && textContent.isNotEmpty) {
          _bookType = BookType.text;
        } else if (images != null && images.isNotEmpty) {
          _bookType = BookType.image;
        } else {
          _bookType = BookType.image; // Default
        }
      }

      // Load content based on type
      if (_bookType == BookType.image) {
        if (images != null && images.isNotEmpty) {
          _bookImages = images;
        } else {
          // Generate dummy images if not provided
          _bookImages = _generateDummyImages();
        }
      } else {
        if (textContent != null && textContent.isNotEmpty) {
          _bookTextContent = textContent;
        } else {
          // Generate dummy text if not provided
          _bookTextContent = _generateDummyText();
        }
      }

      // Simulate loading delay for better UX
      await Future.delayed(const Duration(milliseconds: 300));
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _hasError = true;
      _errorMessage = 'Failed to load book: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Reset scroll position to top
  void resetScroll() {
    _scrollPosition = 0.0;
    notifyListeners();
  }

  /// Update scroll position
  void updateScrollPosition(double position) {
    _scrollPosition = position;
    // Don't notify listeners on every scroll update to avoid performance issues
  }

  /// Refresh book content
  Future<void> refreshBook() async {
    await initializeFullBook(
      bookId: _bookId,
      bookTitle: _bookTitle,
      bookType: _bookType == BookType.text ? 'text' : 'image',
      images: _bookType == BookType.image ? _bookImages : null,
      textContent: _bookType == BookType.text ? _bookTextContent : null,
    );
  }

  /// Generate dummy images for fallback
  List<String> _generateDummyImages() {
    return List.generate(
      20,
      (index) => 'https://picsum.photos/800/1200?random=${_bookId}_$index',
    );
  }

  /// Generate dummy text content for fallback
  String _generateDummyText() {
    return '''Chapter 1: The Beginning

In a world where stories come to life, there lived a young reader who discovered the power of imagination. This is the tale of how one person's love for books transformed an entire community.

The morning sun cast golden rays through the library windows, illuminating dust particles dancing in the air. Sarah, a passionate bookworm, sat in her favorite corner, surrounded by towering shelves filled with countless adventures waiting to be explored.

As she opened her latest find, the pages seemed to whisper secrets of distant lands and forgotten times. Each word painted vivid pictures in her mind, transporting her to realms beyond imagination.

Chapter 2: The Discovery

Days turned into weeks as Sarah delved deeper into the mysteries of literature. She discovered that books were not just collections of words, but gateways to infinite possibilities. Every story she read added a new layer to her understanding of the world.

The characters she met became her friends, the places she visited became her memories, and the lessons she learned shaped her character. Through reading, she found courage, wisdom, and the strength to face life's challenges.

Chapter 3: The Transformation

Word of Sarah's passion spread throughout the town. People began to see books in a new light, not as mere objects, but as treasures of knowledge and entertainment. The local library became a hub of activity, with people of all ages gathering to share stories and discover new worlds.

Sarah's journey taught everyone that reading is not just a hobby, but a way of life. It opens minds, expands horizons, and connects us to the collective wisdom of humanity. In the pages of books, we find ourselves, our dreams, and our potential.

Chapter 4: The Legacy

Years passed, and Sarah's influence continued to grow. The library she once frequented became a center of learning and inspiration. New generations of readers discovered the magic she had found, and the cycle of discovery continued.

The story of Sarah reminds us that books are not just paper and ink, but vessels of knowledge, emotion, and transformation. They connect us across time and space, allowing us to experience lives we never lived and worlds we never visited.

Chapter 5: The End

As the final pages turned, Sarah realized that every book she read was a chapter in her own life story. The stories she consumed became part of her, shaping her thoughts, actions, and dreams. In reading, she found not just entertainment, but a path to understanding herself and the world around her.

The End''';
  }

  @override
  void dispose() {
    super.dispose();
  }
}

