
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/server.dart';

final serversProvider =
    NotifierProvider<ServersNotifier, List<Server>>(
  ServersNotifier.new,
);

class ServersNotifier extends Notifier<List<Server>> {
  @override
  List<Server> build() {
    return const [
      Server(
        name: 'Production Server',
        address: '192.168.1.10',
        status: 'Online',
        cpu: 0.42,
        ram: 0.68,
      ),
      Server(
        name: 'Database Server',
        address: '192.168.1.20',
        status: 'Warning',
        cpu: 0.87,
        ram: 0.79,
      ),
      Server(
        name: 'Backup Server',
        address: '192.168.1.30',
        status: 'Offline',
        cpu: 0,
        ram: 0,
      ),
    ];
  }

  // Simulate a new monitoring update.
  void simulateUpdate() {
    state = [
      for (final server in state)
        if (server.status == 'Offline')
          server
        else
          server.copyWith(
            cpu: server.cpu >= 0.90 ? 0.30 : server.cpu + 0.05,
            ram: server.ram >= 0.90 ? 0.40 : server.ram + 0.02,
          ),
    ];
  }

  void updateServerStatus(String address, String newStatus) {
    state = [
      for (final server in state)
        if (server.address == address)
          server.copyWith(status: newStatus)
        else
          server,
    ];
  }
}
