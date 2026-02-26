import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum for comic status
enum ComicStatus {
  ongoing,
  completed,
  hiatus;

  String get displayName {
    switch (this) {
      case ComicStatus.ongoing:
        return 'Đang tiến hành';
      case ComicStatus.completed:
        return 'Hoàn thành';
      case ComicStatus.hiatus:
        return 'Tạm dừng';
    }
  }

  static ComicStatus fromString(String value) {
    return ComicStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ComicStatus.ongoing,
    );
  }
}

/// Comic model - represents metadata stored in Firestore
/// Images stored in Cloudinary
class Comic {
  final String id;
  final String title;
  final String slug;
  final String description;
  final String author;
  final String artist;
  final ComicStatus status;
  final List<String> genres;
  final List<String> tags;
  final int price; // VND, stored as int
  final bool isFree;
  final String coverUrl; // Cloudinary URL
  final int totalChapters;
  final int viewCount;
  final int likeCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Comic({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.author,
    required this.artist,
    required this.status,
    required this.genres,
    required this.tags,
    required this.price,
    required this.isFree,
    required this.coverUrl,
    required this.totalChapters,
    required this.viewCount,
    required this.likeCount,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create Comic from Firestore document
  factory Comic.fromMap(Map<String, dynamic> map, String id) {
    return Comic(
      id: id,
      title: map['title'] as String? ?? '',
      slug: map['slug'] as String? ?? '',
      description: map['description'] as String? ?? '',
      author: map['author'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      status: ComicStatus.fromString(map['status'] as String? ?? 'ongoing'),
      genres: List<String>.from(map['genres'] as List? ?? []),
      tags: List<String>.from(map['tags'] as List? ?? []),
      price: map['price'] as int? ?? 0,
      isFree: map['isFree'] as bool? ?? true,
      coverUrl: map['coverUrl'] as String? ?? '',
      totalChapters: map['totalChapters'] as int? ?? 0,
      viewCount: map['viewCount'] as int? ?? 0,
      likeCount: map['likeCount'] as int? ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Create Comic from Firestore DocumentSnapshot
  factory Comic.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comic.fromMap(data, doc.id);
  }

  /// Convert Comic to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'slug': slug,
      'description': description,
      'author': author,
      'artist': artist,
      'status': status.name,
      'genres': genres,
      'tags': tags,
      'price': price,
      'isFree': isFree,
      'coverUrl': coverUrl,
      'totalChapters': totalChapters,
      'viewCount': viewCount,
      'likeCount': likeCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Comic copyWith({
    String? id,
    String? title,
    String? slug,
    String? description,
    String? author,
    String? artist,
    ComicStatus? status,
    List<String>? genres,
    List<String>? tags,
    int? price,
    bool? isFree,
    String? coverUrl,
    int? totalChapters,
    int? viewCount,
    int? likeCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Comic(
      id: id ?? this.id,
      title: title ?? this.title,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      author: author ?? this.author,
      artist: artist ?? this.artist,
      status: status ?? this.status,
      genres: genres ?? this.genres,
      tags: tags ?? this.tags,
      price: price ?? this.price,
      isFree: isFree ?? this.isFree,
      coverUrl: coverUrl ?? this.coverUrl,
      totalChapters: totalChapters ?? this.totalChapters,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Empty comic for initialization
  static Comic empty() {
    return Comic(
      id: '',
      title: '',
      slug: '',
      description: '',
      author: '',
      artist: '',
      status: ComicStatus.ongoing,
      genres: [],
      tags: [],
      price: 0,
      isFree: true,
      coverUrl: '',
      totalChapters: 0,
      viewCount: 0,
      likeCount: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}





