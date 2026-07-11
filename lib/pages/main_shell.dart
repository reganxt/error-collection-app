import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'knowledge_page.dart';
import 'wrong_question_page.dart';
import 'practice_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    DashboardPage(),
    KnowledgePage(),
    WrongQuestionPage(),
    PracticePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: '学情'),
          NavigationDestination(icon: Icon(Icons.school), label: '知识'),
          NavigationDestination(icon: Icon(Icons.error_outline), label: '错题'),
          NavigationDestination(icon: Icon(Icons.edit_note), label: '练习'),
        ],
      ),
    );
  }
}
