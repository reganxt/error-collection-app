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
