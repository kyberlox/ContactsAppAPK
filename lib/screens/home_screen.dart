import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart'; // ✅ Правильный способ использовать Clipboard
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import '../utils/app_data.dart';
import '../widgets/app_drawer.dart'; // ✅ Импортируем AppDrawer для baseUrl
import '../widgets/app_drawer.dart';
import 'photo_picker.dart';
import 'ocr_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}



class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyController = TextEditingController();
  final _fioController = TextEditingController();
  final _positionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _interestController = TextEditingController();

  Map<String, dynamic> answers = {};
  List<Map<String, dynamic>> questions = [];

  File? businessCardPhoto;
  List<String> ocrResults = [];
  bool isOcrLoading = false;
  bool isLoading = true;

  late http.Response response;

  final Color primaryColor = const Color(0xFFFFE65100);
  final Color backgroundColor = const Color(0xFFFFF3E0);

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final result = results.isNotEmpty ? results.first : ConnectivityResult.none;
      if (result != ConnectivityResult.none) {
        _retryPendingSubmissions();
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _companyController.dispose();
    _fioController.dispose();
    _positionController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _interestController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      final res = await http.get(
        Uri.parse('${AppDrawer.baseUrl}/contacts/questionnaire'),
      );

      if (res.statusCode == 200) {
        setState(() {
          questions = List<Map<String, dynamic>>.from(jsonDecode(res.body));
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка загрузки вопросов')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет подключения к серверу')),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _pickBusinessCardPhoto() async {
    final file = await PhotoPicker.pickAndCropImage(context);
    if (file != null) {
      setState(() {
        businessCardPhoto = file;
        ocrResults.clear();
      });

      _runOcr(file);
    }
  }

  Future<void> _runOcr(File image) async {
    setState(() {
      isOcrLoading = true;
    });

    try {
      final result = await OcrService.extractText(image);
      if (result != null && mounted) {
        setState(() {
          ocrResults = result;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка OCR: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isOcrLoading = false;
        });
      }
    }
  }

  Widget _buildQuestion(Map<String, dynamic> question) {
    final String name = question['name'];
    final String description = question['description'];
    final String type = question['question_type'];
    final List<dynamic> values = List<dynamic>.from(question['values']);

    if (type == 'get_one') {
      String? selectedValue = answers[name];
      String? otherText = answers['${name}_other'];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              description,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ...values.map((value) {
            return RadioListTile<String>(
              title: Text(value),
              value: value,
              groupValue: selectedValue,
              onChanged: (val) {
                setState(() {
                  answers[name] = val!;
                  if (val != 'ДРУГОЕ') {
                    answers.remove('${name}_other');
                  }
                });
              },
            );
          }).toList(),
          if (selectedValue == 'ДРУГОЕ')
            Padding(
              padding: const EdgeInsets.only(left: 32.0, top: 8.0),
              child: TextFormField(
                decoration: const InputDecoration(labelText: 'Уточните'),
                onChanged: (text) {
                  answers['${name}_other'] = text;
                },
              ),
            ),
        ],
      );
    } else if (type == 'get_many') {
      Set<String> selectedValues = <String>{};

      if (answers.containsKey(name)) {
        final saved = answers[name];
        if (saved is List) {
          selectedValues = saved.map((item) => item.toString()).toSet();
        } else if (saved is Set) {
          selectedValues = saved.map((item) => item.toString()).toSet();
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              description,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ...values.map((value) {
            return CheckboxListTile(
              title: Text(value),
              value: selectedValues.contains(value),
              onChanged: (bool? val) {
                setState(() {
                  if (val == true) {
                    selectedValues.add(value);
                  } else {
                    selectedValues.remove(value);
                  }
                  answers[name] = selectedValues.toList();
                  if (value == 'ДРУГОЕ' && !selectedValues.contains('ДРУГОЕ')) {
                    answers.remove('${name}_other');
                  }
                });
              },
            );
          }).toList(),
          if (selectedValues.contains('ДРУГОЕ'))
            Padding(
              padding: const EdgeInsets.only(left: 32.0, top: 8.0),
              child: TextFormField(
                decoration: const InputDecoration(labelText: 'Уточните'),
                onChanged: (text) {
                  answers['${name}_other'] = text;
                },
              ),
            ),
        ],
      );
    }

    return Container();
  }

  Map<String, dynamic> _prepareQuestionnairePayload() {
    final Map<String, dynamic> result = {};

    answers.forEach((key, value) {
      if (value is Set) {
        result[key] = value.toList();
      } else if (value is List || value is String) {
        result[key] = value;
      }
    });

    return result;
  }

  Future<bool> _sendData(Map<String, dynamic> body) async {
    try {
      final userId = AppData().userId;
      final sessionId = AppData().sessionId;

      if (userId == null || sessionId == null) {
        debugPrint("❌ Не хватает user_id или session_id");
        return false;
      }

      response = await http.post(
        Uri.parse('${AppDrawer.baseUrl}/contacts/'),
        headers: {
          'Content-Type': 'application/json',
          'user_id': userId.toString(),
          'session_id': sessionId,
        },
        body: jsonEncode(body),
      );

      debugPrint('HTTP Status: ${response.statusCode}');
      debugPrint('Ответ сервера: ${response.body}');

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e, stack) {
      debugPrint('❌ Ошибка при отправке: $e');
      debugPrint('Stack trace: $stack');
      return false;
    }
  }

  Future<void> _uploadPhoto(int contactId, File? photo) async {
    if (photo == null) return;

    final uri = Uri.parse('${AppDrawer.baseUrl}/contacts/$contactId/files');
    final request = http.MultipartRequest('POST', uri)
      ..headers['user_id'] = AppData().userId.toString()
      ..headers['session_id'] = AppData().sessionId!;

    final mimeType = photo.path.endsWith('.jpg') || photo.path.endsWith('.jpeg')
        ? MediaType('image', 'jpeg')
        : MediaType('image', 'png');

    request.files.add(await http.MultipartFile.fromPath(
      'business_card_front',
      photo.path,
      contentType: mimeType,
    ));

    try {
      final streamResponse = await request.send();
      final responseBody = await streamResponse.stream.bytesToString();
      debugPrint('Фото загружено: $responseBody');
    } catch (e) {
      debugPrint('Ошибка загрузки фото: $e');
    }
  }

  Future<void> _saveLocally(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> saved = prefs.getStringList('pending_contacts') ?? [];
      saved.add(jsonEncode(data));
      await prefs.setStringList('pending_contacts', saved);
      debugPrint("✅ Анкета сохранена локально");
    } catch (e) {
      debugPrint("❌ Не удалось сохранить локально: $e");
    }
  }

  Future<void> _retryPendingSubmissions() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> saved = prefs.getStringList('pending_contacts') ?? [];

    if (saved.isEmpty) return;

    final successful = <String>[];

    for (final item in saved) {
      try {
        final data = jsonDecode(item);
        final success = await _sendData(data);
        if (success) {
          successful.add(item);
        }
      } catch (e) {
        continue;
      }
    }

    if (successful.isNotEmpty) {
      saved.removeWhere((element) => successful.contains(element));
      await prefs.setStringList('pending_contacts', saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Сохранённые анкеты отправлены!')),
        );
      }
    }
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final body = {
      "title": _companyController.text,
      "description": _interestController.text,
      "full_name": _fioController.text,
      "position": _positionController.text,
      "email": _emailController.text,
      "phone_number": _phoneController.text,
      "city": _cityController.text,
      "questionnaire": _prepareQuestionnairePayload(),
    };

    debugPrint('Отправляем JSON: ${jsonEncode(body)}');

    final success = await _sendData(body);

    if (success) {
      final responseData = jsonDecode(response.body);
      final int contactId = responseData['id'];

      if (businessCardPhoto != null) {
        await _uploadPhoto(contactId, businessCardPhoto);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Анкета успешно отправлена!')),
        );
        _resetForm();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось отправить. Сохранено локально.'),
          ),
        );
        _saveLocally(body);
      }
    }
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _interestController.clear();
    _companyController.clear();
    _fioController.clear();
    _positionController.clear();
    _emailController.clear();
    _phoneController.clear();
    _cityController.clear();
    answers.clear();
    businessCardPhoto = null;
    ocrResults.clear();
    setState(() {});
  }

  Widget _buildOcrResult() {
    if (isOcrLoading) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (ocrResults.isEmpty) return Container();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Распознанный текст (нажмите, чтобы скопировать):',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ocrResults.map((text) {
            return GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Скопировано: "$text"')),
                );
              },
              child: Chip(
                label: Text(
                  text.trim(),
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.fade,
                ),
                backgroundColor: Colors.grey[200],
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Анкета'),
        backgroundColor: primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _pickBusinessCardPhoto,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Памятка стендиста',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Внимание! Памятка заполняется на каждого посетителя.',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Отображение фото визитки и OCR
              if (businessCardPhoto != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Фото визитки:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(businessCardPhoto!, height: 180, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 8),
                    _buildOcrResult(),
                  ],
                ),

              const Center(
                child: Text(
                  'Контактная информация:',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _companyController,
                decoration: const InputDecoration(labelText: 'Название компании'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите название компании' : null,
              ),
              TextFormField(
                controller: _fioController,
                decoration: const InputDecoration(labelText: 'ФИО'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите ФИО' : null,
              ),
              TextFormField(
                controller: _positionController,
                decoration: const InputDecoration(labelText: 'Должность'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите должность' : null,
              ),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Телефон'),
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите телефон' : null,
              ),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'E-mail'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите email' : null,
              ),
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(labelText: 'Город'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Введите город' : null,
              ),
              const SizedBox(height: 16),

              const Text(
                'В чём интерес клиента?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _interestController,
                maxLines: null,
                minLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Введите текст...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),

              if (isLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                ...questions.map(_buildQuestion),
                const SizedBox(height: 32),
              ],

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                  ),
                  onPressed: _submitForm,
                  child: const Text('Отправить'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}