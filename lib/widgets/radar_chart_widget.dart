import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class RadarChartWidget extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const RadarChartWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('暂无数据，去拍照记录错题吧'));
    }
    return SizedBox(
      height: 260,
      child: RadarChart(
        RadarChartData(
          radarTouchData: RadarTouchData(enabled: false),
          dataSets: [
            RadarDataSet(
              dataEntries: data.map((d) =>
                RadarEntry(value: (d['accuracy'] as num).toDouble())
              ).toList(),
              fillColor: Colors.blue.withAlpha(40),
              borderColor: Colors.blue,
              borderWidth: 2,
            ),
          ],
          getTitle: (index, _) => RadarChartTitle(
            text: data[index]['name'] as String,
            textStyle: const TextStyle(fontSize: 10),
          ),
          tickCount: 5,
          ticksTextStyle: const TextStyle(fontSize: 8, color: Colors.transparent),
          tickBorderData: BorderSide(color: Colors.grey[300]!),
          gridBorderData: BorderSide(color: Colors.grey[300]!),
          titlePositionPercentageOffset: 0.15,
        ),
      ),
    );
  }
}
