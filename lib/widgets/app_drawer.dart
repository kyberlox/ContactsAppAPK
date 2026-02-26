import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  // ✅ Добавлена константа с базовым URL
  static const String baseUrl = 'https://exhibitions.emk.ru/api';

  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFFFFE65100)),
            child: Text('Меню', style: TextStyle(color: Colors.white, fontSize: 24)),
          ),
          ListTile(
            leading: const Icon(Icons.assignment),
            title: const Text('Анкета'),
            onTap: () {
              Navigator.pushReplacementNamed(context, '/home');
            },
          ),
          ListTile(
            leading: const Icon(Icons.contacts),
            title: const Text('Мои контакты'),
            onTap: () {
              Navigator.pushReplacementNamed(context, '/contacts');
            },
          ),
          ListTile(
            leading: const Icon(Icons.event),
            title: const Text('Мои выставки'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}