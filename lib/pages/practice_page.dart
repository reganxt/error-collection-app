import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../database/database_helper.dart';
import '../repository/practice_repository.dart';
import '../services/question_generator.dart';
import '../services/ai_config.dart';
import '../widgets/question_card.dart';

class PracticePage extends StatefulWidget {
  const PracticePage({super.key});

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  final PracticeRepository _repo = PracticeRepository();
  List<Map<String, dynamic>> _subjects = [];
  int _selectedSubjectIndex = 0;
  List<Map<String, dynamic>> _reviewQueue = [];
  int _currentIndex = 0;
  String _currentAnswer = '';
  bool _loading = true;

  bool _reviewMode = true;
  List<String> _variantQuestions = [];
  int _variantIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    final db = await DatabaseHelper.instance.database;
    final subjects = await db.query('subjects');
    setState(() => _subjects = subjects);
    if (subjects.isNotEmpty) {
      await _loadReviews(subjects[0]['id'] as int);
    }
  }

  Future<void> _loadReviews(int subjectId) async {
    setState(() => _loading = true);
    final reviews = await _repo.getDueReviews(subjectId);
    setState(() {
      _reviewQueue = reviews;
      _currentIndex = 0;
      _loading = false;
    });
  }

  Future<void> _submitAnswer() async {
    if (_reviewQueue.isEmpty) return;
    final q = _reviewQueue[_currentIndex];
    final isCorrect = _currentAnswer.trim() == (q['answer'] as String).trim();

    await _repo.recordPractice(q['id'] as int, _currentAnswer, isCorrect);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isCorrect ? '✅ 正确！' : '❌ 错误'),
        content: Text(isCorrect ? '继续加油！' : '正确答案: ${q['answer']}'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _currentAnswer = '';
                if (_currentIndex < _reviewQueue.length - 1) {
                  _currentIndex++;
                } else if (_reviewMode) {
                  _switchToVariant();
                }
              });
            },
            child: const Text('继续'),
          ),
        ],
      ),
    );
  }

  void _switchToVariant() {
    setState(() {
      _reviewMode = false;
      _variantIndex = 0;
      _variantQuestions = [];
    });
    _generateVariants();
  }

  Future<void> _generateVariants() async {
    if (!AIConfig.isConfigured) return;
    final generator = QuestionGenerator(AIConfig.apiKey);
    final variants = <String>[];

    for (final q in _reviewQueue) {
      try {
        final variant = await generator.generateVariant(
          q['content'] as String,
          q['knowledge_name'] as String? ?? '',
        );
        variants.add(variant);
      } catch (_) {}
    }

    setState(() => _variantQuestions = variants);
  }

  Future<void> _exportToPdf() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          pw.Header(level: 0, text: '九九错题集 - 练习题'),
          ...(_reviewMode ? _reviewQueue : []).map((q) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 12),
                  pw.Text('${q['content'] as String}'),
                  pw.SizedBox(height: 40),
                  pw.Divider(),
                ],
              )),
          ..._variantQuestions.map((v) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 12),
                  pw.Text('【变式题】$v'),
                  pw.SizedBox(height: 40),
                  pw.Divider(),
                ],
              )),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'jiujiu-practice.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_reviewMode ? '错题重做' : '变式练习'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
            tooltip: '导出打印',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _reviewMode
              ? _buildReviewMode()
              : _buildVariantMode(),
    );
  }

  Widget _buildReviewMode() {
    if (_reviewQueue.isEmpty) {
      return const Center(child: Text('暂无需要复习的错题'));
    }

    final q = _reviewQueue[_currentIndex];
    return Column(
      children: [
        LinearProgressIndicator(
          value: (_currentIndex + 1) / _reviewQueue.length,
        ),
        Text('${_currentIndex + 1} / ${_reviewQueue.length}'),
        Expanded(
          child: QuestionCard(
            question: q['content'] as String,
            knowledgeName: q['knowledge_name'] as String?,
            stage: q['stage'] as int?,
            onAnswer: (v) => _currentAnswer = v,
            onSubmit: _submitAnswer,
          ),
        ),
      ],
    );
  }

  Widget _buildVariantMode() {
    if (_variantQuestions.isEmpty) {
      return const Center(child: Text('正在生成变式题...'));
    }

    return Column(
      children: [
        LinearProgressIndicator(
          value: (_variantIndex + 1) / _variantQuestions.length,
        ),
        Text('变式 ${_variantIndex + 1} / ${_variantQuestions.length}'),
        Expanded(
          child: QuestionCard(
            question: _variantQuestions[_variantIndex],
            isVariant: true,
            onAnswer: (v) => _currentAnswer = v,
            onSubmit: () {
              setState(() {
                if (_variantIndex < _variantQuestions.length - 1) {
                  _variantIndex++;
                }
              });
            },
          ),
        ),
      ],
    );
  }
}
