import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ai_service.dart';
import '../services/ai_config.dart';
import '../models/recognition_result.dart';
import 'recognition_preview_page.dart';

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
