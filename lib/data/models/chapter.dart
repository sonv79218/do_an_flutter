import 'package:cloud_firestore/cloud_firestore.dart';

/// Chapter model - represents metadata stored in Firestore subcollection
/// ZIP files stored in Firebase Storage
class Chapter {
  final String id;
  final int number;
  final String title;
  final String zipUrl; // Firebase Storage URL
  final int imageCount;
  final double fileSizeMB;
  final bool isFree;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Chapter({
    required this.id,
    required this.number,
    required this.title,
    required this.zipUrl,
    required this.imageCount,
    required this.fileSizeMB,
    required this.isFree,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create Chapter from Firestore document
  factory Chapter.fromMap(Map<String, dynamic> map, String id) {
    return Chapter(
      id: id,
      number: map['number'] as int? ?? 0,
      title: map['title'] as String? ?? '',
      zipUrl: map['zipUrl'] as String? ?? '',
      imageCount: map['imageCount'] as int? ?? 0,
      fileSizeMB: (map['fileSizeMB'] as num?)?.toDouble() ?? 0.0,
      isFree: map['isFree'] as bool? ?? true,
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
      'zipUrl': zipUrl,
      'imageCount': imageCount,
      'fileSizeMB': fileSizeMB,
      'isFree': isFree,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Chapter copyWith({
    String? id,
    int? number,
    String? title,
    String? zipUrl,
    int? imageCount,
    double? fileSizeMB,
    bool? isFree,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Chapter(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      zipUrl: zipUrl ?? this.zipUrl,
      imageCount: imageCount ?? this.imageCount,
      fileSizeMB: fileSizeMB ?? this.fileSizeMB,
      isFree: isFree ?? this.isFree,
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
      zipUrl: '',
      imageCount: 0,
      fileSizeMB: 0.0,
      isFree: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Format file size for display
  String get formattedSize {
    if (fileSizeMB < 1) {
      return '${(fileSizeMB * 1024).toStringAsFixed(2)} KB';
    }
    return '${fileSizeMB.toStringAsFixed(2)} MB';
  }
}





