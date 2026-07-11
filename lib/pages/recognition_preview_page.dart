import 'package:flutter/material.dart';
import '../models/recognition_result.dart';
import '../database/database_helper.dart';

class RecognitionPreviewPage extends StatefulWidget {
  final List<RecognitionResult> results;

  const RecognitionPreviewPage({super.key, required this.results});

  @override
  State<RecognitionPreviewPage> createState() => _RecognitionPreviewPageState();
}

class _RecognitionPreviewPageState extends State<RecognitionPreviewPage> {
  final List<bool> _selected = [];

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.results.map((r) => !r.isCorrect));
  }

  Future<void> _archiveSelected() async {
    final db = await DatabaseHelper.instance.database;
    int savedCount = 0;

    for (int i = 0; i < widget.results.length; i++) {
      if (_selected[i] && !widget.results[i].isCorrect) {
        final r = widget.results[i];
        final nodes = await db.query(
          'knowledge_nodes',
          where: 'name LIKE ? AND subject_id = ?',
          whereArgs: ['%${r.knowledgePoint ?? ''}%', 2],
        );

        await db.insert('questions', {
          'type': '拍照',
          'content': r.questionText,
          'answer': r.correctAnswer,
          'user_answer': r.studentAnswer ?? '',
          'is_correct': 0,
          'knowledge_node_id': nodes.isNotEmpty ? nodes.first['id'] as int : null,
          'created_at': DateTime.now().toIso8601String(),
        });
        savedCount++;
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已归档 $savedCount 道错题')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('错题看板')),
      body: ListView.builder(
        itemCount: widget.results.length,
        itemBuilder: (context, index) {
          final r = widget.results[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              leading: Icon(
                r.isCorrect ? Icons.check_circle : Icons.cancel,
                color: r.isCorrect ? Colors.green : Colors.red,
              ),
              title: Text(r.questionText, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('正确答案: ${r.correctAnswer}'),
              trailing: Checkbox(
                value: _selected[index],
                onChanged: (v) => setState(() => _selected[index] = v ?? false),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: _archiveSelected,
          child: Text('归档选中错题 (${_selected.where((s) => s).length})'),
        ),
      ),
    );
  }
}
