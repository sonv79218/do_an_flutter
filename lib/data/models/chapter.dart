import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum for chapter approval status
enum ChapterApprovalStatus {
  pending,
  approved,
  rejected;

  String get value => name;

  String get displayName {
    switch (this) {
      case ChapterApprovalStatus.pending:
        return 'Chờ duyệt';
      case ChapterApprovalStatus.approved:
        return 'Đã duyệt';
      case ChapterApprovalStatus.rejected:
        return 'Từ chối';
    }
  }

  static ChapterApprovalStatus fromString(String value) {
    return ChapterApprovalStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ChapterApprovalStatus.pending,
    );
  }
}

/// Chapter model - represents metadata stored in Firestore subcollection
/// Images stored individually in Firebase Storage
class Chapter {
  final String id;
  final int number;
  final String title;
  final List<String> imageUrls; // List of Firebase Storage URLs for images
  final int imageCount;
  final int coin; // Price in coins (0 if free)
  final bool isFree;
  final String? authorId; // Firebase Auth UID of the creator (for author-created chapters)
  final ChapterApprovalStatus approvalStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Chapter({
    required this.id,
    required this.number,
    required this.title,
    required this.imageUrls,
    required this.imageCount,
    required this.coin,
    required this.isFree,
    this.authorId,
    this.approvalStatus = ChapterApprovalStatus.approved, // Default to approved for admin-created chapters
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create Chapter from Firestore document
  factory Chapter.fromMap(Map<String, dynamic> map, String id) {
    return Chapter(
      id: id,
      number: map['number'] as int? ?? 0,
      title: map['title'] as String? ?? '',
      imageUrls: (map['imageUrls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      imageCount: map['imageCount'] as int? ?? 0,
      coin: map['coin'] as int? ?? 0,
      isFree: map['isFree'] as bool? ?? true,
      authorId: map['authorId'] as String?,
      approvalStatus: ChapterApprovalStatus.fromString(
        map['approvalStatus'] as String? ?? 'approved',
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Create Chapter from Firestore DocumentSnapshot
  factory Chapter.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Chapter.fromMap(data, doc.id);
  }

  /// Convert Chapter to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'title': title,
      'imageUrls': imageUrls,
      'imageCount': imageCount,
      'coin': coin,
      'isFree': isFree,
      'authorId': authorId,
      'approvalStatus': approvalStatus.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Chapter copyWith({
    String? id,
    int? number,
    String? title,
    List<String>? imageUrls,
    int? imageCount,
    int? coin,
    bool? isFree,
    String? authorId,
    ChapterApprovalStatus? approvalStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Chapter(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      imageUrls: imageUrls ?? this.imageUrls,
      imageCount: imageCount ?? this.imageCount,
      coin: coin ?? this.coin,
      isFree: isFree ?? this.isFree,
      authorId: authorId ?? this.authorId,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Empty chapter for initialization
  static Chapter empty() {
    return Chapter(
      id: '',
      number: 0,
      title: '',
      imageUrls: [],
      imageCount: 0,
      coin: 0,
      isFree: true,
      approvalStatus: ChapterApprovalStatus.approved,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Get cover image URL (first image)
  String? get coverImageUrl => imageUrls.isNotEmpty ? imageUrls.first : null;
}
