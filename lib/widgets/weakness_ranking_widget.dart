import 'package:flutter/material.dart';

class WeaknessRankingWidget extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const WeaknessRankingWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('暂无薄弱知识点'));
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: data.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = data[index];
        final accuracy = (item['accuracy'] as num).toDouble();
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: accuracy < 50 ? Colors.red[100] : Colors.orange[100],
            child: Text('${index + 1}', style: TextStyle(
              fontWeight: FontWeight.bold,
              color: accuracy < 50 ? Colors.red : Colors.orange,
            )),
          ),
          title: Text(item['name'] as String),
          trailing: Text(
            '${accuracy.toStringAsFixed(1)}%',
            style: TextStyle(
              color: accuracy < 50 ? Colors.red : Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }
}
