import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../widgets/knowledge_tree_widget.dart';

class KnowledgePage extends StatefulWidget {
  const KnowledgePage({super.key});

  @override
  State<KnowledgePage> createState() => _KnowledgePageState();
}

class _KnowledgePageState extends State<KnowledgePage> {
  List<Map<String, dynamic>> _subjects = [];
  int _selectedSubjectIndex = 0;
  bool _showSummary = false;

  List<Map<String, dynamic>> _nodes = [];
  List<int> _grades = [];
  int? _selectedGradeId;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    final db = await DatabaseHelper.instance.database;
    final subjects = await db.query('subjects');
    setState(() => _subjects = subjects);
    if (subjects.isNotEmpty) {
      await _loadGrades(subjects[0]['id'] as int);
      await _loadNodes(subjects[0]['id'] as int);
    }
  }

  Future<void> _loadGrades(int subjectId) async {
    final db = await DatabaseHelper.instance.database;
    final grades = await db.rawQuery('''
      SELECT DISTINCT grade_id FROM knowledge_nodes
      WHERE subject_id = ? AND grade_id IS NOT NULL
      ORDER BY grade_id
    ''', [subjectId]);
    setState(() {
      _grades = grades.map((g) => g['grade_id'] as int).toList();
      _selectedGradeId = _grades.isNotEmpty ? _grades.first : null;
    });
  }

  Future<void> _loadNodes(int subjectId) async {
    final db = await DatabaseHelper.instance.database;
    List<Map<String, dynamic>> nodes;
    if (_showSummary) {
      nodes = await db.query(
        'knowledge_nodes',
        where: 'subject_id = ? AND grade_id IS NULL',
        whereArgs: [subjectId],
      );
    } else {
      nodes = await db.query(
        'knowledge_nodes',
        where: 'subject_id = ? AND grade_id = ?',
        whereArgs: [subjectId, _selectedGradeId],
      );
    }
    setState(() => _nodes = nodes);
  }

  String _gradeLabel(int gradeId) {
    if (gradeId <= 6) return '${gradeId}年级';
    return '其他';
  }

  @override
  Widget build(BuildContext context) {
    if (_subjects.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('知识点管理')),
      body: Column(
        children: [
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _subjects.length,
              itemBuilder: (_, i) {
                final s = _subjects[i];
                final isSelected = i == _selectedSubjectIndex;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedSubjectIndex = i);
                    _loadGrades(s['id'] as int);
                    _loadNodes(s['id'] as int);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.blue : Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${s['icon']} ${s['name']}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text('显示模式:'),
                const SizedBox(width: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('按年级')),
                    ButtonSegment(value: true, label: Text('按学科汇总')),
                  ],
                  selected: {_showSummary},
                  onSelectionChanged: (v) {
                    setState(() => _showSummary = v.first);
                    _loadNodes(_subjects[_selectedSubjectIndex]['id'] as int);
                  },
                ),
              ],
            ),
          ),

          if (!_showSummary && _grades.isNotEmpty)
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _grades.length,
                itemBuilder: (_, i) {
                  final g = _grades[i];
                  final isSelected = g == _selectedGradeId;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedGradeId = g);
                      _loadNodes(_subjects[_selectedSubjectIndex]['id'] as int);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue[50] : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? Colors.blue : Colors.grey[400]!),
                      ),
                      child: Text(
                        _gradeLabel(g),
                        style: TextStyle(
                          color: isSelected ? Colors.blue : Colors.grey[600],
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          const Divider(),

          Expanded(
            child: KnowledgeTreeWidget(
              nodes: _nodes,
              subjectId: _subjects[_selectedSubjectIndex]['id'] as int,
              gradeId: _selectedGradeId,
            ),
          ),
        ],
      ),
    );
  }
}
