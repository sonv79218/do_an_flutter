import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
class BackendService {
  Future<void> sendPurchaseNotification({
    required String userId,
    required String comicTitle,
    required int chapterNumber,
    required int coinsSpent,
    required String comicId,
    required String chapterId,
  }) async {
    Future<String?> _getToken() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return await user.getIdToken();
    }
    final token = await _getToken();
    if (token == null) {
      throw Exception('User not authenticated');
    }
    await http.post(
      Uri.parse("http://10.0.2.2:3000/api/notifications/purchase_success"),
      headers: {"Content-Type": "application/json",
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        "userId": userId,
        "comicTitle": comicTitle,
        "chapterNumber": chapterNumber,
        "coinsSpent": coinsSpent,
        "comicId": comicId,
        "chapterId": chapterId,
      }),
    );
  }

  Future<void> sendCoinSuccessNotification({
    required String userId,
    required int coinsAdded,
  }) async {
    Future<String?> _getToken() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return await user.getIdToken();
    }
    final token = await _getToken();
    if (token == null) {
      throw Exception('User not authenticated');
    }
    await http.post(
      Uri.parse("http://10.0.2.2:3000/api/notifications/topup_success"),
      headers: {"Content-Type": "application/json",
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        "userId": userId,
        "coinsAdded": coinsAdded,
      }),
    );
  }

  Future<void> sendApproveStoryNotification({
    required String authorId,
    required String comicTitle,
    required String comicId,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();

    if (token == null) {
      throw Exception('User not authenticated');
    }

    await http.post(
      Uri.parse("http://10.0.2.2:3000/api/notifications/approve_story"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "authorId": authorId,
        "comicTitle": comicTitle,
        "comicId": comicId,
      }),
    );
  }

  Future<Map<String, dynamic>> unlockChapter({
    required Map<String, dynamic> body,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('http://10.0.2.2:3000/api/unlockchapter'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['error'] ?? 'Server error');
      }
    } catch (e) {
      throw Exception('Lỗi kết nối backend: $e');
    }
  }

}