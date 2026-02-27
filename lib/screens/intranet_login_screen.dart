import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_data.dart';

class IntranetLoginScreen extends StatefulWidget {
  const IntranetLoginScreen({super.key});

  @override
  State<IntranetLoginScreen> createState() => _IntranetLoginScreenState();
}

class _IntranetLoginScreenState extends State<IntranetLoginScreen> {
  // ✅ Обновлённый URL авторизации — теперь используется новый домен
  static const String authUrl = 'https://intranet.emk.ru/exhibition_app';

  final Uri _authEndpoint = Uri.parse(authUrl);
  StreamSubscription<Uri>? _linkSubscription;
  final AppLinks _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    _initDeepLinkListener();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinkListener() async {
    // Начинаем слушать deep link'и
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        _handleDeepLink(uri);
      },
      onError: (Object err) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка приёма ссылки')),
        );
      },
    );
  }

  void _handleDeepLink(Uri uri) {
    // Печатаем всю полученную ссылку для отладки
    debugPrint('Получен deep link: $uri');
    debugPrint('Scheme: ${uri.scheme}');
    debugPrint('Host: ${uri.host}');
    debugPrint('Query parameters: ${uri.queryParameters}');

    // Проверяем схему и хост
    if (uri.scheme != 'contacts-app-emk' || uri.host != 'auth') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Неверная схема или хост')),
      );
      return;
    }

    final idStr = uri.queryParameters['id'];
    final sessionId = uri.queryParameters['session_id'];

    if (idStr == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Отсутствует ID пользователя')),
      );
      return;
    }

    if (sessionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Отсутствует session_id')),
      );
      return;
    }

    try {
      final id = int.parse(idStr);

      // Сохраняем в глобальный AppState
      final appData = AppData();
      appData.userId = id;
      appData.sessionId = sessionId;

      // Сохраняем в SharedPreferences
      _saveToPrefs(id, sessionId);

      // Переход на главный экран
      Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка обработки данных')),
      );
    }
  }

  Future<void> _saveToPrefs(int id, String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', id);
    await prefs.setString('session_id', sessionId);
  }

  void _launchAuth() async {
    debugPrint('Попытка открыть URL: $_authEndpoint');

    // Проверяем, можно ли вообще открыть ссылку
    final canLaunch = await canLaunchUrl(_authEndpoint);
    if (!canLaunch) {
      debugPrint('❌ Не могу открыть URL');

      // 🔁 Резервный способ: пытаемся открыть с явным указанием намерения
      try {
        await launchUrl(
          _authEndpoint,
          mode: LaunchMode.externalApplication,
          webViewConfiguration: const WebViewConfiguration(),
        );
        debugPrint('✅ Ссылка запущена через резервный метод');
        return;
      } catch (e) {
        debugPrint('❌ Резервный метод тоже не сработал: $e');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть браузер. Попробуйте вручную.')),
      );
      return;
    }

    debugPrint('✅ URL можно открыть, запускаем...');
    final launched = await launchUrl(
      _authEndpoint,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      debugPrint('❌ Не удалось запустить браузер');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Браузер не открылся')),
      );
    } else {
      debugPrint('✅ Браузер открыт');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вход через intranet'),
      ),
      body: Center(
        child: ElevatedButton(
          onPressed: _launchAuth,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
          child: const Text(
            'Войти через intranet',
            style: TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}