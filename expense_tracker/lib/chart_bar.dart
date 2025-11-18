import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'models.dart';

class ExpenseBarChart extends StatelessWidget {
  final List<Expense> expenses;
  const ExpenseBarChart({super.key, required this.expenses});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    final Map<int, double> dailyTotals = {for (int i = 0; i < 7; i++) DateTime(start.year, start.month, start.day + i).day: 0};

    for (final e in expenses) {
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      if (!d.isBefore(start)) {
        dailyTotals[d.day] = (dailyTotals[d.day] ?? 0) + e.amount;
      }
    }

    final bars = dailyTotals.entries.map((entry) {
      final day = entry.key;
      final amount = entry.value;
      return BarChartGroupData(
        x: day,
        barRods: [BarChartRodData(toY: amount, color: Colors.indigo, width: 14)],
      );
    }).toList();

    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            const Text('Spending (Last 7 Days)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  barGroups: bars,
                  titlesData: FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
