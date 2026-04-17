import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'backend_service.dart';
import 'notification_service.dart';

/// Service for handling chapter unlock/purchase operations
class UnlockService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final BackendService _backendService;

  UnlockService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    BackendService? backendService,
  })  :
        _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _backendService = backendService ?? BackendService();
  /// Get reference to unlocked_chapters collection
  CollectionReference<Map<String, dynamic>> _unlockedChapters(String userId) =>
      _firestore.collection('users').doc(userId).collection('unlocked_chapters');

  /// Check if a chapter is already unlocked for the user
  Future<bool> isChapterUnlocked(String chapterId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final doc = await _unlockedChapters(user.uid).doc(chapterId).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Unlock a chapter - deduct coins and add to unlocked list
  /// Returns true on success
//   Future<bool> unlockChapter({
//     required String chapterId,
//     required int coinCost,
//     required String comicId,
//     required String comicTitle,
//     required int chapterNumber,
//   }) async {
//     final user = _auth.currentUser;
//     if (user == null) {
//       throw Exception('Vui lòng đăng nhập');
//     }
//
//     final userId = user.uid;
//
//     try {
//       // Start a Firestore transaction for atomic operations
//       return await _firestore.runTransaction((transaction) async {
//         // 1. Check if already unlocked
//         final unlockedDoc = _unlockedChapters(userId).doc(chapterId);
//         final unlockedSnapshot = await transaction.get(unlockedDoc);
//
//         if (unlockedSnapshot.exists) {
//           // Already unlocked
//           return true;
//         }
//
//         // 2. Check user's coin balance
//         final userDoc = _firestore.collection('users').doc(userId);
//         final userSnapshot = await transaction.get(userDoc);
//
//         if (!userSnapshot.exists) {
//           throw Exception('Không tìm thấy tài khoản');
//         }
//
//         final currentCoins = userSnapshot.get('coins') as int? ?? 0;
//
//         if (currentCoins < coinCost) {
//           throw Exception('Không đủ xu');
//         }
//
//
//         // chuyển vào backend để đảm bảo tính bảo mật và tránh gian lận
//         // 3. Deduct coins from user
//         transaction.update(userDoc, {
//           'coins': FieldValue.increment(-coinCost),
//         });
//
// // 4. Record coin spending log
//         final logId = '${userId}_${chapterId}_${DateTime.now().millisecondsSinceEpoch}';
//         final logRef = _firestore.collection('coin_logs').doc(logId);
// // Get current user coins BEFORE update (optional but recommended)
//         transaction.set(logRef, {
//           'uid': userId,
//           'type': 'spend',
//           'coins': -coinCost,
//           'balanceAfter': currentCoins - coinCost,
//           'refId': chapterId,
//           'comicId': comicId,
//           'comicTitle': comicTitle,
//           'chapterNumber': chapterNumber,
//           'description': 'Mua chương $chapterNumber',
//           'createdAt': FieldValue.serverTimestamp(),
//         });
//         // 5. Add to unlocked chapters
//         transaction.set(unlockedDoc, {
//           'comicId': comicId,
//           'comicTitle': comicTitle,
//           'chapterNumber': chapterNumber,
//           'unlockedAt': FieldValue.serverTimestamp(),
//           'coinPaid': coinCost,
//         });
//
//         return true;
//       }).then((result) async {
//         // 6. Create purchase notification after successful unlock
//         if (result == true) {
//           final notificationService = NotificationService();
//           await notificationService.createPurchaseNotification(
//             userId: userId,
//             comicTitle: comicTitle,
//             chapterNumber: chapterNumber,
//             coinsSpent: coinCost,
//             comicId: comicId,
//             chapterId: chapterId,
//           );
//           // 7. Send real-time notification to user (optional)
//           await BackendService().sendPurchaseNotification(
//             userId: userId,
//             comicTitle: comicTitle,
//             chapterNumber: chapterNumber,
//             coinsSpent: coinCost,
//             comicId: comicId,
//             chapterId: chapterId,
//           );
//         }
//         return result;
//       });
//     } on FirebaseException catch (e) {
//       if (e.code == 'PERMISSION_DENIED') {
//         throw Exception('Không có quyền thực hiện');
//       }
//       rethrow;
//     } catch (e) {
//       rethrow;
//     }
//   }
//
//   chapterId: chapter.id,
//   coinCost: chapter.coin,
//   comicId: widget.comic.id,
//   comicTitle: widget.comic.title,
//   chapterNumber: chapter.number,
  /// Unlock chapter via backend API
  Future<bool> unlockChapter({

    required String chapterId,
    // required int coinCost,
    required String comicId,
    required String comicTitle,
    required int chapterNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Vui lòng đăng nhập');
    }

    final token = await user.getIdToken();

    try {
      final response = await _backendService.unlockChapter(
        body: {
          'userId': user.uid,
          'comicId': comicId,
          'chapterId': chapterId,
          'comicTitle': comicTitle,
          'chapterNumber': chapterNumber,
        },
        token: token!,
      );

      if (response['success'] == true || response['alreadyUnlocked'] == true) {
        return true;
      }

      throw Exception(response['error'] ?? 'Lỗi không xác định');
    } catch (e) {
      rethrow;
    }
  }

  /// Get all unlocked chapters for current user
  Future<List<Map<String, dynamic>>> getUnlockedChapters() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    try {
      final snapshot = await _unlockedChapters(user.uid).get();
      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get unlocked chapters for a specific comic
  Future<Set<String>> getUnlockedChapterIds(String comicId) async {
    final user = _auth.currentUser;
    if (user == null) return {};

    try {
      final snapshot = await _unlockedChapters(user.uid)
          .where('comicId', isEqualTo: comicId)
          .get();
      
      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      return {};
    }
  }

  /// Stream unlocked chapters for a specific comic (real-time updates)
  Stream<Set<String>> streamUnlockedChapterIds(String comicId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value({});

    return _unlockedChapters(user.uid)
        .where('comicId', isEqualTo: comicId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  /// Stream all unlocked chapter IDs for current user
  Stream<Set<String>> streamAllUnlockedChapterIds() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value({});

    return _unlockedChapters(user.uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }
}






