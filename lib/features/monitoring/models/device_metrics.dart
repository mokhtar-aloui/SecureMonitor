class DeviceMetrics {
  final double cpuUsage;
  final double ramUsage;
  final double ramUsed;
  final double ramTotal;
  final double storageUsed;
  final double storageTotal;
  final double batteryLevel;
  final bool batteryAvailable;
  final bool isCharging;
  final bool isPluggedIn;
  final String networkType;
  final String deviceName;
  final DateTime lastUpdated;
  final String antivirusStatus;
  final String firewallStatus;
  final String lastUpdateDate;
  final int updateAgeDays;

  const DeviceMetrics({
    required this.cpuUsage,
    required this.ramUsage,
    required this.ramUsed,
    required this.ramTotal,
    required this.storageUsed,
    required this.storageTotal,
    required this.batteryLevel,
    required this.batteryAvailable,
    required this.isCharging,
    required this.isPluggedIn,
    required this.networkType,
    required this.deviceName,
    required this.lastUpdated,
    this.antivirusStatus = 'Unknown',
    this.firewallStatus = 'Unknown',
    this.lastUpdateDate = 'Unknown',
    this.updateAgeDays = -1,
  });
}