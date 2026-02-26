import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_data.dart';
import 'contact_detail_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_drawer.dart'; // ✅ Импортируем AppDrawer для baseUrl

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Map<String, dynamic>> localContacts = [];
  List<Map<String, dynamic>> sentContacts = [];
  Map<int, List<Map<String, dynamic>>> contactFiles = {}; // ✅ Добавлено: хранение файлов по ID контакта
  bool isLoadingLocal = true;
  bool isLoadingSent = true;

  final Color primaryColor = const Color(0xFFFFE65100);
  final Color backgroundColor = const Color(0xFFFFF3E0);

  @override
  void initState() {
    super.initState();
    _loadLocalContacts();
    _loadSentContacts();
  }

  Future<void> _loadLocalContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? saved = prefs.getStringList('pending_contacts');
    if (saved != null) {
      setState(() {
        localContacts = saved.map((json) => jsonDecode(json) as Map<String, dynamic>).toList();
      });
    }
    setState(() {
      isLoadingLocal = false;
    });
  }

  Future<void> _loadSentContacts() async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) return;

      final response = await http.get(
        Uri.parse('${AppDrawer.baseUrl}/contacts/'),
        headers: {
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data.containsKey('items')) {
          final contacts = List<Map<String, dynamic>>.from(data['items']);
          setState(() {
            sentContacts = contacts;
          });

          // Загружаем фото для каждого контакта
          for (var contact in contacts) {
            final int id = contact['id'];
            _loadFilesForContact(id);
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет подключения к серверу')),
      );
    } finally {
      setState(() {
        isLoadingSent = false;
      });
    }
  }

  Future<void> _loadFilesForContact(int contactId) async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) return;

      final response = await http.get(
        Uri.parse('${AppDrawer.baseUrl}/contacts/$contactId/files'),
        headers: {
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data.containsKey('files')) {
          setState(() {
            contactFiles[contactId] = List<Map<String, dynamic>>.from(data['files']);
          });
        }
      }
    } catch (e) {
      debugPrint('Ошибка загрузки файлов для контакта $contactId: $e');
    }
  }

  Future<void> _resendContact(Map<String, dynamic> contact) async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка авторизации')),
        );
        return;
      }

      final response = await http.post(
        Uri.parse('${AppDrawer.baseUrl}/contacts/'),
        headers: {
          'Content-Type': 'application/json',
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
        body: jsonEncode(contact),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          localContacts.remove(contact);
        });

        final responseData = jsonDecode(response.body);
        if (responseData is Map<String, dynamic>) {
          sentContacts.insert(0, responseData);
        }

        final prefs = await SharedPreferences.getInstance();
        final List<String> saved = prefs.getStringList('pending_contacts') ?? [];
        saved.remove(jsonEncode(contact));
        await prefs.setStringList('pending_contacts', saved);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Контакт успешно отправлен!')),
        );
      } else {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось отправить: $e')),
      );
    }
  }

  Widget _buildContactCard(Map<String, dynamic> contact, {bool isLocal = false}) {
    final int? id = contact['id'];
    final List<Map<String, dynamic>> files = id != null ? contactFiles[id] ?? [] : [];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          if (!isLocal && id != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ContactDetailScreen(contactId: id),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isLocal)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Локальный',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              if (isLocal) const SizedBox(height: 8),

              if (contact['title']?.isNotEmpty == true)
                Text('Компания: ${contact['title']}'),
              if (contact['full_name']?.isNotEmpty == true)
                Text('ФИО: ${contact['full_name']}'),
              if (contact['position']?.isNotEmpty == true)
                Text('Должность: ${contact['position']}'),
              if (contact['phone_number']?.isNotEmpty == true)
                Text('Телефон: ${contact['phone_number']}'),
              if (contact['email']?.isNotEmpty == true)
                Text('Email: ${contact['email']}'),

              // Показываем миниатюру фото визитки в списке
              if (files.isNotEmpty)
                Column(
                  children: [
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: files.map((file) {
                        final String url = '${AppDrawer.baseUrl}${file['url']}';
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(url, width: 60, height: 60, fit: BoxFit.cover),
                        );
                      }).toList(),
                    ),
                  ],
                ),

              if (isLocal)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                    onPressed: () => _resendContact(contact),
                    child: const Text('Отправить повторно'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Мои контакты'),
        backgroundColor: primaryColor,
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            isLoadingSent = true;
            contactFiles.clear();
          });
          await _loadSentContacts();
        },
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            if (isLoadingLocal)
              const Center(child: CircularProgressIndicator())
            else if (localContacts.isEmpty)
              const Text('Нет локальных контактов')
            else ...[
              const Text(
                'Локальные контакты',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...localContacts.map((contact) => _buildContactCard(contact, isLocal: true)),
              const SizedBox(height: 24),
            ],

            if (isLoadingSent)
              const Center(child: CircularProgressIndicator())
            else if (sentContacts.isEmpty)
              const Text('Нет отправленных контактов')
            else ...[
              const Text(
                'Отправленные',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...sentContacts.map((contact) => _buildContactCard(contact)),
            ],
          ],
        ),
      ),
    );
  }
}