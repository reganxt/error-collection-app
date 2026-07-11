# 拍照识别 — 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 实现拍照识别功能，支持拍照/选图、AI 识别题目文本和手写答案、比对判断对错、错题看板预览

**Architecture:** Flutter camera/image_picker 获取图片，HTTP 调用阿里云百炼 Qwen-VL API 识别，结果展示在错题看板临时页

**Tech Stack:** Flutter 3.x, camera, image_picker, http, sqflite

---

### Task 1: 创建 API 服务层

**Files:**
- Create: `lib/services/ai_service.dart`
- Create: `lib/models/recognition_result.dart`

- [ ] **Step 1: 添加依赖到 pubspec.yaml**

```yaml
dependencies:
  http: ^1.2.0
  image_picker: ^1.0.0
```

Run: `flutter pub get`

- [ ] **Step 2: 创建 lib/models/recognition_result.dart**

```dart
class RecognitionResult {
  final String questionText;
  final String correctAnswer;
  final String? studentAnswer;
  final bool isCorrect;
  final String? knowledgePoint;

  RecognitionResult({
    required this.questionText,
    required this.correctAnswer,
    this.studentAnswer,
    required this.isCorrect,
    this.knowledgePoint,
  });

  factory RecognitionResult.fromJson(Map<String, dynamic> json) {
    return RecognitionResult(
      questionText: json['question_text'] as String,
      correctAnswer: json['correct_answer'] as String,
      studentAnswer: json['student_answer'] as String?,
      isCorrect: json['is_correct'] as bool,
      knowledgePoint: json['knowledge_point'] as String?,
    );
  }
}
```

- [ ] **Step 3: 创建 lib/services/ai_service.dart**

```dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/recognition_result.dart';

class AIService {
  // 阿里云百炼 API 配置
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
      // 提取 JSON 部分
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
      // 删除图片文件
      await File(path).delete();
    }
    return results;
  }
}
```

- [ ] **Step 4: 创建 lib/services/ai_config.dart**

```dart
class AIConfig {
  // 阿里云百炼 API Key，用户自行填写
  static String apiKey = '';

  static bool get isConfigured => apiKey.isNotEmpty;
}
```

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: add AI service layer for Qwen-VL API integration"
```

---

### Task 2: 创建拍照识别页面

**Files:**
- Create: `lib/pages/camera_page.dart`
- Create: `lib/widgets/recognition_preview.dart`

- [ ] **Step 1: 创建 lib/pages/camera_page.dart（支持单拍和批量）**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ai_service.dart';
import '../services/ai_config.dart';
import '../models/recognition_result.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final ImagePicker _picker = ImagePicker();
  List<File> _selectedImages = [];
  bool _processing = false;
  double _progress = 0;
  List<RecognitionResult> _results = [];

  Future<void> _pickImages() async {
    final images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() => _selectedImages = images.map((e) => File(e.path)).toList());
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() => _selectedImages = [File(photo.path)]);
    }
  }

  Future<void> _processImages() async {
    if (!AIConfig.isConfigured) {
      if (!mounted) return;
      _showApiKeyDialog();
      return;
    }

    setState(() {
      _processing = true;
      _progress = 0;
      _results = [];
    });

    final service = AIService(AIConfig.apiKey);
    final results = <RecognitionResult>[];

    for (int i = 0; i < _selectedImages.length; i++) {
      try {
        final result = await service.recognizeImage(_selectedImages[i].path);
        results.add(result);
        // 处理完后删除图片
        await _selectedImages[i].delete();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('第${i + 1}张识别失败: $e')),
          );
        }
      }
      setState(() => _progress = (i + 1) / _selectedImages.length);
    }

    setState(() {
      _results = results;
      _processing = false;
      _selectedImages = [];
    });

    if (results.isNotEmpty && mounted) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => RecognitionPreviewPage(results: results),
      ));
    }
  }

  void _showApiKeyDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('配置 API Key'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '请输入阿里云百炼 API Key',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () {
              AIConfig.apiKey = controller.text;
              Navigator.pop(ctx);
            },
            child: const Text('确认'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('拍照识别')),
      body: _processing ? _buildProcessing() : _buildImagePicker(),
    );
  }

  Widget _buildProcessing() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(value: _progress > 0 ? _progress : null),
          const SizedBox(height: 16),
          Text('正在识别... ${(_progress * 100).toStringAsFixed(0)}%'),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text('拍照'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.photo_library),
                label: const Text('相册选择'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _selectedImages.isEmpty
                ? const Center(child: Text('请选择或拍摄图片'))
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                    ),
                    itemCount: _selectedImages.length,
                    itemBuilder: (_, i) => Image.file(_selectedImages[i], fit: BoxFit.cover),
                  ),
          ),
          if (_selectedImages.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _processImages,
                  child: Text('识别 ${_selectedImages.length} 张图片'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: 创建 lib/pages/recognition_preview_page.dart（错题看板）**

```dart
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
        // 查找匹配的知识点
        final nodes = await db.query(
          'knowledge_nodes',
          where: 'name LIKE ? AND subject_id = ?',
          whereArgs: ['%${r.knowledgePoint ?? ''}%', 2], // 默认数学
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
```

- [ ] **Step 3: 在 dashboard_page.dart 中连接拍照入口**

修改 `DashboardPage` 的 floatingActionButton onPressed：

```dart
floatingActionButton: FloatingActionButton(
  onPressed: () {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CameraPage()),
    );
  },
  child: const Icon(Icons.camera_alt),
),
```

- [ ] **Step 4: 验证编译**

Run: `flutter analyze`
Expected: No errors

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: implement camera page with AI recognition and wrong answer preview"
```
