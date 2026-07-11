import '../database/database_helper.dart';

class ReviewScheduler {
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<Map<int, int>> getTodayReviewCount(int subjectId) async {
    final db = await _db.database;
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

    final result = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM review_schedules rs
      JOIN questions q ON q.id = rs.question_id
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      WHERE rs.next_review_at <= ? AND rs.consecutive_correct < 3
        AND kn.subject_id = ?
    ''', [todayEnd, subjectId]);

    return {subjectId: result.first['cnt'] as int};
  }

  static String stageLabel(int stage) {
    return switch (stage) {
      1 => '第1轮（1天后复习）',
      2 => '第2轮（3天后复习）',
      3 => '第3轮（7天后复习）',
      -1 => '已提升',
      _ => '第${stage}轮',
    };
  }
}
