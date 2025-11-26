/// Enum to represent chapter content type
enum ChapterType {
  image, // Image-based chapter (manga/comics)
  text,  // Text-based chapter (novels/text content)
}

/// Chapter model representing a single chapter in a comic
class Chapter {
  final String id;
  final String title;
  final ChapterType type; // enum: image or text
  final List<String>? images;
  final String? textContent;

  const Chapter({
    required this.id,
    required this.title,
    required this.type,
    this.images,
    this.textContent,
  });

  /// Factory method to create from Map
  factory Chapter.fromMap(Map<String, dynamic> map) {
    final typeStr = map['type'] as String? ?? 'image';
    final chapterType = typeStr == 'text' ? ChapterType.text : ChapterType.image;
    
    return Chapter(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Chapter',
      type: chapterType,
      images: map['images'] != null ? List<String>.from(map['images'] as List) : null,
      textContent: map['textContent'] as String?,
    );
  }

  /// Convert to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type == ChapterType.text ? 'text' : 'image',
      'images': images,
      'textContent': textContent,
    };
  }
}

/// Comic model representing a comic/manga/book
class Comic {
  final String id;
  final String title;
  final String image;
  final String author;
  final String description;
  final List<Chapter> chapters;
  final double? rating;
  final int? views;

  const Comic({
    required this.id,
    required this.title,
    required this.image,
    required this.author,
    required this.description,
    required this.chapters,
    this.rating,
    this.views,
  });

  /// Detect if comic is image-based or text-based
  /// Returns true if all chapters are image-based, false if all are text-based
  /// Returns true by default if no chapters
  bool get isImageBased {
    if (chapters.isEmpty) return true;
    return chapters.every((chapter) => chapter.type == ChapterType.image);
  }

  bool get isTextBased {
    if (chapters.isEmpty) return false;
    return chapters.every((chapter) => chapter.type == ChapterType.text);
  }

  // Factory method to create from Map (for navigation arguments)
  factory Comic.fromMap(Map<String, dynamic> map) {
    List<Chapter> chaptersList = [];
    if (map['chapters'] != null) {
      final chaptersData = map['chapters'] as List;
      chaptersList = chaptersData
          .map((chapterData) => Chapter.fromMap(
                chapterData is Map<String, dynamic>
                    ? chapterData
                    : {'id': '', 'title': chapterData.toString(), 'type': 'image'},
              ))
          .toList();
    }

    return Comic(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown',
      image: map['image'] as String? ?? 'assets/images/placeholder.jpg',
      author: map['author'] as String? ?? 'Unknown Author',
      description: map['description'] as String? ?? 'No description available.',
      chapters: chaptersList,
      rating: map['rating'] as double?,
      views: map['views'] as int?,
    );
  }

  // Convert to Map (for navigation arguments)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'image': image,
      'author': author,
      'description': description,
      'chapters': chapters.map((chapter) => chapter.toMap()).toList(),
      'rating': rating,
      'views': views,
    };
  }

  // Factory method for Firebase DocumentSnapshot (for future use)
  factory Comic.fromFirestore(Map<String, dynamic> doc, String id) {
    List<Chapter> chaptersList = [];
    if (doc['chapters'] != null) {
      final chaptersData = doc['chapters'] as List;
      chaptersList = chaptersData
          .map((chapterData) => Chapter.fromMap(
                chapterData is Map<String, dynamic>
                    ? chapterData
                    : {'id': '', 'title': chapterData.toString(), 'type': 'image'},
              ))
          .toList();
    }

    return Comic(
      id: id,
      title: doc['title'] as String? ?? 'Unknown',
      image: doc['image'] as String? ?? 'assets/images/placeholder.jpg',
      author: doc['author'] as String? ?? 'Unknown Author',
      description: doc['description'] as String? ?? 'No description available.',
      chapters: chaptersList,
      rating: (doc['rating'] as num?)?.toDouble(),
      views: doc['views'] as int?,
    );
  }
}

