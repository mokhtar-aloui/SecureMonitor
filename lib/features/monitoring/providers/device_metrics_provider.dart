
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/device_metrics.dart';
import '../services/device_monitoring_service.dart';

final deviceMetricsProvider =
    AsyncNotifierProvider<DeviceMetricsNotifier, DeviceMetrics>(
  DeviceMetricsNotifier.new,
);

class DeviceMetricsNotifier extends AsyncNotifier<DeviceMetrics> {
  late final DeviceMonitoringService _service;

  Timer? _timer;
  bool _isRefreshing = false;

  @override
  Future<DeviceMetrics> build() async {
    _service = DeviceMonitoringService.create();

    _timer?.cancel();

    ref.onDispose(() {
      _timer?.cancel();
    });

    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => refresh(),
    );

    return _service.getMetrics();
  }

  Future<void> refresh() async {
    if (_isRefreshing) return;

    _isRefreshing = true;

    try {
      final metrics = await _service.getMetrics();
      state = AsyncData(metrics);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    } finally {
      _isRefreshing = false;
    }
  }
}
