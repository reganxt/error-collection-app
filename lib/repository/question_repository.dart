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
      'stage': -1,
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
