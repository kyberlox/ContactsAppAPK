import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/contact_form.dart';

class ContactService {
  static const String apiUrl = 'http://your-api.com/submit-contact';
  static const String pendingFormsKey = 'pending_contact_forms';

  Future<bool> hasConnection() async {
    try {
      final result = await http.get(Uri.parse('https://httpbin.org/get'));
      return result.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> submitForm(ContactForm form) async {
    if (!await hasConnection()) {
      await _savePendingForm(form);
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(form.toJson()),
      );

      return response.statusCode == 200;
    } catch (e) {
      // Сохраняем только если ошибка сети
      await _savePendingForm(form);
      return false;
    }
  }

  Future<void> _savePendingForm(ContactForm form) async {
    final prefs = await SharedPreferences.getInstance();
    final List<ContactForm> pending = await getPendingForms();

    // Проверяем, нет ли уже такой формы (по времени создания)
    final exists = pending.any((f) => f.createdAt.isAtSameMomentAs(form.createdAt));
    if (exists) return; // Не дублируем

    pending.add(form);
    final jsonList = pending.map((f) => f.toJson()).toList();
    await prefs.setString(pendingFormsKey, jsonEncode(jsonList));
  }

  Future<List<ContactForm>> getPendingForms() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(pendingFormsKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => ContactForm.fromJson(json)).toList();
    } catch (e) {
      await prefs.remove(pendingFormsKey); // Очищаем битые данные
      return [];
    }
  }

  Future<void> clearPendingForms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(pendingFormsKey);
  }
}