import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../utils/app_data.dart';
import '../widgets/app_drawer.dart';

class ContactDetailScreen extends StatefulWidget {
  final int contactId;

  const ContactDetailScreen({super.key, required this.contactId});

  @override
  State<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends State<ContactDetailScreen> {
  Map<String, dynamic>? contact;
  List<Map<String, dynamic>> files = [];
  bool isLoading = true;
  final String baseUrl = AppDrawer.baseUrl;

  @override
  void initState() {
    super.initState();
    _loadContact();
    _loadFiles();
  }

  Future<void> _loadContact() async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) return;

      final response = await http.get(
        Uri.parse('${AppDrawer.baseUrl}/contacts/${widget.contactId}'),
        headers: {
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          contact = jsonDecode(response.body);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет подключения к серверу')),
      );
    }
  }

  Future<void> _loadFiles() async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) return;

      final response = await http.get(
        Uri.parse('${AppDrawer.baseUrl}/contacts/${widget.contactId}/files'),
        headers: {
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data.containsKey('files')) {
          setState(() {
            files = List<Map<String, dynamic>>.from(data['files']);
          });
        }
      } else {
        debugPrint('Ошибка загрузки файлов: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Ошибка при загрузке файлов: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget _buildFileImage(Map<String, dynamic> file) {
    final String imageUrl = '$baseUrl${file['url']}';
    final String label = file['type'] == 'business_card_front'
        ? 'Фото визитки (лицевая)'
        : 'Фото визитки (обратная)';

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Theme.of(context).primaryColor,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          Image.network(
            imageUrl,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(child: CircularProgressIndicator());
            },
            errorBuilder: (context, error, stackTrace) {
              return const Center(child: Icon(Icons.broken_image, size: 64));
            },
            height: 200,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Контакт')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Контакт')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (contact != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (contact?['full_name']?.isNotEmpty == true)
                    Text('ФИО: ${contact!['full_name']}', style: Theme.of(context).textTheme.headlineSmall),
                  if (contact?['title']?.isNotEmpty == true)
                    Text('Компания: ${contact!['title']}', style: Theme.of(context).textTheme.titleMedium),
                  if (contact?['position']?.isNotEmpty == true)
                    Text('Должность: ${contact!['position']}'),
                  if (contact?['phone_number']?.isNotEmpty == true)
                    Text('Телефон: ${contact!['phone_number']}'),
                  if (contact?['email']?.isNotEmpty == true)
                    Text('Email: ${contact!['email']}'),
                  const SizedBox(height: 20),
                ],
              ),

            // Фото визитки
            if (files.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Фото визитки:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...files.map(_buildFileImage),
                  const SizedBox(height: 20),
                ],
              ),

            // Если нет данных
            if (contact == null && files.isEmpty)
              const Center(child: Text('Не удалось загрузить данные контакта')),
          ],
        ),
      ),
    );
  }
}