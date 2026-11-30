
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../features/monitoring/models/metric_history.dart';

class ResourceHistoryChart extends StatelessWidget {
  final List<MetricHistory> history;

  const ResourceHistoryChart({
    super.key,
    required this.history,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1B2733),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Resource Usage History',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            if (history.length < 2)
              const SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'Collecting monitoring data...',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else ...[
              const Text(
                'CPU Usage',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              _buildChart(
                history.map((item) => item.cpuUsage).toList(),
              ),
              const SizedBox(height: 28),
              const Text(
                'RAM Usage',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              _buildChart(
                history.map((item) => item.ramUsage).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<double> values) {
    return SizedBox(
      height: 150,
      child: LineChart(
        LineChartData(
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  return LineTooltipItem(
                    '${(spot.y * 100).toStringAsFixed(1)}%',
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          minY: 0,
          maxY: 1,
          minX: 0,
          maxX: (values.length - 1).toDouble(),
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: 0.25,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${(value * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: values.asMap().entries.map((entry) {
                return FlSpot(
                  entry.key.toDouble(),
                  entry.value.clamp(0.0, 1.0).toDouble(),
                );
              }).toList(),
              isCurved: true,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true),
            ),
          ],
        ),
      ),
    );
  }
}
