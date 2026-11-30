
import 'package:flutter/services.dart';

import '../models/device_metrics.dart';
import 'device_monitoring_service.dart';

class AndroidMonitoringService
    implements DeviceMonitoringService {
  static const MethodChannel _channel =
      MethodChannel('com.securemonitor/device_monitoring');

  @override
  Future<DeviceMetrics> getMetrics() async {
    final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getMetrics',
    );

    if (result == null) {
      throw Exception('Android returned no monitoring data.');
    }

    return DeviceMetrics(
      cpuUsage: (result['cpuUsage'] as num).toDouble(),
      ramUsage: (result['ramUsage'] as num).toDouble(),
      ramUsed: (result['ramUsed'] as num).toDouble(),
      ramTotal: (result['ramTotal'] as num).toDouble(),
      storageUsed: (result['storageUsed'] as num).toDouble(),
      storageTotal: (result['storageTotal'] as num).toDouble(),
      batteryLevel: (result['batteryLevel'] as num).toDouble(),
      batteryAvailable: result['batteryAvailable'] as bool,
      isCharging: result['isCharging'] as bool,
      isPluggedIn: result['isPluggedIn'] as bool,
      networkType: result['networkType'] as String,
      deviceName: result['deviceName'] as String,
      lastUpdated: DateTime.now(),
    );
  }
}
