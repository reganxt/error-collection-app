import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/recognition_result.dart';

class AIService {
  static const String _baseUrl = 'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions';
  final String _apiKey;

  AIService(this._apiKey);

  Future<RecognitionResult> recognizeImage(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'qwen-vl-plus',
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
              },
              {
                'type': 'text',
                'text': '请识别这张图片中的题目。'
                    '1. 提取题目文字内容\n'
                    '2. 提取学生的作答答案\n'
                    '3. 给出这道题的正确答案\n'
                    '4. 判断学生答案是否正确\n'
                    '5. 判断这道题属于哪个知识点\n'
                    '请以JSON格式返回：{"question_text":"题目文字","student_answer":"学生答案","correct_answer":"正确答案","is_correct":true/false,"knowledge_point":"知识点名称"}',
              },
            ],
          },
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'] as String;
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}') + 1;
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        final jsonStr = content.substring(jsonStart, jsonEnd);
        return RecognitionResult.fromJson(jsonDecode(jsonStr));
      }
      throw FormatException('AI 返回格式异常: $content');
    } else {
      throw HttpException('AI API 错误: ${response.statusCode} ${response.body}');
    }
  }

  Future<List<RecognitionResult>> recognizeBatch(List<String> imagePaths) async {
    final results = <RecognitionResult>[];
    for (final path in imagePaths) {
      final result = await recognizeImage(path);
      results.add(result);
      await File(path).delete();
    }
    return results;
  }
}
