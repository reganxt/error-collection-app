import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/ai_config.dart';

class QuestionGenerator {
  final String _apiKey;

  QuestionGenerator(this._apiKey);

  Future<String> generateVariant(String originalQuestion, String knowledgePoint) async {
    final response = await http.post(
      Uri.parse('https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'qwen-plus',
        'messages': [
          {
            'role': 'user',
            'content': '你是一位小学老师。请根据以下题目和知识点，生成一道新的同类变式题（数字不同、场景不同但考察同样的知识点）。'
                '只输出题目内容，不要答案。\n\n'
                '原题: $originalQuestion\n'
                '知识点: $knowledgePoint',
          },
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String;
    }
    throw Exception('AI 出题失败: ${response.statusCode}');
  }
}
