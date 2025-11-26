class Comic {
  final String id;
  final String title;
  final String image;
  final String author;
  final String description;
  final List<String> chapters;
  final double? rating;
  final int? views;
  final String? chapterType; // 'image' or 'text' - detected from provided data

  const Comic({
    required this.id,
    required this.title,
    required this.image,
    required this.author,
    required this.description,
    required this.chapters,
    this.rating,
    this.views,
    this.chapterType, // Optional: 'image' or 'text'
  });

  /// Detect if comic is image-based or text-based
  /// Returns 'image' by default if not specified
  bool get isImageBased => chapterType != 'text';
  bool get isTextBased => chapterType == 'text';

  // Factory method to create from Map (for navigation arguments)
  factory Comic.fromMap(Map<String, dynamic> map) {
    return Comic(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown',
      image: map['image'] as String? ?? 'assets/images/placeholder.jpg',
      author: map['author'] as String? ?? 'Unknown Author',
      description: map['description'] as String? ?? 'No description available.',
      chapters: map['chapters'] != null
          ? List<String>.from(map['chapters'] as List)
          : [],
      rating: map['rating'] as double?,
      views: map['views'] as int?,
      chapterType: map['chapterType'] as String?,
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
      'chapters': chapters,
      'rating': rating,
      'views': views,
      'chapterType': chapterType,
    };
  }

  // Factory method for Firebase DocumentSnapshot (for future use)
  factory Comic.fromFirestore(Map<String, dynamic> doc, String id) {
    return Comic(
      id: id,
      title: doc['title'] as String? ?? 'Unknown',
      image: doc['image'] as String? ?? 'assets/images/placeholder.jpg',
      author: doc['author'] as String? ?? 'Unknown Author',
      description: doc['description'] as String? ?? 'No description available.',
      chapters: doc['chapters'] != null
          ? List<String>.from(doc['chapters'] as List)
          : [],
      rating: (doc['rating'] as num?)?.toDouble(),
      views: doc['views'] as int?,
      chapterType: doc['chapterType'] as String?,
    );
  }
}

