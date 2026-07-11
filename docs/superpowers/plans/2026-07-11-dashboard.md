# 学情看板 — 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 实现首页学情看板，包含学科切换、雷达图、趋势图、排行榜和拍照入口

**Architecture:** Flutter 页面，使用 fl_chart 绘制雷达图和趋势图，数据从本地 SQLite 查询聚合

**Tech Stack:** Flutter 3.x, fl_chart, sqflite

---

### Task 1: 创建项目和数据模型层

**Files:**
- Create: `lib/main.dart`
- Create: `lib/models/subject.dart`
- Create: `lib/models/knowledge_node.dart`
- Create: `lib/models/question.dart`
- Create: `lib/database/database_helper.dart`

- [ ] **Step 1: 创建 Flutter 项目**

Run: `flutter create --org com.jiujiu --project-name jiujiu .` (in project root)
Expected: Flutter project created

- [ ] **Step 2: 添加依赖到 pubspec.yaml**

```yaml
dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0
  path: ^1.8.0
  fl_chart: ^0.68.0
```

Run: `flutter pub get`
Expected: Dependencies installed

- [ ] **Step 3: 创建数据模型文件 lib/models/subject.dart**

```dart
class Subject {
  final int id;
  final String name;
  final String icon;

  Subject({required this.id, required this.name, required this.icon});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'icon': icon};

  factory Subject.fromMap(Map<String, dynamic> map) => Subject(
        id: map['id'] as int,
        name: map['name'] as String,
        icon: map['icon'] as String,
      );
}
```

- [ ] **Step 4: 创建 lib/models/knowledge_node.dart**

```dart
class KnowledgeNode {
  final int id;
  final int? parentId;
  final int subjectId;
  final int? gradeId;
  final String name;
  final String path;

  KnowledgeNode({
    required this.id,
    this.parentId,
    required this.subjectId,
    this.gradeId,
    required this.name,
    required this.path,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'parent_id': parentId,
        'subject_id': subjectId,
        'grade_id': gradeId,
        'name': name,
        'path': path,
      };

  factory KnowledgeNode.fromMap(Map<String, dynamic> map) => KnowledgeNode(
        id: map['id'] as int,
        parentId: map['parent_id'] as int?,
        subjectId: map['subject_id'] as int,
        gradeId: map['grade_id'] as int?,
        name: map['name'] as String,
        path: map['path'] as String,
      );
}
```

- [ ] **Step 5: 创建 lib/database/database_helper.dart（基础数据库帮助类）**

```dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  DatabaseHelper._();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'jiujiu.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE knowledge_nodes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER,
        subject_id INTEGER NOT NULL,
        grade_id INTEGER,
        name TEXT NOT NULL,
        path TEXT NOT NULL,
        FOREIGN KEY (subject_id) REFERENCES subjects(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        content TEXT NOT NULL,
        answer TEXT NOT NULL,
        user_answer TEXT,
        is_correct INTEGER NOT NULL DEFAULT 0,
        knowledge_node_id INTEGER,
        source_question_id INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY (knowledge_node_id) REFERENCES knowledge_nodes(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE practice_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id INTEGER NOT NULL,
        user_answer TEXT,
        is_correct INTEGER NOT NULL,
        practiced_at TEXT NOT NULL,
        FOREIGN KEY (question_id) REFERENCES questions(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE review_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id INTEGER NOT NULL UNIQUE,
        stage INTEGER NOT NULL DEFAULT 1,
        next_review_at TEXT NOT NULL,
        review_count INTEGER NOT NULL DEFAULT 0,
        consecutive_correct INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (question_id) REFERENCES questions(id)
      )
    ''');
  }
}
```

- [ ] **Step 6: 插入初始学科数据**

Run: `flutter pub add sqflite path fl_chart`

- [ ] **Step 7: 写入种子数据方法**

在 `DatabaseHelper` 中添加种子数据方法：

```dart
Future<void> seedSubjects(Database db) async {
  await db.insert('subjects', {'id': 1, 'name': '语文', 'icon': '📖'});
  await db.insert('subjects', {'id': 2, 'name': '数学', 'icon': '🔢'});
  await db.insert('subjects', {'id': 3, 'name': '英语', 'icon': '🔤'});
}
```

- [ ] **Step 8: Commit**

```bash
git add .
git commit -m "feat: init project with data models and database schema"
```

---

### Task 2: 创建学情看板数据聚合层

**Files:**
- Create: `lib/repository/dashboard_repository.dart`

- [ ] **Step 1: 创建 lib/repository/dashboard_repository.dart**

```dart
import '../database/database_helper.dart';

class DashboardRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getSubjectAccuracy(int subjectId) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT kn.id, kn.name,
        CAST(SUM(CASE WHEN pr.is_correct = 1 THEN 1 ELSE 0 END) AS REAL) 
        / CAST(COUNT(pr.id) AS REAL) * 100 AS accuracy,
        COUNT(pr.id) AS total_count
      FROM knowledge_nodes kn
      LEFT JOIN questions q ON q.knowledge_node_id = kn.id
      LEFT JOIN practice_records pr ON pr.question_id = q.id
      WHERE kn.subject_id = ?
      GROUP BY kn.id
      HAVING total_count > 0
      ORDER BY accuracy ASC
    ''', [subjectId]);
  }

  Future<List<Map<String, dynamic>>> getAccuracyTrend(int subjectId) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT DATE(pr.practiced_at) AS date,
        CAST(SUM(CASE WHEN pr.is_correct = 1 THEN 1 ELSE 0 END) AS REAL) 
        / CAST(COUNT(pr.id) AS REAL) * 100 AS daily_accuracy
      FROM practice_records pr
      JOIN questions q ON q.id = pr.question_id
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      WHERE kn.subject_id = ?
      GROUP BY DATE(pr.practiced_at)
      ORDER BY date ASC
      LIMIT 30
    ''', [subjectId]);
  }

  Future<List<Map<String, dynamic>>> getWeaknessRanking(int subjectId) async {
    final db = await _db.database;
    return await db.rawQuery('''
      SELECT kn.id, kn.name,
        CAST(SUM(CASE WHEN pr.is_correct = 1 THEN 1 ELSE 0 END) AS REAL) 
        / CAST(COUNT(pr.id) AS REAL) * 100 AS accuracy,
        COUNT(pr.id) AS total_count
      FROM knowledge_nodes kn
      JOIN questions q ON q.knowledge_node_id = kn.id
      JOIN practice_records pr ON pr.question_id = q.id
      WHERE kn.subject_id = ?
      GROUP BY kn.id
      HAVING total_count > 0
      ORDER BY accuracy ASC
      LIMIT 10
    ''', [subjectId]);
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add .
git commit -m "feat: add dashboard repository with data aggregation queries"
```

---

### Task 3: 创建学情看板页面

**Files:**
- Create: `lib/pages/dashboard_page.dart`
- Create: `lib/widgets/subject_tab_bar.dart`
- Create: `lib/widgets/radar_chart_widget.dart`
- Create: `lib/widgets/trend_chart_widget.dart`
- Create: `lib/widgets/weakness_ranking_widget.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: 创建 lib/widgets/subject_tab_bar.dart**

```dart
import 'package:flutter/material.dart';

class SubjectTabBar extends StatelessWidget {
  final List<Map<String, dynamic>> subjects;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const SubjectTabBar({
    super.key,
    required this.subjects,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];
          final isSelected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onChanged(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${subject['icon']} ${subject['name']}',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
```

- [ ] **Step 2: 创建 lib/widgets/radar_chart_widget.dart**

```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class RadarChartWidget extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const RadarChartWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('暂无数据，去拍照记录错题吧'));
    }
    return SizedBox(
      height: 260,
      child: RadarChart(
        RadarChartData(
          radarTouchData: RadarTouchData(enabled: false),
          dataSets: [
            RadarDataSet(
              dataEntries: data.map((d) =>
                RadarEntry(value: (d['accuracy'] as num).toDouble())
              ).toList(),
              fillColor: Colors.blue.withAlpha(40),
              borderColor: Colors.blue,
              borderWidth: 2,
            ),
          ],
          getTitle: (index, _) => RadarChartTitle(
            text: data[index]['name'] as String,
            textStyle: const TextStyle(fontSize: 10),
          ),
          tickCount: 5,
          ticksTextStyle: const TextStyle(fontSize: 8, color: Colors.transparent),
          tickBorderData: BorderSide(color: Colors.grey[300]!),
          gridBorderData: BorderSide(color: Colors.grey[300]!),
          titlePositionPercentageOffset: 0.15,
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 创建 lib/widgets/trend_chart_widget.dart**

```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class TrendChartWidget extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const TrendChartWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('暂无趋势数据')),
      );
    }
    final spots = data.asMap().entries.map((entry) {
      return FlSpot(
        entry.key.toDouble(),
        (entry.value['daily_accuracy'] as num).toDouble(),
      );
    }).toList();

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Colors.green,
              barWidth: 3,
              belowBarData: BarAreaData(
                show: true,
                color: Colors.green.withAlpha(30),
              ),
            ),
          ],
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              axisNameWidget: const Text('正确率 %', style: TextStyle(fontSize: 10)),
              sideTitles: SideTitles(showTitles: true, reservedSize: 32),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: data.length > 7 ? (data.length / 7).ceilToDouble() : 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  return Text(
                    data[idx]['date'].toString().substring(5),
                    style: const TextStyle(fontSize: 9),
                  );
                },
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: true),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 创建 lib/widgets/weakness_ranking_widget.dart**

```dart
import 'package:flutter/material.dart';

class WeaknessRankingWidget extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const WeaknessRankingWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('暂无薄弱知识点'));
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: data.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = data[index];
        final accuracy = (item['accuracy'] as num).toDouble();
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: accuracy < 50 ? Colors.red[100] : Colors.orange[100],
            child: Text('${index + 1}', style: TextStyle(
              fontWeight: FontWeight.bold,
              color: accuracy < 50 ? Colors.red : Colors.orange,
            )),
          ),
          title: Text(item['name'] as String),
          trailing: Text(
            '${accuracy.toStringAsFixed(1)}%',
            style: TextStyle(
              color: accuracy < 50 ? Colors.red : Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 5: 创建 lib/pages/dashboard_page.dart**

```dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../repository/dashboard_repository.dart';
import '../widgets/subject_tab_bar.dart';
import '../widgets/radar_chart_widget.dart';
import '../widgets/trend_chart_widget.dart';
import '../widgets/weakness_ranking_widget.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardRepository _repo = DashboardRepository();
  List<Map<String, dynamic>> _subjects = [];
  int _selectedSubjectIndex = 0;

  List<Map<String, dynamic>> _radarData = [];
  List<Map<String, dynamic>> _trendData = [];
  List<Map<String, dynamic>> _rankingData = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    final db = await DatabaseHelper.instance.database;
    final subjects = await db.query('subjects');
    setState(() {
      _subjects = subjects;
      _loading = false;
    });
    if (subjects.isNotEmpty) {
      _loadDashboardData(subjects[0]['id'] as int);
    }
  }

  Future<void> _loadDashboardData(int subjectId) async {
    setState(() => _loading = true);
    final radar = await _repo.getSubjectAccuracy(subjectId);
    final trend = await _repo.getAccuracyTrend(subjectId);
    final ranking = await _repo.getWeaknessRanking(subjectId);
    setState(() {
      _radarData = radar;
      _trendData = trend;
      _rankingData = ranking;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('九九错题集')),
      body: Column(
        children: [
          SubjectTabBar(
            subjects: _subjects,
            selectedIndex: _selectedSubjectIndex,
            onChanged: (index) {
              setState(() => _selectedSubjectIndex = index);
              _loadDashboardData(_subjects[index]['id'] as int);
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('知识点掌握度', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  RadarChartWidget(data: _radarData),
                  const SizedBox(height: 24),
                  const Text('正确率趋势', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TrendChartWidget(data: _trendData),
                  const SizedBox(height: 24),
                  const Text('薄弱知识点排行', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  WeaknessRankingWidget(data: _rankingData),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: navigate to camera
        },
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}
```

- [ ] **Step 6: 修改 lib/main.dart**

```dart
import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'pages/dashboard_page.dart';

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
      home: const DashboardPage(),
    );
  }
}
```

- [ ] **Step 7: 验证编译**

Run: `flutter analyze`
Expected: No errors

Run: `flutter build apk --debug`
Expected: Build succeeds

- [ ] **Step 8: Commit**

```bash
git add .
git commit -m "feat: implement dashboard page with charts and ranking"
```
