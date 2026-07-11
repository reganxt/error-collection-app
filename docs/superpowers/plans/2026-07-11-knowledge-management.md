# 知识点管理 — 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 实现知识点管理页面，支持按学科+年级切换、知识树展示、节点详情查看和自定义编辑

**Architecture:** Flutter 页面，使用 TreeView 展示知识树结构，数据从 SQLite 读取预置数据

**Tech Stack:** Flutter 3.x, sqflite

---

### Task 1: 预置知识树种子数据

**Files:**
- Modify: `lib/database/database_helper.dart`
- Create: `lib/data/math_knowledge.dart`
- Create: `lib/data/chinese_knowledge.dart`
- Create: `lib/data/english_knowledge.dart`

- [ ] **Step 1: 创建 lib/data/math_knowledge.dart（数学知识点，示例部分）**

```dart
class MathKnowledge {
  static final List<Map<String, dynamic>> nodes = [
    // 一年级上
    {'id': 101, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '准备课', 'path': '/101'},
    {'id': 102, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '位置', 'path': '/102'},
    {'id': 103, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '1~5的认识和加减法', 'path': '/103'},
    {'id': 104, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '认识图形(一)', 'path': '/104'},
    {'id': 105, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '6~10的认识和加减法', 'path': '/105'},
    {'id': 106, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '11~20各数的认识', 'path': '/106'},
    {'id': 107, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '认识钟表', 'path': '/107'},
    {'id': 108, 'parent_id': null, 'subject_id': 2, 'grade_id': 1, 'name': '20以内的进位加法', 'path': '/108'},

    // 一年级下
    {'id': 111, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '认识图形(二)', 'path': '/111'},
    {'id': 112, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '20以内的退位减法', 'path': '/112'},
    {'id': 113, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '分类与整理', 'path': '/113'},
    {'id': 114, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '100以内数的认识', 'path': '/114'},
    {'id': 115, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '认识人民币', 'path': '/115'},
    {'id': 116, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '100以内的加法和减法(一)', 'path': '/116'},
    {'id': 117, 'parent_id': null, 'subject_id': 2, 'grade_id': 2, 'name': '找规律', 'path': '/117'},

    // 学科汇总用的顶级分类（无 grade_id）
    {'id': 191, 'parent_id': null, 'subject_id': 2, 'grade_id': null, 'name': '数与运算', 'path': '/191'},
    {'id': 192, 'parent_id': null, 'subject_id': 2, 'grade_id': null, 'name': '图形与几何', 'path': '/192'},
    {'id': 193, 'parent_id': null, 'subject_id': 2, 'grade_id': null, 'name': '统计与概率', 'path': '/193'},
  ];
}
```

- [ ] **Step 2: 创建 lib/data/chinese_knowledge.dart（语文知识点概要）**

```dart
class ChineseKnowledge {
  static final List<Map<String, dynamic>> nodes = [
    // 一年级上
    {'id': 201, 'parent_id': null, 'subject_id': 1, 'grade_id': 1, 'name': '识字', 'path': '/201'},
    {'id': 202, 'parent_id': null, 'subject_id': 1, 'grade_id': 1, 'name': '汉语拼音', 'path': '/202'},
    {'id': 203, 'parent_id': null, 'subject_id': 1, 'grade_id': 1, 'name': '课文', 'path': '/203'},

    // 学科汇总
    {'id': 291, 'parent_id': null, 'subject_id': 1, 'grade_id': null, 'name': '拼音与识字', 'path': '/291'},
    {'id': 292, 'parent_id': null, 'subject_id': 1, 'grade_id': null, 'name': '词语与句子', 'path': '/292'},
    {'id': 293, 'parent_id': null, 'subject_id': 1, 'grade_id': null, 'name': '阅读与理解', 'path': '/293'},
    {'id': 294, 'parent_id': null, 'subject_id': 1, 'grade_id': null, 'name': '写作与表达', 'path': '/294'},
    {'id': 295, 'parent_id': null, 'subject_id': 1, 'grade_id': null, 'name': '古诗文与文学常识', 'path': '/295'},
  ];
}
```

- [ ] **Step 3: 创建 lib/data/english_knowledge.dart（英语知识点概要）**

```dart
class EnglishKnowledge {
  static final List<Map<String, dynamic>> nodes = [
    // 三年级上（英语从三年级起点）
    {'id': 301, 'parent_id': null, 'subject_id': 3, 'grade_id': 5, 'name': 'Making friends', 'path': '/301'},
    {'id': 302, 'parent_id': null, 'subject_id': 3, 'grade_id': 5, 'name': 'Different families', 'path': '/302'},
    {'id': 303, 'parent_id': null, 'subject_id': 3, 'grade_id': 5, 'name': 'Amazing animals', 'path': '/303'},

    // 学科汇总
    {'id': 391, 'parent_id': null, 'subject_id': 3, 'grade_id': null, 'name': '词汇', 'path': '/391'},
    {'id': 392, 'parent_id': null, 'subject_id': 3, 'grade_id': null, 'name': '句型', 'path': '/392'},
    {'id': 393, 'parent_id': null, 'subject_id': 3, 'grade_id': null, 'name': '语法', 'path': '/393'},
    {'id': 394, 'parent_id': null, 'subject_id': 3, 'grade_id': null, 'name': '话题与情景对话', 'path': '/394'},
  ];
}
```

- [ ] **Step 4: 修改 lib/database/database_helper.dart，添加种子数据方法**

```dart
// 在 _onCreate 末尾调用
await _seedData(db);

Future<void> _seedData(Database db) async {
  // 插入学科
  await db.insert('subjects', {'id': 1, 'name': '语文', 'icon': '📖'});
  await db.insert('subjects', {'id': 2, 'name': '数学', 'icon': '🔢'});
  await db.insert('subjects', {'id': 3, 'name': '英语', 'icon': '🔤'});

  // 批量插入知识点
  final allNodes = [
    ...MathKnowledge.nodes,
    ...ChineseKnowledge.nodes,
    ...EnglishKnowledge.nodes,
  ];
  for (final node in allNodes) {
    await db.insert('knowledge_nodes', node);
  }
}
```

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: seed knowledge tree data for all subjects"
```

---

### Task 2: 创建知识点管理页面

**Files:**
- Create: `lib/pages/knowledge_page.dart`
- Create: `lib/widgets/knowledge_tree_widget.dart`

- [ ] **Step 1: 创建 lib/widgets/knowledge_tree_widget.dart**

```dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class KnowledgeTreeWidget extends StatelessWidget {
  final List<Map<String, dynamic>> nodes;
  final int subjectId;
  final int? gradeId;

  const KnowledgeTreeWidget({
    super.key,
    required this.nodes,
    required this.subjectId,
    this.gradeId,
  });

  @override
  Widget build(BuildContext context) {
    if (nodes.isEmpty) {
      return const Center(child: Text('暂无知识点数据'));
    }

    return ListView.builder(
      itemCount: nodes.length,
      itemBuilder: (context, index) {
        final node = nodes[index];
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _getNodeStats(node['id'] as int),
          builder: (context, snapshot) {
            final stats = snapshot.data;
            final totalCount = stats?.isNotEmpty == true ? stats!.first['total_count'] as int : 0;
            final accuracy = stats?.isNotEmpty == true ? (stats!.first['accuracy'] as num?)?.toDouble() ?? 0 : 0;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: ListTile(
                title: Text(node['name'] as String),
                subtitle: totalCount > 0
                    ? Text('$totalCount 题 · 答准率 ${accuracy.toStringAsFixed(1)}%')
                    : const Text('暂无练习记录'),
                trailing: totalCount > 0
                    ? SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          value: accuracy / 100,
                          color: accuracy < 50 ? Colors.red : Colors.green,
                          strokeWidth: 4,
                        ),
                      )
                    : null,
                onLongPress: () {
                  _showEditDialog(context, node);
                },
              ),
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _getNodeStats(int nodeId) async {
    final db = await DatabaseHelper.instance.database;
    return db.rawQuery('''
      SELECT COUNT(pr.id) AS total_count,
        CAST(SUM(CASE WHEN pr.is_correct = 1 THEN 1 ELSE 0 END) AS REAL)
        / CAST(COUNT(pr.id) AS REAL) * 100 AS accuracy
      FROM practice_records pr
      JOIN questions q ON q.id = pr.question_id
      WHERE q.knowledge_node_id = ?
    ''', [nodeId]);
  }

  void _showEditDialog(BuildContext context, Map<String, dynamic> node) {
    final controller = TextEditingController(text: node['name'] as String);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑知识点'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: '名称', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              final db = await DatabaseHelper.instance.database;
              await db.update(
                'knowledge_nodes',
                {'name': controller.text},
                where: 'id = ?',
                whereArgs: [node['id']],
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
          TextButton(
            onPressed: () async {
              final db = await DatabaseHelper.instance.database;
              await db.delete('knowledge_nodes', where: 'id = ?', whereArgs: [node['id']]);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: 创建 lib/pages/knowledge_page.dart**

```dart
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
  bool _showSummary = false; // false = 按年级, true = 按学科汇总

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

          // 切换开关：按年级 / 按汇总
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

          // 年级选择（仅按年级模式）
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

          // 知识树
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
```

- [ ] **Step 3: 验证编译**

Run: `flutter analyze`
Expected: No errors

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: implement knowledge management page with tree view"
```
