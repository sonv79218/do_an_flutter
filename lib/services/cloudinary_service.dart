import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = 'dtzkf4maf';
  static const String uploadPreset = 'comic_app';

  static Future<String> uploadImage(File file) async {
    debugPrint('START UPLOAD TO CLOUDINARY');

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();

    debugPrint('STATUS = ${response.statusCode}');
    debugPrint('BODY = $body');

    if (response.statusCode == 200) {
      return jsonDecode(body)['secure_url'];
    } else {
      throw Exception('Upload failed');
    }
  }

}
