
package com.example.secure_monitor

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Process
import android.os.StatFs
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import android.os.SystemClock

class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "SecureMonitorCPU"
    }

    private val channelName =
        "com.securemonitor/device_monitoring"

    private val executor = Executors.newSingleThreadExecutor()

    // Previous CPU sample
    private var previousCpuTime = -1L
    private var previousElapsedTime = -1L

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            if (call.method == "getMetrics") {
                executor.execute {
                    try {
                        val metrics = getDeviceMetrics()

                        runOnUiThread {
                            result.success(metrics)
                        }
                    } catch (e: Exception) {
                        runOnUiThread {
                            result.error(
                                "MONITORING_ERROR",
                                e.message,
                                null
                            )
                        }
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getDeviceMetrics(): Map<String, Any> {

        // RAM information
        val activityManager =
            getSystemService(Context.ACTIVITY_SERVICE)
                as ActivityManager

        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)

        val ramTotal = memoryInfo.totalMem.toDouble()
        val ramUsed =
            (memoryInfo.totalMem - memoryInfo.availMem).toDouble()

        val ramUsage = if (ramTotal > 0) {
            ramUsed / ramTotal
        } else {
            0.0
        }

        // Storage information
        val stat = StatFs(
            Environment.getDataDirectory().path
        )

        val storageTotal = stat.totalBytes.toDouble()
        val storageUsed =
            (stat.totalBytes - stat.availableBytes).toDouble()

        // Battery information
        val batteryIntent = registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )

        val level = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_LEVEL, -1
        ) ?: -1

        val scale = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_SCALE, -1
        ) ?: -1

        val batteryAvailable = level >= 0 && scale > 0

        val batteryLevel = if (batteryAvailable) {
            level.toDouble() / scale
        } else {
            0.0
        }

        val batteryStatus = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_STATUS, -1
        ) ?: -1

        val isCharging =
            batteryStatus == BatteryManager.BATTERY_STATUS_CHARGING ||
            batteryStatus == BatteryManager.BATTERY_STATUS_FULL

        val plugged = batteryIntent?.getIntExtra(
            BatteryManager.EXTRA_PLUGGED, 0
        ) ?: 0

        val isPluggedIn = plugged != 0

        return mapOf(
            "cpuUsage" to readCpuUsage(),
            "ramUsage" to ramUsage,
            "ramUsed" to ramUsed,
            "ramTotal" to ramTotal,
            "storageUsed" to storageUsed,
            "storageTotal" to storageTotal,
            "batteryLevel" to batteryLevel,
            "batteryAvailable" to batteryAvailable,
            "isCharging" to isCharging,
            "isPluggedIn" to isPluggedIn,
            "networkType" to getNetworkType(),
            "deviceName" to
                "${Build.MANUFACTURER} ${Build.MODEL}"
        )
    }

    // CPU usage consumed by SecureMonitor itself
    private fun readCpuUsage(): Double {

        val currentCpuTime =
            Process.getElapsedCpuTime()

        val currentElapsedTime =
            SystemClock.elapsedRealtime()

        if (previousCpuTime < 0 || previousElapsedTime < 0) {
            previousCpuTime = currentCpuTime
            previousElapsedTime = currentElapsedTime
            return 0.0
        }

        val cpuDifference =
            currentCpuTime - previousCpuTime

        val elapsedDifference =
            currentElapsedTime - previousElapsedTime

        previousCpuTime = currentCpuTime
        previousElapsedTime = currentElapsedTime

        if (elapsedDifference <= 0 || cpuDifference < 0) {
            return 0.0
        }

        // Percentage of one CPU core consumed by this app.
        val usage = (
            cpuDifference.toDouble() /
                elapsedDifference.toDouble()
        ).coerceIn(0.0, 1.0)

        Log.d(
            TAG,
            "SecureMonitor CPU usage: ${(usage * 100).toInt()}%"
        )

        return usage
    }

    // Network connection type
    private fun getNetworkType(): String {
        val connectivityManager =
            getSystemService(
                Context.CONNECTIVITY_SERVICE
            ) as ConnectivityManager

        val network = connectivityManager.activeNetwork
            ?: return "Disconnected"

        val capabilities =
            connectivityManager.getNetworkCapabilities(network)
                ?: return "Unknown"

        return when {
            capabilities.hasTransport(
                NetworkCapabilities.TRANSPORT_WIFI
            ) -> "Wi-Fi"

            capabilities.hasTransport(
                NetworkCapabilities.TRANSPORT_CELLULAR
            ) -> "Mobile"

            capabilities.hasTransport(
                NetworkCapabilities.TRANSPORT_ETHERNET
            ) -> "Ethernet"

            capabilities.hasTransport(
                NetworkCapabilities.TRANSPORT_VPN
            ) -> "VPN"

            else -> "Other"
        }
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
