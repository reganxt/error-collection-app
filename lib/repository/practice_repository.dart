import '../database/database_helper.dart';

class PracticeRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getDueReviews(int subjectId) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    return db.rawQuery('''
      SELECT q.*, rs.stage, rs.consecutive_correct, kn.name AS knowledge_name
      FROM review_schedules rs
      JOIN questions q ON q.id = rs.question_id
      JOIN knowledge_nodes kn ON kn.id = q.knowledge_node_id
      WHERE rs.next_review_at <= ? AND rs.consecutive_correct < 3
        AND kn.subject_id = ?
      ORDER BY rs.next_review_at ASC
    ''', [now, subjectId]);
  }

  Future<void> recordPractice(int questionId, String userAnswer, bool isCorrect) async {
    final db = await _db.database;
    final now = DateTime.now();

    await db.insert('practice_records', {
      'question_id': questionId,
      'user_answer': userAnswer,
      'is_correct': isCorrect ? 1 : 0,
      'practiced_at': now.toIso8601String(),
    });

    final existing = await db.query(
      'review_schedules',
      where: 'question_id = ?',
      whereArgs: [questionId],
    );

    if (existing.isNotEmpty) {
      final schedule = existing.first;
      int consecutive = (schedule['consecutive_correct'] as int?) ?? 0;
      int stage = (schedule['stage'] as int?) ?? 1;

      if (isCorrect) {
        consecutive++;
        stage++;
      } else {
        consecutive = 0;
        stage = 1;
      }

      final nextReview = _calcNextReview(now, stage);
      await db.update(
        'review_schedules',
        {
          'consecutive_correct': consecutive,
          'stage': stage,
          'next_review_at': nextReview.toIso8601String(),
          'review_count': (schedule['review_count'] as int) + 1,
        },
        where: 'question_id = ?',
        whereArgs: [questionId],
      );
    } else {
      final nextReview = _calcNextReview(now, 1);
      await db.insert('review_schedules', {
        'question_id': questionId,
        'stage': 1,
        'consecutive_correct': isCorrect ? 1 : 0,
        'next_review_at': nextReview.toIso8601String(),
        'review_count': 1,
      });
    }
  }

  DateTime _calcNextReview(DateTime from, int stage) {
    return switch (stage) {
      1 => from.add(const Duration(days: 1)),
      2 => from.add(const Duration(days: 3)),
      3 => from.add(const Duration(days: 7)),
      _ => from.add(const Duration(days: 30)),
    };
  }
}
