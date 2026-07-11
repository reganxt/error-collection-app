import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../repository/dashboard_repository.dart';
import '../widgets/subject_tab_bar.dart';
import '../widgets/radar_chart_widget.dart';
import '../widgets/trend_chart_widget.dart';
import '../widgets/weakness_ranking_widget.dart';
import 'camera_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardRepository _repo = DashboardRepository();
  List<Map<String, dynamic>> _subjects = [];
  int _selectedSubjectIndex = 0;

  List<Map<String, dynamic>> _radarData = [];
  List<Map<String, dynamic>> _trendData = [];
  List<Map<String, dynamic>> _rankingData = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    final db = await DatabaseHelper.instance.database;
    final subjects = await db.query('subjects');
    setState(() {
      _subjects = subjects;
      _loading = false;
    });
    if (subjects.isNotEmpty) {
      _loadDashboardData(subjects[0]['id'] as int);
    }
  }

  Future<void> _loadDashboardData(int subjectId) async {
    setState(() => _loading = true);
    final radar = await _repo.getSubjectAccuracy(subjectId);
    final trend = await _repo.getAccuracyTrend(subjectId);
    final ranking = await _repo.getWeaknessRanking(subjectId);
    setState(() {
      _radarData = radar;
      _trendData = trend;
      _rankingData = ranking;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('九九错题集')),
      body: Column(
        children: [
          SubjectTabBar(
            subjects: _subjects,
            selectedIndex: _selectedSubjectIndex,
            onChanged: (index) {
              setState(() => _selectedSubjectIndex = index);
              _loadDashboardData(_subjects[index]['id'] as int);
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('知识点掌握度', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  RadarChartWidget(data: _radarData),
                  const SizedBox(height: 24),
                  const Text('正确率趋势', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TrendChartWidget(data: _trendData),
                  const SizedBox(height: 24),
                  const Text('薄弱知识点排行', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  WeaknessRankingWidget(data: _rankingData),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CameraPage()),
          );
        },
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}
