import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../widgets/app_drawer.dart'; // ✅ Импортируем AppDrawer для baseUrl

class OcrService {
  static Future<List<String>?> extractText(File imageFile) async {
    final String url = '${AppDrawer.baseUrl}/ocr'; // ✅ Используем глобальный URL

    final request = http.MultipartRequest('POST', Uri.parse(url))
      ..headers['accept'] = 'application/json'
      ..files.add(await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
        contentType: _getContentType(imageFile.path),
      ));

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final List<dynamic> result = jsonDecode(responseBody);
        return result.cast<String>();
      } else {
        throw Exception('Ошибка OCR: ${response.statusCode} — $responseBody');
      }
    } catch (e) {
      rethrow;
    }
  }

  static MediaType _getContentType(String path) {
    final String extension = path.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'gif':
        return MediaType('image', 'gif');
      default:
        return MediaType('image', 'jpeg');
    }
  }
}