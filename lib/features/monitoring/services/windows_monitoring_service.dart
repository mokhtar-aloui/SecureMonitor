
import 'dart:convert';
import 'dart:io';

import '../models/device_metrics.dart';
import 'device_monitoring_service.dart';

class WindowsMonitoringService
    implements DeviceMonitoringService {
  @override
  Future<DeviceMetrics> getMetrics() async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Windows monitoring is only available on Windows.',
      );
    }

    const script = r'''
$ErrorActionPreference = 'Stop'

# Windows native APIs
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct SecureMonitorFileTime {
    public uint Low;
    public uint High;

    public ulong ToUInt64() {
        return ((ulong)High << 32) | Low;
    }
}

[StructLayout(LayoutKind.Sequential)]
public struct SecureMonitorPowerStatus {
    public byte ACLineStatus;
    public byte BatteryFlag;
    public byte BatteryLifePercent;
    public byte SystemStatusFlag;
    public uint BatteryLifeTime;
    public uint BatteryFullLifeTime;
}

public static class SecureMonitorNative {
    [DllImport("kernel32.dll")]
    public static extern bool GetSystemTimes(
        out SecureMonitorFileTime idle,
        out SecureMonitorFileTime kernel,
        out SecureMonitorFileTime user
    );

    [DllImport("kernel32.dll")]
    public static extern bool GetSystemPowerStatus(
        out SecureMonitorPowerStatus status
    );
}
'@

# CPU measurement
function Get-CpuSnapshot {
    $idle = New-Object SecureMonitorFileTime
    $kernel = New-Object SecureMonitorFileTime
    $user = New-Object SecureMonitorFileTime

    $success = [SecureMonitorNative]::GetSystemTimes(
        [ref]$idle,
        [ref]$kernel,
        [ref]$user
    )

    if (-not $success) {
        throw 'Unable to read CPU statistics.'
    }

    return [PSCustomObject]@{
        Idle = $idle.ToUInt64()
        Kernel = $kernel.ToUInt64()
        User = $user.ToUInt64()
    }
}

$first = Get-CpuSnapshot
Start-Sleep -Milliseconds 1000
$second = Get-CpuSnapshot

$totalDelta = [double](
    ($second.Kernel - $first.Kernel) +
    ($second.User - $first.User)
)

$idleDelta = [double](
    $second.Idle - $first.Idle
)

$cpuUsage = 0.0

if ($totalDelta -gt 0) {
    $cpuUsage = 1.0 - ($idleDelta / $totalDelta)
}

$cpuUsage = [Math]::Max(
    0.0,
    [Math]::Min(1.0, $cpuUsage)
)

# RAM information
$os = Get-CimInstance Win32_OperatingSystem

$ramTotal = [double]$os.TotalVisibleMemorySize * 1024
$ramFree = [double]$os.FreePhysicalMemory * 1024
$ramUsed = $ramTotal - $ramFree

$ramUsage = if ($ramTotal -gt 0) {
    $ramUsed / $ramTotal
} else {
    0.0
}

# Storage information (C: drive)
$disk = Get-CimInstance Win32_LogicalDisk `
    -Filter "DeviceID='C:'"

$storageTotal = [double]$disk.Size
$storageUsed = $storageTotal - [double]$disk.FreeSpace

# Battery and AC power information
$power = New-Object SecureMonitorPowerStatus

$powerOk = [SecureMonitorNative]::GetSystemPowerStatus(
    [ref]$power
)

$batteryAvailable = (
    $powerOk -and
    $power.BatteryFlag -ne 255 -and
    ($power.BatteryFlag -band 128) -eq 0 -and
    $power.BatteryLifePercent -le 100
)

$batteryLevel = if ($batteryAvailable) {
    [double]$power.BatteryLifePercent / 100
} else {
    0.0
}

$isPluggedIn = (
    $powerOk -and
    $power.ACLineStatus -eq 1
)

$isCharging = (
    $batteryAvailable -and
    ($power.BatteryFlag -band 8) -ne 0
)

# Network connection detection
$adapters = Get-NetAdapter -Physical `
    -ErrorAction SilentlyContinue |
    Where-Object { $_.Status -eq 'Up' }

$wifiAdapter = $adapters |
    Where-Object {
        $_.Name -match 'Wi-?Fi|Wireless|WLAN' -or
        $_.InterfaceDescription -match 'Wi-?Fi|Wireless|WLAN|802\.11'
    } |
    Select-Object -First 1

$ethernetAdapter = $adapters |
    Where-Object {
        $_.Name -match 'Ethernet' -or
        $_.InterfaceDescription -match 'Ethernet'
    } |
    Select-Object -First 1

$networkType = 'Disconnected'

if ($wifiAdapter) {
    $networkType = 'Wi-Fi'
}
elseif ($ethernetAdapter) {
    $networkType = 'Ethernet'
}
elseif ($adapters) {
    $networkType = 'Other'
}

# Windows Defender status
$antivirusStatus = 'Unknown'

try {
    $defender = Get-MpComputerStatus -ErrorAction Stop

    if ($defender.AntivirusEnabled -and
        $defender.RealTimeProtectionEnabled) {
        $antivirusStatus = 'Protected'
    }
    else {
        $antivirusStatus = 'Not fully protected'
    }
}
catch {
    $antivirusStatus = 'Unknown'
}

# Windows Firewall status
$firewallStatus = 'Unknown'

try {
    $firewallProfiles = @(
        Get-NetFirewallProfile -ErrorAction Stop
    )

    if ($firewallProfiles.Count -gt 0) {
        $disabledProfiles = @(
            $firewallProfiles | Where-Object {
                $_.Enabled -eq $false
            }
        )

        if ($disabledProfiles.Count -eq 0) {
            $firewallStatus = 'Enabled'
        }
        else {
            $firewallStatus = 'Disabled'
        }
    }
}
catch {
    $firewallStatus = 'Unknown'
}

$lastUpdateDate = 'Unknown'
$updateAgeDays = -1

try {
    $latestUpdate = Get-HotFix |
        Sort-Object InstalledOn -Descending |
        Select-Object -First 1

    if ($latestUpdate -and $latestUpdate.InstalledOn) {
        $installedDate = [datetime]$latestUpdate.InstalledOn

        $lastUpdateDate = $installedDate.ToString('yyyy-MM-dd')
        $updateAgeDays = [int](
            (Get-Date).Date - $installedDate.Date
        ).TotalDays
    }
}
catch {
    $lastUpdateDate = 'Unknown'
    $updateAgeDays = -1
}

# Prepare monitoring results
$result = @{
    cpuUsage = [double]$cpuUsage
    ramUsage = [double]$ramUsage
    ramUsed = $ramUsed
    ramTotal = $ramTotal
    storageUsed = $storageUsed
    storageTotal = $storageTotal
    batteryLevel = $batteryLevel
    batteryAvailable = [bool]$batteryAvailable
    isCharging = [bool]$isCharging
    isPluggedIn = [bool]$isPluggedIn
    networkType = $networkType
    deviceName = $env:COMPUTERNAME
    lastUpdateDate = $lastUpdateDate
    updateAgeDays = $updateAgeDays

    # Security monitoring
    antivirusStatus = $antivirusStatus
    firewallStatus = $firewallStatus
}

$result | ConvertTo-Json -Compress
''';

    try {
      final process = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-NonInteractive',
          '-Command',
          script,
        ],
      );

      if (process.exitCode != 0) {
        throw Exception(process.stderr.toString());
      }

      final data = jsonDecode(
        process.stdout.toString(),
      ) as Map<String, dynamic>;

      return DeviceMetrics(
        cpuUsage: (data['cpuUsage'] as num).toDouble(),
        ramUsage: (data['ramUsage'] as num).toDouble(),
        ramUsed: (data['ramUsed'] as num).toDouble(),
        ramTotal: (data['ramTotal'] as num).toDouble(),
        storageUsed: (data['storageUsed'] as num).toDouble(),
        storageTotal: (data['storageTotal'] as num).toDouble(),
        batteryLevel: (data['batteryLevel'] as num).toDouble(),
        batteryAvailable: data['batteryAvailable'] as bool,
        isCharging: data['isCharging'] as bool,
        isPluggedIn: data['isPluggedIn'] as bool,
        networkType: data['networkType'] as String,
        deviceName: data['deviceName'] as String,
        lastUpdated: DateTime.now(),
        antivirusStatus:
            data['antivirusStatus'] as String? ?? 'Unknown',
        firewallStatus:
            data['firewallStatus'] as String? ?? 'Unknown',
        lastUpdateDate: data['lastUpdateDate'] as String? ?? 'Unknown',
        updateAgeDays: (data['updateAgeDays'] as num?)?.toInt() ?? -1,
      );
    } catch (e) {
      throw Exception('Windows monitoring failed: $e');
    }
  }
}
