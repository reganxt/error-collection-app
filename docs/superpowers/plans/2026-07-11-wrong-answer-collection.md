# 错题集 — 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 实现错题集页面，按学科汇总错题，支持标记「已提升」、筛选和搜索

**Architecture:** Flutter 列表页，数据从 SQLite 查询，筛选条件包括学科、知识点、日期范围

**Tech Stack:** Flutter 3.x, sqflite

---

### Task 1: 创建错题仓库层

**Files:**
- Create: `lib/repository/question_repository.dart`

- [ ] **Step 1: 创建 lib/repository/question_repository.dart**

```dart
import '../database/database_helper.dart';

class QuestionRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getWrongQuestions({
    required int subjectId,
    int? knowledgeNodeId,
    bool? isImproved,
    String? searchQuery,
  }) async {
    final db = await _db.database;
    final conditions = <String>['q.is_correct = 0'];
    final args = <dynamic>[];

    conditions.add('kn.subject_id = ?');
    args.add(subjectId);

    if (knowledgeNodeId != null) {
      conditions.add('q.knowledge_node_id = ?');
      args.add(knowledgeNodeId);
    }

    // 已提升：连对3次且在 review_schedules 中 consecutive_correct >= 3
    if (isImproved == true) {
      conditions.add('rs.consecutive_correct >= 3');
    } else if (isImproved == false) {
      conditions.add('(rs.consecutive_correct IS NULL OR rs.consecutive_correct < 3)');
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      conditions.add('q.content LIKE ?');
      args.add('%$searchQuery%');
    }

    return db.rawQuery('''
      SELECT q.*, kn.name AS knowledge_name, rs.consecutive_correct, rs.stage
      FROM questions q
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      LEFT JOIN review_schedules rs ON rs.question_id = q.id
      WHERE ${conditions.join(' AND ')}
      ORDER BY q.created_at DESC
    ''', args);
  }

  Future<void> markAsImproved(int questionId) async {
    final db = await _db.database;
    await db.insert('review_schedules', {
      'question_id': questionId,
      'consecutive_correct': 3,
      'stage': -1, // -1 表示已提升
      'next_review_at': DateTime.now().toIso8601String(),
      'review_count': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> getTotalWrongCount(int subjectId) async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM questions q
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      WHERE kn.subject_id = ? AND q.is_correct = 0
    ''', [subjectId]);
    return result.first['cnt'] as int;
  }

  Future<int> getImprovedCount(int subjectId) async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM questions q
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      JOIN review_schedules rs ON rs.question_id = q.id
      WHERE kn.subject_id = ? AND q.is_correct = 0 AND rs.consecutive_correct >= 3
    ''', [subjectId]);
    return result.first['cnt'] as int;
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add .
git commit -m "feat: add question repository with query and filter methods"
```

---

### Task 2: 创建错题集页面

**Files:**
- Create: `lib/pages/wrong_question_page.dart`

- [ ] **Step 1: 创建 lib/pages/wrong_question_page.dart**

```dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../repository/question_repository.dart';

class WrongQuestionPage extends StatefulWidget {
  const WrongQuestionPage({super.key});

  @override
  State<WrongQuestionPage> createState() => _WrongQuestionPageState();
}

class _WrongQuestionPageState extends State<WrongQuestionPage> {
  final QuestionRepository _repo = QuestionRepository();
  List<Map<String, dynamic>> _subjects = [];
  int _selectedSubjectIndex = 0;
  List<Map<String, dynamic>> _questions = [];
  bool _loading = true;
  bool _showImproved = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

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
      await _loadQuestions(subjects[0]['id'] as int);
    }
  }

  Future<void> _loadQuestions(int subjectId) async {
    setState(() => _loading = true);
    final questions = await _repo.getWrongQuestions(
      subjectId: subjectId,
      isImproved: _showImproved ? true : null,
      searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
    );
    setState(() {
      _questions = questions;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('错题集')),
      body: Column(
        children: [
          // 学科 Tab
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
                    _loadQuestions(s['id'] as int);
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

          // 搜索和筛选
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '搜索题目内容...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      isDense: true,
                    ),
                    onSubmitted: (v) {
                      _searchQuery = v;
                      _loadQuestions(_subjects[_selectedSubjectIndex]['id'] as int);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('已提升'),
                  selected: _showImproved,
                  onSelected: (v) {
                    setState(() => _showImproved = v);
                    _loadQuestions(_subjects[_selectedSubjectIndex]['id'] as int);
                  },
                ),
              ],
            ),
          ),

          // 统计信息
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FutureBuilder<int>(
              future: _repo.getTotalWrongCount(_subjects[_selectedSubjectIndex]['id'] as int),
              builder: (_, snapshot) => Text(
                '共 ${snapshot.data ?? 0} 道错题',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ),

          const Divider(),

          // 错题列表
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _questions.isEmpty
                    ? const Center(child: Text('暂无错题'))
                    : ListView.builder(
                        itemCount: _questions.length,
                        itemBuilder: (context, index) {
                          final q = _questions[index];
                          final improved = (q['consecutive_correct'] as int?) ?? 0;
                          final isImproved = improved >= 3;

                          return Dismissible(
                            key: Key(q['id'].toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: isImproved ? Colors.grey : Colors.green,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              child: Icon(
                                isImproved ? Icons.delete : Icons.check_circle,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) async {
                              if (isImproved) {
                                final db = await DatabaseHelper.instance.database;
                                await db.delete('questions', where: 'id = ?', whereArgs: [q['id']]);
                              } else {
                                await _repo.markAsImproved(q['id'] as int);
                              }
                              _loadQuestions(_subjects[_selectedSubjectIndex]['id'] as int);
                            },
                            child: Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            q['content'] as String,
                                            style: const TextStyle(fontSize: 15),
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isImproved)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.green[50],
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.green),
                                            ),
                                            child: const Text('已提升', style: TextStyle(color: Colors.green, fontSize: 11)),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.label, size: 14, color: Colors.grey[500]),
                                        const SizedBox(width: 4),
                                        Text(
                                          q['knowledge_name'] as String? ?? '未分类',
                                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '你的答案: ${q['user_answer'] ?? ""}',
                                          style: const TextStyle(color: Colors.red, fontSize: 12),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '正确答案: ${q['answer']}',
                                          style: const TextStyle(color: Colors.green, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      q['created_at'] as String? ?? '',
                                      style: TextStyle(color: Colors.grey[400], fontSize: 10),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: 验证编译**

Run: `flutter analyze`
Expected: No errors

- [ ] **Step 3: Commit**

```bash
git add .
git commit -m "feat: implement wrong question collection page with filtering"
```
