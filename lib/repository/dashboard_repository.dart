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
