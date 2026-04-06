import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/genres.dart';
import '../../../core/utils/keyword_utils.dart';

/// Enum for comic approval status
enum ApprovalStatus {
  pending,
  approved,
  rejected;

  String get value => name;

  String get displayName {
    switch (this) {
      case ApprovalStatus.pending:
        return 'Chờ duyệt';
      case ApprovalStatus.approved:
        return 'Đã duyệt';
      case ApprovalStatus.rejected:
        return 'Từ chối';
    }
  }

  static ApprovalStatus fromString(String value) {
    return ApprovalStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ApprovalStatus.pending,
    );
  }
}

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
/// Note: Primary monetization is per-chapter, but comic can also have a base price
class Comic {
  final String id;
  final String title;
  final String slug;
  final String description;
  final String author;
  final String authorId; // Firebase Auth UID of the creator
  final String artist;
  final ComicStatus status;
  final ApprovalStatus approvalStatus; // For approval workflow
  final List<String> genres;
  final List<String> tags;
  // final int coin; // Base coin price (for reference/future use)
  final bool isFree; // Overall comic status (can be overridden by chapters)
  final String coverUrl; // Cloudinary URL
  final int totalChapters;
  final int viewCount;
  final int likeCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> titleKeywords; // Pre-computed search keywords for recommendations
// tạo object
  const Comic({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.author,
    required this.authorId,
    required this.artist,
    required this.status,
    required this.approvalStatus,
    required this.genres,
    required this.tags,
    // required this.coin,
    required this.isFree,
    required this.coverUrl,
    required this.totalChapters,
    required this.viewCount,
    required this.likeCount,
    required this.createdAt,
    required this.updatedAt,
    this.titleKeywords = const [],
  });

  /// Create Comic from Firestore document
  /// adapter dịch data từ Firestore về model
  /// Genres are automatically normalized to valid genres
  factory Comic.fromMap(Map<String, dynamic> map, String id) {
    // Handle coin field - Firestore may return int or double
    // final coinValue = map['coin'] ?? map['price'] ?? 0;
    // final coin = coinValue is int ? coinValue : (coinValue as double).toInt();
    
    // Normalize genres to valid values
    final rawGenres = List<String>.from(map['genres'] as List? ?? []);
    final normalizedGenres = AppGenres.normalizeList(rawGenres);
    
    // Generate title keywords if not present
    final titleKeywordsRaw = List<String>.from(map['titleKeywords'] as List? ?? []);
    final title = map['title'] as String? ?? '';
    final rawTags = List<String>.from(map['tags'] as List? ?? []);
    final titleKeywords = titleKeywordsRaw.isNotEmpty 
        ? titleKeywordsRaw 
        : _generateTitleKeywords(title, genres: rawGenres, tags: rawTags);

    return Comic(
      id: id,
      title: title,
      slug: map['slug'] as String? ?? '',
      description: map['description'] as String? ?? '',
      author: map['author'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      status: ComicStatus.fromString(map['status'] as String? ?? 'ongoing'),
      approvalStatus: ApprovalStatus.fromString(map['approvalStatus'] as String? ?? 'pending'),
      genres: normalizedGenres,
      tags: List<String>.from(map['tags'] as List? ?? []),
      // coin: coin,
      isFree: map['isFree'] as bool? ?? true,
      coverUrl: map['coverUrl'] as String? ?? '',
      totalChapters: map['totalChapters'] as int? ?? 0,
      viewCount: map['viewCount'] as int? ?? 0,
      likeCount: map['likeCount'] as int? ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      titleKeywords: titleKeywords,
    );
  }

  /// Generate title keywords from title for search optimization
  /// Uses KeywordUtils for comprehensive Vietnamese accent removal and synonym mapping
  static List<String> _generateTitleKeywords(
    String title, {
    List<String>? genres,
    List<String>? tags,
  }) {
    if (title.isEmpty) return [];
    
    // Use KeywordUtils for comprehensive keyword generation
    final keywords = KeywordUtils.generateKeywords(
      title,
      genres ?? [],
      tags ?? [],
    );
    
    return keywords.toList();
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
      'authorId': authorId,
      'artist': artist,
      'status': status.name,
      'approvalStatus': approvalStatus.value,
      'genres': genres,
      'tags': tags,
      // 'coin': coin,
      'isFree': isFree,
      'coverUrl': coverUrl,
      'totalChapters': totalChapters,
      'viewCount': viewCount,
      'likeCount': likeCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'titleKeywords': titleKeywords.isNotEmpty 
          ? titleKeywords 
          : _generateTitleKeywords(title, genres: genres, tags: tags),
    };
  }

  /// Create a copy with updated fields
  Comic copyWith({
    String? id,
    String? title,
    String? slug,
    String? description,
    String? author,
    String? authorId,
    String? artist,
    ComicStatus? status,
    ApprovalStatus? approvalStatus,
    List<String>? genres,
    List<String>? tags,
    // int? coin,
    bool? isFree,
    String? coverUrl,
    int? totalChapters,
    int? viewCount,
    int? likeCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? titleKeywords,
  }) {
    return Comic(
      id: id ?? this.id,
      title: title ?? this.title,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      author: author ?? this.author,
      authorId: authorId ?? this.authorId,
      artist: artist ?? this.artist,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      genres: genres ?? this.genres,
      tags: tags ?? this.tags,
      // coin: coin ?? this.coin,
      isFree: isFree ?? this.isFree,
      coverUrl: coverUrl ?? this.coverUrl,
      totalChapters: totalChapters ?? this.totalChapters,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      titleKeywords: titleKeywords ?? this.titleKeywords,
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
      authorId: '',
      artist: '',
      status: ComicStatus.ongoing,
      approvalStatus: ApprovalStatus.pending,
      genres: [],
      tags: [],
      // coin: 0,
      isFree: true,
      coverUrl: '',
      totalChapters: 0,
      viewCount: 0,
      likeCount: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      titleKeywords: [],
    );
  }
}





