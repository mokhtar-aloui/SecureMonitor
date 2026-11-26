import 'package:go_router/go_router.dart';
import '../../authentication/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/servers_provider.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const Color background = Color(0xFF101820);
  static const Color surface = Color(0xFF1B2733);
  static const Color accent = Color(0xFF00BFA5);
  static const Color muted = Color(0xFF9EACB9);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serversProvider);

    final totalServers = servers.length;
    final onlineServers = servers.where((s) => s.status == 'Online').length;
    final warningServers = servers.where((s) => s.status == 'Warning').length;
    final offlineServers = servers.where((s) => s.status == 'Offline').length;
    return Scaffold(
      appBar: AppBar(
  title: const Text(
    'SecureMonitor',
    style: TextStyle(fontWeight: FontWeight.bold),
  ),
  actions: [
    IconButton(
      tooltip: 'Simulate monitoring update',
      onPressed: () {
        ref.read(serversProvider.notifier).simulateUpdate();
      },
      icon: const Icon(Icons.refresh),
    ),
    IconButton(
      onPressed: () {},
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
          final width = constraints.maxWidth;

          final columns = width >= 1000
              ? 4
              : width >= 600
                  ? 2
                  : 1;

          return SingleChildScrollView(
            padding: EdgeInsets.all(width < 600 ? 16 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Network Monitoring Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Monitor your infrastructure in real time.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 28),

                // Overview statistics
                _sectionTitle('Infrastructure Overview'),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: width < 600 ? 2.5 : 1.8,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _StatCard(
                      title: 'Total Servers',
                      value: '$totalServers',
                      icon: Icons.dns_outlined,
                      color: Colors.blue,
                    ),
                    _StatCard(
                      title: 'Online',
                      value: '$onlineServers',
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                    ),
                    _StatCard(
                      title: 'Warnings',
                      value: '$warningServers',
                      icon: Icons.warning_amber_outlined,
                      color: Colors.orange,
                    ),
                    _StatCard(
                      title: 'Offline',
                      value: '$offlineServers',
                      icon: Icons.error_outline,
                      color: Colors.redAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // Server list
                _sectionTitle('Server Status'),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: width >= 900 ? 3 : width >= 600 ? 2 : 1,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: width < 600 ? 2.1 : 1.5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: servers.map((server) {
                    return _ServerCard(
                      name: server.name,
                      address: server.address,
                      status: server.status,
                      cpu: server.cpu,
                      ram: server.ram,
                    );
                  }).toList(),
                ),

                const SizedBox(height: 30),

                // Performance and alerts
                if (width >= 900)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _PerformanceCard()),
                      SizedBox(width: 16),
                      Expanded(child: _AlertsCard()),
                    ],
                  )
                else ...[
                  const _PerformanceCard(),
                  const SizedBox(height: 16),
                  const _AlertsCard(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

// Reusable overview card
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable server card
class _ServerCard extends StatelessWidget {
  final String name;
  final String address;
  final String status;
  final double cpu;
  final double ram;

  const _ServerCard({
    required this.name,
    required this.address,
    required this.status,
    required this.cpu,
    required this.ram,
  });

  Color get statusColor {
    switch (status) {
      case 'Online':
        return Colors.green;
      case 'Warning':
        return Colors.orange;
      default:
        return Colors.redAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dns_outlined, color: Colors.white70),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              address,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const Spacer(),
            _UsageBar(label: 'CPU', value: cpu),
            const SizedBox(height: 10),
            _UsageBar(label: 'RAM', value: ram),
          ],
        ),
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  final String label;
  final double value;

  const _UsageBar({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 38,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: LinearProgressIndicator(
            value: value,
            minHeight: 7,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.white10,
            color: value >= 0.8 ? Colors.orange : const Color(0xFF00BFA5),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${(value * 100).round()}%',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

// CPU performance chart
class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CPU Performance',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Last 60 minutes · Simulated data',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 100,
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 30),
                        FlSpot(1, 45),
                        FlSpot(2, 38),
                        FlSpot(3, 65),
                        FlSpot(4, 55),
                        FlSpot(5, 75),
                        FlSpot(6, 60),
                        FlSpot(7, 82),
                      ],
                      isCurved: true,
                      barWidth: 3,
                      color: const Color(0xFF00BFA5),
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF00BFA5).withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Recent security alerts
class _AlertsCard extends StatelessWidget {
  const _AlertsCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Recent Alerts',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 18),
            _AlertItem(
              title: 'High CPU usage',
              description: 'Database Server · 2 minutes ago',
              color: Colors.orange,
              icon: Icons.warning_amber,
            ),
            Divider(height: 24, color: Colors.white12),
            _AlertItem(
              title: 'Server disconnected',
              description: 'Backup Server · 15 minutes ago',
              color: Colors.redAccent,
              icon: Icons.error_outline,
            ),
            Divider(height: 24, color: Colors.white12),
            _AlertItem(
              title: 'System check completed',
              description: 'Production Server · 1 hour ago',
              color: Colors.green,
              icon: Icons.check_circle_outline,
            ),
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
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
