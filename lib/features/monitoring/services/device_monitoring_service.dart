
import 'package:flutter/foundation.dart';

import '../models/device_metrics.dart';
import 'android_monitoring_service.dart';
import 'windows_monitoring_service.dart';

abstract class DeviceMonitoringService {
  Future<DeviceMetrics> getMetrics();

  factory DeviceMonitoringService.create() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidMonitoringService();
    }

    if (defaultTargetPlatform == TargetPlatform.windows) {
      return WindowsMonitoringService();
    }

    throw UnsupportedError(
      'SecureMonitor does not support this platform yet.',
    );
  }
}
