import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_provider.dart';
import '../../monitoring/models/device_metrics.dart';
import '../../monitoring/models/metric_history.dart';
import '../../monitoring/providers/device_metrics_provider.dart';
import '../../monitoring/providers/metric_history_provider.dart';
import '../widgets/resource_history_chart.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const Color background = Color(0xFF101820);
  static const Color accent = Color(0xFF00BFA5);
  static const Color muted = Color(0xFF9EACB9);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(deviceMetricsProvider);
    final history = ref.watch(metricHistoryProvider);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'SecureMonitor',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh device metrics',
            onPressed: () {
              ref.read(deviceMetricsProvider.notifier).refresh();
            },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'View notifications',
            onPressed: () {
              final metrics = metricsAsync.asData?.value;

              if (metrics != null) {
                _showNotifications(context, metrics);
              }
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return metricsAsync.when(
            data: (metrics) => _buildDashboard(
              context,
              constraints.maxWidth,
              metrics,
              history,
            ),
            loading: () =>
                const Center(child: CircularProgressIndicator(color: accent)),
            error: (error, stack) => _ErrorView(
              message: error.toString(),
              onRetry: () {
                ref.read(deviceMetricsProvider.notifier).refresh();
              },
            ),
          );
        },
      ),
    );
  }

  void _showNotifications(BuildContext context, DeviceMetrics metrics) {
    final isWindows = defaultTargetPlatform == TargetPlatform.windows;

    final storageUsage = metrics.storageTotal > 0
        ? metrics.storageUsed / metrics.storageTotal
        : 0.0;

    final alerts = <Widget>[];

    if (metrics.cpuUsage >= 0.80) {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.warning_amber, color: Colors.orange),
          title: Text('High CPU usage'),
          subtitle: Text('Processor utilization is above 80%.'),
        ),
      );
    }

    if (metrics.ramUsage >= 0.85) {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.memory, color: Colors.orange),
          title: Text('High memory usage'),
          subtitle: Text('RAM utilization is above 85%.'),
        ),
      );
    }

    if (storageUsage >= 0.90) {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.storage, color: Colors.redAccent),
          title: Text('Low storage availability'),
          subtitle: Text('Storage utilization is above 90%.'),
        ),
      );
    }

    if (isWindows && metrics.antivirusStatus == 'Not fully protected') {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.shield_outlined, color: Colors.red),
          title: Text('Antivirus protection warning'),
          subtitle: Text(
            'Windows Defender is not fully protecting your device.',
          ),
        ),
      );
    }

    if (isWindows && metrics.firewallStatus == 'Disabled') {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.security, color: Colors.red),
          title: Text('Firewall disabled'),
          subtitle: Text('One or more Windows Firewall profiles are disabled.'),
        ),
      );
    }

    if (alerts.isEmpty) {
      alerts.add(
        const ListTile(
          leading: Icon(Icons.check_circle_outline, color: Colors.green),
          title: Text('No warnings detected'),
          subtitle: Text('No resource or security warnings were detected.'),
        ),
      );
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Notifications'),
          content: SizedBox(
            width: 350,
            child: Column(mainAxisSize: MainAxisSize.min, children: alerts),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    double width,
    DeviceMetrics metrics,
    List<MetricHistory> history,
  ) {
    final isWindows = defaultTargetPlatform == TargetPlatform.windows;

    final columns = width >= 1000
        ? 4
        : width >= 600
        ? 2
        : 1;

    final storageUsage = metrics.storageTotal > 0
        ? metrics.storageUsed / metrics.storageTotal
        : 0.0;

    final batteryAvailable = metrics.batteryAvailable;

    return SingleChildScrollView(
      padding: EdgeInsets.all(width < 600 ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Device Monitoring Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Monitor the health and performance of your device.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 28),

          _sectionTitle('Device Overview'),
          const SizedBox(height: 14),

          GridView.count(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: width < 600 ? 1.8 : 1.8,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _MetricCard(
                title: 'CPU Usage',
                value: '${_percent(metrics.cpuUsage)}%',
                detail: 'Processor utilization',
                icon: Icons.memory,
                color: Colors.blue,
                progress: metrics.cpuUsage,
              ),
              _MetricCard(
                title: 'RAM Usage',
                value: '${_percent(metrics.ramUsage)}%',
                detail:
                    '${_formatBytes(metrics.ramUsed)} / ${_formatBytes(metrics.ramTotal)}',
                icon: Icons.storage,
                color: Colors.orange,
                progress: metrics.ramUsage,
              ),
              _MetricCard(
                title: 'Storage',
                value: '${_percent(storageUsage)}%',
                detail:
                    '${_formatBytes(metrics.storageUsed)} / ${_formatBytes(metrics.storageTotal)}',
                icon: Icons.sd_storage_outlined,
                color: Colors.purple,
                progress: storageUsage,
              ),
              _MetricCard(
                title: 'Battery',
                value: batteryAvailable
                    ? '${_percent(metrics.batteryLevel)}%'
                    : 'Unavailable',
                detail: !batteryAvailable
                    ? 'No battery information'
                    : metrics.isCharging
                    ? 'Charging'
                    : metrics.isPluggedIn
                    ? 'Plugged in'
                    : 'Not plugged in',
                icon: Icons.battery_charging_full,
                color: Colors.green,
                progress: batteryAvailable ? metrics.batteryLevel : 0,
              ),
            ],
          ),

          const SizedBox(height: 30),

          _sectionTitle('Resource History'),
          const SizedBox(height: 14),
          ResourceHistoryChart(history: history),

          const SizedBox(height: 30),

          _sectionTitle('Device Information'),
          const SizedBox(height: 14),
          _DeviceInfoCard(metrics: metrics),

          if (isWindows) ...[
            const SizedBox(height: 30),
            _sectionTitle('Security Status'),
            const SizedBox(height: 14),
            _SecurityStatusCard(metrics: metrics),

            const SizedBox(height: 30),
            _sectionTitle('Windows Update'),
            const SizedBox(height: 14),
            _WindowsUpdateCard(metrics: metrics),
          ],

          const SizedBox(height: 30),

          _sectionTitle('Resource Alerts'),
          const SizedBox(height: 14),
          _ResourceAlertsCard(
            metrics: metrics,
            storageUsage: storageUsage,
            showWindowsSecurity: isWindows,
          ),

          const SizedBox(height: 20),

          Text(
            'Last updated: ${_formatTime(metrics.lastUpdated)}',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  static int _percent(double value) {
    return (value.clamp(0.0, 1.0) * 100).round();
  }

  static String _formatBytes(double bytes) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String _formatTime(DateTime time) {
    final local = time.toLocal();

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');

    return '$hour:$minute:$second';
  }
}

class _SecurityStatusCard extends StatelessWidget {
  final DeviceMetrics metrics;

  const _SecurityStatusCard({required this.metrics});

  Color _statusColor(String status) {
    switch (status) {
      case 'Protected':
      case 'Enabled':
        return Colors.green;
      case 'Not fully protected':
      case 'Disabled':
        return Colors.redAccent;
      default:
        return Colors.orange;
    }
  }

  Widget _securityRow({
    required IconData icon,
    required String title,
    required String status,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Colors.white70, size: 25),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == 'Protected' || status == 'Enabled'
                ? Icons.check_circle
                : Icons.warning_amber,
            color: _statusColor(status),
            size: 18,
          ),
          const SizedBox(width: 7),
          Text(
            status,
            style: TextStyle(
              color: _statusColor(status),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          children: [
            _securityRow(
              icon: Icons.shield_outlined,
              title: 'Windows Defender',
              status: metrics.antivirusStatus,
            ),
            const Divider(height: 16, color: Colors.white12),
            _securityRow(
              icon: Icons.security,
              title: 'Windows Firewall',
              status: metrics.firewallStatus,
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowsUpdateCard extends StatelessWidget {
  final DeviceMetrics metrics;

  const _WindowsUpdateCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final age = metrics.updateAgeDays;

    final String status;
    final Color color;

    if (age < 0) {
      status = 'Unknown';
      color = Colors.orange;
    } else if (age <= 30) {
      status = 'Recently updated';
      color = Colors.green;
    } else if (age <= 90) {
      status = 'Update may be overdue';
      color = Colors.orange;
    } else {
      status = 'No recent update detected';
      color = Colors.redAccent;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.system_update, color: Colors.white70),
              title: const Text('Last installed update'),
              subtitle: Text(metrics.lastUpdateDate),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline, color: color),
              title: const Text('Update status'),
              subtitle: Text(
                status,
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ),
            if (age >= 0)
              Text(
                '$age days since the latest installed hotfix.',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
  final double progress;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 25),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0).toDouble(),
              minHeight: 6,
              borderRadius: BorderRadius.circular(10),
              backgroundColor: Colors.white10,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceInfoCard extends StatelessWidget {
  final DeviceMetrics metrics;

  const _DeviceInfoCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _InfoRow(
              icon: Icons.computer,
              label: 'Device',
              value: metrics.deviceName,
            ),
            const Divider(height: 24, color: Colors.white12),
            _InfoRow(
              icon: Icons.wifi,
              label: 'Network',
              value: metrics.networkType,
            ),
            const Divider(height: 24, color: Colors.white12),
            _InfoRow(
              icon: Icons.update,
              label: 'Last collection',
              value: metrics.lastUpdated.toLocal().toString().split('.').first,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ResourceAlertsCard extends StatelessWidget {
  final DeviceMetrics metrics;
  final double storageUsage;
  final bool showWindowsSecurity;

  const _ResourceAlertsCard({
    required this.metrics,
    required this.storageUsage,
    required this.showWindowsSecurity,
  });

  @override
  Widget build(BuildContext context) {
    final alerts = <Widget>[];

    if (metrics.cpuUsage >= 0.80) {
      alerts.add(
        const _AlertItem(
          title: 'High CPU usage',
          description: 'CPU utilization is above 80%.',
          color: Colors.orange,
          icon: Icons.warning_amber,
        ),
      );
    }

    if (metrics.ramUsage >= 0.85) {
      alerts.add(
        const _AlertItem(
          title: 'High memory usage',
          description: 'RAM utilization is above 85%.',
          color: Colors.orange,
          icon: Icons.memory,
        ),
      );
    }

    if (storageUsage >= 0.90) {
      alerts.add(
        const _AlertItem(
          title: 'Low storage availability',
          description: 'Storage utilization is above 90%.',
          color: Colors.redAccent,
          icon: Icons.storage,
        ),
      );
    }

    if (showWindowsSecurity &&
        metrics.antivirusStatus == 'Not fully protected') {
      alerts.add(
        const _AlertItem(
          title: 'Antivirus protection disabled',
          description: 'Windows Defender requires attention.',
          color: Colors.redAccent,
          icon: Icons.shield_outlined,
        ),
      );
    }

    if (showWindowsSecurity && metrics.firewallStatus == 'Disabled') {
      alerts.add(
        const _AlertItem(
          title: 'Firewall disabled',
          description: 'One or more Windows Firewall profiles are disabled.',
          color: Colors.redAccent,
          icon: Icons.security,
        ),
      );
    }

    if (alerts.isEmpty) {
      alerts.add(
        const _AlertItem(
          title: 'No warnings detected',
          description: 'Current resource and security checks show no warnings.',
          color: Colors.green,
          icon: Icons.check_circle_outline,
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < alerts.length; i++) ...[
              if (i > 0) const Divider(height: 24, color: Colors.white12),
              alerts[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertItem extends StatelessWidget {
  final String title;
  final String description;
  final Color color;
  final IconData icon;

  const _AlertItem({
    required this.title,
    required this.description,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Unable to retrieve device metrics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: Colors.white54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
