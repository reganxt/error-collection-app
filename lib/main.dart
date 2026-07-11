import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'pages/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  runApp(const JiujiuApp());
}

class JiujiuApp extends StatelessWidget {
  const JiujiuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '九九错题集',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const MainShell(),
    );
  }
}
