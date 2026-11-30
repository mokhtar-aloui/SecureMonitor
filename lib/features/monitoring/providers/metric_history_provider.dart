
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/metric_history.dart';
import 'device_metrics_provider.dart';

final metricHistoryProvider =
    NotifierProvider<MetricHistoryNotifier, List<MetricHistory>>(
  MetricHistoryNotifier.new,
);

class MetricHistoryNotifier extends Notifier<List<MetricHistory>> {
  late Box<Map> _historyBox;

  @override
  List<MetricHistory> build() {
    _historyBox = Hive.box<Map>('metric_history');

    // Restore previously saved samples.
    final restoredHistory = _historyBox.values
        .map((data) {
          try {
            return MetricHistory(
              timestamp: DateTime.parse(data['timestamp'] as String),
              cpuUsage: (data['cpuUsage'] as num).toDouble(),
              ramUsage: (data['ramUsage'] as num).toDouble(),
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<MetricHistory>()
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Keep only the latest 60 samples.
    final initialHistory = restoredHistory.length > 60
        ? restoredHistory.sublist(restoredHistory.length - 60)
        : restoredHistory;

    // Listen for new device measurements.
    ref.listen(deviceMetricsProvider, (previous, next) {
      next.whenData((metrics) {
        final sample = MetricHistory(
          timestamp: metrics.lastUpdated,
          cpuUsage: metrics.cpuUsage,
          ramUsage: metrics.ramUsage,
        );

        state = [...state, sample];

        if (state.length > 60) {
          state = state.sublist(state.length - 60);
        }

        unawaited(_saveSample(sample));
      });
    });

    return initialHistory;
  }

  Future<void> _saveSample(MetricHistory sample) async {
    final key = sample.timestamp.microsecondsSinceEpoch;

    await _historyBox.put(key, {
      'timestamp': sample.timestamp.toIso8601String(),
      'cpuUsage': sample.cpuUsage,
      'ramUsage': sample.ramUsage,
    });

    // Remove old samples from persistent storage.
    if (_historyBox.length > 60) {
      final keys = _historyBox.keys
          .whereType<int>()
          .toList()
        ..sort();

      final excess = keys.length - 60;

      for (final key in keys.take(excess)) {
        await _historyBox.delete(key);
      }
    }
  }
}
