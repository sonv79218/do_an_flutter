import 'package:cloud_firestore/cloud_firestore.dart';

/// Library Item model - stored at users/{userId}/library/{comicId}
/// Represents a user's library entry for a specific comic
class LibraryItem {
  final String comicId;
  final String? lastChapterId;
  final int lastChapterNumber;
  final DateTime lastReadAt;
  final bool isFavorite;
  final double progress; // 0.0 - 1.0 (global progress across entire comic)
  final DateTime updatedAt;
  
  // New fields for global progress calculation
  final int totalChapters; // Total chapters in the comic
  final int currentPage; // Current page in the current chapter (0-indexed)
  final int chapterTotalPages; // Total pages in the current chapter

  const LibraryItem({
    required this.comicId,
    this.lastChapterId,
    required this.lastChapterNumber,
    required this.lastReadAt,
    this.isFavorite = false,
    this.progress = 0.0,
    required this.updatedAt,
    this.totalChapters = 0,
    this.currentPage = 0,
    this.chapterTotalPages = 0,
  });

  /// Create LibraryItem from Firestore document
  factory LibraryItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LibraryItem(
      comicId: data['comicId'] as String? ?? doc.id,
      lastChapterId: data['lastChapterId'] as String?,
      lastChapterNumber: data['lastChapterNumber'] as int? ?? 0,
      lastReadAt: (data['lastReadAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isFavorite: data['isFavorite'] as bool? ?? false,
      progress: (data['progress'] as num?)?.toDouble() ?? 0.0,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalChapters: data['totalChapters'] as int? ?? 0,
      currentPage: data['currentPage'] as int? ?? 0,
      chapterTotalPages: data['chapterTotalPages'] as int? ?? 0,
    );
  }

  /// Create LibraryItem from Map
  factory LibraryItem.fromMap(Map<String, dynamic> map, String comicId) {
    return LibraryItem(
      comicId: map['comicId'] as String? ?? comicId,
      lastChapterId: map['lastChapterId'] as String?,
      lastChapterNumber: map['lastChapterNumber'] as int? ?? 0,
      lastReadAt: (map['lastReadAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isFavorite: map['isFavorite'] as bool? ?? false,
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalChapters: map['totalChapters'] as int? ?? 0,
      currentPage: map['currentPage'] as int? ?? 0,
      chapterTotalPages: map['chapterTotalPages'] as int? ?? 0,
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'comicId': comicId,
      'lastChapterId': lastChapterId,
      'lastChapterNumber': lastChapterNumber,
      'lastReadAt': Timestamp.fromDate(lastReadAt),
      'isFavorite': isFavorite,
      'progress': progress,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'totalChapters': totalChapters,
      'currentPage': currentPage,
      'chapterTotalPages': chapterTotalPages,
    };
  }

  /// Create a copy with updated fields
  LibraryItem copyWith({
    String? comicId,
    String? lastChapterId,
    int? lastChapterNumber,
    DateTime? lastReadAt,
    bool? isFavorite,
    double? progress,
    DateTime? updatedAt,
    int? totalChapters,
    int? currentPage,
    int? chapterTotalPages,
  }) {
    return LibraryItem(
      comicId: comicId ?? this.comicId,
      lastChapterId: lastChapterId ?? this.lastChapterId,
      lastChapterNumber: lastChapterNumber ?? this.lastChapterNumber,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      isFavorite: isFavorite ?? this.isFavorite,
      progress: progress ?? this.progress,
      updatedAt: updatedAt ?? this.updatedAt,
      totalChapters: totalChapters ?? this.totalChapters,
      currentPage: currentPage ?? this.currentPage,
      chapterTotalPages: chapterTotalPages ?? this.chapterTotalPages,
    );
  }

  /// Empty library item for initialization
  static LibraryItem empty(String comicId) {
    return LibraryItem(
      comicId: comicId,
      lastChapterNumber: 0,
      lastReadAt: DateTime.now(),
      isFavorite: false,
      progress: 0.0,
      updatedAt: DateTime.now(),
      totalChapters: 0,
      currentPage: 0,
      chapterTotalPages: 0,
    );
  }
}


