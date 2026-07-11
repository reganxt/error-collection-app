import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../data/math_knowledge.dart';
import '../data/chinese_knowledge.dart';
import '../data/english_knowledge.dart';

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
    await seedData(db);
  }

  Future<void> seedData(Database db) async {
    await db.insert('subjects', {'id': 1, 'name': '语文', 'icon': '📖'});
    await db.insert('subjects', {'id': 2, 'name': '数学', 'icon': '🔢'});
    await db.insert('subjects', {'id': 3, 'name': '英语', 'icon': '🔤'});

    final allNodes = [
      ...MathKnowledge.nodes,
      ...ChineseKnowledge.nodes,
      ...EnglishKnowledge.nodes,
    ];
    for (final node in allNodes) {
      await db.insert('knowledge_nodes', node);
    }
  }
}
