
class MetricHistory {
  final DateTime timestamp;
  final double cpuUsage;
  final double ramUsage;

  const MetricHistory({
    required this.timestamp,
    required this.cpuUsage,
    required this.ramUsage,
  });
}
