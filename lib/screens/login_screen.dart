import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../utils/app_data.dart';
import 'home_screen.dart';
import '../widgets/app_drawer.dart'; // ✅ Импортируем AppDrawer для baseUrl


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();
  final _sessionIdController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _departmentController = TextEditingController();
  final _positionController = TextEditingController();

  String _response = '';

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final int id;
      try {
        id = int.parse(_idController.text);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ID должен быть числом')),
        );
        return;
      }

      final body = {
        "id": id,
        "session_id": _sessionIdController.text,
        "fio": {
          "last_name": _lastNameController.text,
          "first_name": _firstNameController.text,
          "middle_name": _middleNameController.text,
        },
        "department": _departmentController.text,
        "position": _positionController.text
      };

      try {
        final response = await http.post(
          Uri.parse('${AppDrawer.baseUrl}/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );

        if (response.statusCode == 200) {
          // Сохраняем данные пользователя
          final appData = AppData();
          appData.userId = id;
          appData.sessionId = _sessionIdController.text;

          // Переходим на главный экран
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        } else {
          setState(() {
            _response = '''Ошибка авторизации
Статус: ${response.statusCode}
${response.body}''';
          });
        }
      } catch (e) {
        setState(() {
          _response = 'Ошибка сети: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _sessionIdController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Авторизация'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _idController,
                decoration: const InputDecoration(labelText: 'ID'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите ID';
                  if (int.tryParse(value) == null) return 'Должно быть числом';
                  return null;
                },
                keyboardType: TextInputType.number,
              ),
              TextFormField(
                controller: _sessionIdController,
                decoration: const InputDecoration(labelText: 'ID сессии'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите ID сессии';
                  return null;
                },
              ),
              TextFormField(
                controller: _lastNameController,
                decoration: const InputDecoration(labelText: 'Фамилия'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите фамилию';
                  return null;
                },
              ),
              TextFormField(
                controller: _firstNameController,
                decoration: const InputDecoration(labelText: 'Имя'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите имя';
                  return null;
                },
              ),
              TextFormField(
                controller: _middleNameController,
                decoration: const InputDecoration(labelText: 'Отчество'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите отчество';
                  return null;
                },
              ),
              TextFormField(
                controller: _departmentController,
                decoration: const InputDecoration(labelText: 'Подразделение'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите подразделение';
                  return null;
                },
              ),
              TextFormField(
                controller: _positionController,
                decoration: const InputDecoration(labelText: 'Должность'),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите должность';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
                child: const Text('Войти', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(height: 20),
              if (_response.isNotEmpty)
                Expanded(
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: SelectableText(_response),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}