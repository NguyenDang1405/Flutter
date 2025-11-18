import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'models.dart';

class ExpensePieChart extends StatelessWidget {
  final List<Expense> expenses;
  const ExpensePieChart({super.key, required this.expenses});

  @override
  Widget build(BuildContext context) {
    final Map<String, double> totals = {};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final sections = totals.entries.map((entry) {
      final color = _colorForCategory(entry.key);
      return PieChartSectionData(
        color: color,
        title: '${entry.key}\n${entry.value.toStringAsFixed(0)}',
        value: entry.value,
        radius: 60,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            const Text('Expense Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: sections,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorForCategory(String cat) {
    switch (cat) {
      case 'Food':
        return Colors.orange;
      case 'Transport':
        return Colors.blue;
      case 'Entertainment':
        return Colors.purple;
      default:
        return Colors.green;
    }
  }
}
