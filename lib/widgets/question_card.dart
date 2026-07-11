import 'package:flutter/material.dart';

class QuestionCard extends StatelessWidget {
  final String question;
  final String? knowledgeName;
  final int? stage;
  final bool isVariant;
  final ValueChanged<String> onAnswer;
  final VoidCallback onSubmit;

  const QuestionCard({
    super.key,
    required this.question,
    this.knowledgeName,
    this.stage,
    this.isVariant = false,
    required this.onAnswer,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final answerController = TextEditingController();
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isVariant)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: const Text('变式题', style: TextStyle(color: Colors.orange, fontSize: 11)),
              ),
            if (knowledgeName != null && !isVariant)
              Text('知识点: $knowledgeName', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            if (stage != null && !isVariant)
              Text('复习: ${_stageLabel(stage!)}', style: TextStyle(color: Colors.blue[600], fontSize: 12)),
            const SizedBox(height: 12),
            Text(question, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            TextField(
              controller: answerController,
              decoration: InputDecoration(
                hintText: '请输入答案...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onChanged: onAnswer,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  onAnswer(answerController.text);
                  onSubmit();
                },
                child: const Text('提交答案'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _stageLabel(int stage) {
    return switch (stage) {
      1 => '第1轮复习',
      2 => '第2轮复习',
      3 => '第3轮复习',
      _ => '第${stage}轮复习',
    };
  }
}
