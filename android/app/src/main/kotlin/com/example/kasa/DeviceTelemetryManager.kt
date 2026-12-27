package com.example.kasa

import android.Manifest
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.location.GnssStatus
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import androidx.core.content.ContextCompat
import java.io.File
import kotlin.math.roundToInt

class DeviceTelemetryManager(private val context: Context) {
    private var prevCpuTotal: Long = -1L
    private var prevCpuIdle: Long = -1L
    private var smoothedCpuPercent: Double? = null
    private var cachedCoreBounds: List<Triple<File, Long, Long>>? = null
    private var procStatReadable: Boolean? = null

    @Volatile
    private var gnssUsedInFix: Int = 0

    @Volatile
    private var gnssVisible: Int = 0

    private var gnssCallback: GnssStatus.Callback? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var connectivityListener: ((Boolean) -> Unit)? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    fun getTelemetry(): Map<String, Any?> {
        val ram = readRam()
        val storage = readStorage()
        val battery = readBattery()
        val gps = readGps()
        val cpuPercent = readCpuPercent()
        val isOnline = readIsOnline()

        return mapOf(
            "cpuPercent" to cpuPercent,
            "ramUsedGb" to ram.usedGb,
            "ramTotalGb" to ram.totalGb,
            "ramPercent" to ram.percent,
            "storageUsedGb" to storage.usedGb,
            "storageTotalGb" to storage.totalGb,
            "storagePercent" to storage.percent,
            "tempCelsius" to battery.tempCelsius,
            "batteryPercent" to battery.percent,
            "batteryCharging" to battery.charging,
            "gpsStatus" to gps.status,
            "gpsSatellites" to gps.satellites,
            "isOnline" to isOnline,
        )
    }

    fun dispose() {
        unregisterNetworkCallback()
        unregisterGnssCallback()
    }

    fun setConnectivityListener(listener: ((Boolean) -> Unit)?) {
        connectivityListener = listener
        if (listener != null) {
            registerNetworkCallback()
            listener(readIsOnline())
        } else {
            unregisterNetworkCallback()
        }
    }

    private data class RamInfo(
        val usedGb: Double,
        val totalGb: Double,
        val percent: Int,
    )

    private fun readRam(): RamInfo {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            ?: return RamInfo(0.0, 0.0, 0)
        val memInfo = ActivityManager.MemoryInfo()
        am.getMemoryInfo(memInfo)
        val totalBytes = memInfo.totalMem.coerceAtLeast(1L)
        val availBytes = memInfo.availMem.coerceIn(0L, totalBytes)
        val usedBytes = totalBytes - availBytes
        val gb = 1024.0 * 1024.0 * 1024.0
        val percent = ((usedBytes.toDouble() / totalBytes.toDouble()) * 100.0).roundToInt()
        return RamInfo(
            usedGb = usedBytes / gb,
            totalGb = totalBytes / gb,
            percent = percent.coerceIn(0, 100),
        )
    }

    private data class StorageInfo(
        val usedGb: Double,
        val totalGb: Double,
        val percent: Double,
    )

    private fun readStorage(): StorageInfo {
        return try {
            val stat = StatFs(Environment.getDataDirectory().path)
            val totalBytes = stat.totalBytes.coerceAtLeast(1L)
            val availBytes = stat.availableBytes.coerceIn(0L, totalBytes)
            val usedBytes = totalBytes - availBytes
            val gb = 1024.0 * 1024.0 * 1024.0
            val percent = ((usedBytes.toDouble() / totalBytes.toDouble()) * 100.0)
                .coerceIn(0.0, 100.0)
            StorageInfo(
                usedGb = usedBytes / gb,
                totalGb = totalBytes / gb,
                percent = percent,
            )
        } catch (_: Throwable) {
            StorageInfo(0.0, 0.0, 0.0)
        }
    }

    private data class BatteryInfo(
        val percent: Int?,
        val charging: Boolean,
        val tempCelsius: Double?,
    )

    private fun readBattery(): BatteryInfo {
        return try {
            val intent = context.registerReceiver(
                null,
                IntentFilter(Intent.ACTION_BATTERY_CHANGED),
            )
            if (intent == null) {
                return BatteryInfo(null, false, null)
            }
            val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
            val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
            val percent = if (level >= 0 && scale > 0) {
                ((level * 100.0) / scale).roundToInt().coerceIn(0, 100)
            } else {
                null
            }
            val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
            val charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                status == BatteryManager.BATTERY_STATUS_FULL
            val tempTenths = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE)
            val tempCelsius = if (tempTenths > -1000 && tempTenths < 2000) {
                tempTenths / 10.0
            } else {
                null
            }
            BatteryInfo(percent, charging, tempCelsius)
        } catch (_: Throwable) {
            BatteryInfo(null, false, null)
        }
    }

    private fun readCpuPercent(): Int? {
        // 1) /proc/stat delta (works on emulators and devices without strict SELinux restriction)
        if (procStatReadable != false) {
            try {
                val procStat = File("/proc/stat")
                if (procStat.canRead()) {
                    procStatReadable = true
                    val firstLine = procStat.bufferedReader().use { it.readLine() }
                    if (firstLine != null && firstLine.startsWith("cpu ")) {
                        val parts = firstLine.trim().split(Regex("\\s+")).drop(1)
                        if (parts.size >= 5) {
                            val values = parts.mapNotNull { it.toLongOrNull() }
                            val idle = values[3] + (values.getOrNull(4) ?: 0L)
                            val total = values.sum()
                            val prevTotal = prevCpuTotal
                            val prevIdle = prevCpuIdle
                            prevCpuTotal = total
                            prevCpuIdle = idle
                            if (prevTotal > 0L && total > prevTotal) {
                                val totalDelta = total - prevTotal
                                val idleDelta = (idle - prevIdle).coerceAtLeast(0L)
                                val usage = (((totalDelta - idleDelta).toDouble() / totalDelta) * 100.0)
                                    .roundToInt()
                                    .coerceIn(0, 100)
                                return usage
                            }
                        }
                    }
                } else {
                    procStatReadable = false
                }
            } catch (_: Throwable) {
                procStatReadable = false
            }
        }

        // 2) Sysfs CPU frequency scaling ratio across cores (cached min/max bounds, smoothed against touch-boost spikes)
        try {
            val bounds = cachedCoreBounds ?: buildCoreBounds().also { cachedCoreBounds = it }
            var ratioSum = 0.0
            var counted = 0
            for ((curFile, minFreq, maxFreq) in bounds) {
                val cur = curFile.readText().trim().toLongOrNull() ?: continue
                val span = (maxFreq - minFreq).coerceAtLeast(1L)
                val normalized = ((cur - minFreq).toDouble() / span.toDouble()).coerceIn(0.0, 1.0)
                ratioSum += normalized
                counted++
            }
            if (counted > 0) {
                val rawPercent = (ratioSum / counted) * 100.0
                val prev = smoothedCpuPercent
                val next = if (prev == null) rawPercent else (prev * 0.6 + rawPercent * 0.4)
                smoothedCpuPercent = next
                return next.roundToInt().coerceIn(0, 100)
            }
        } catch (_: Throwable) {
            // Fall through to loadavg
        }

        // 3) /proc/loadavg fallback
        try {
            val loadAvg = File("/proc/loadavg")
            if (loadAvg.canRead()) {
                val first = loadAvg.readText().trim().split(Regex("\\s+")).firstOrNull()
                val load1 = first?.toDoubleOrNull()
                if (load1 != null) {
                    val cores = Runtime.getRuntime().availableProcessors().coerceAtLeast(1)
                    return ((load1 / cores) * 100.0).roundToInt().coerceIn(0, 100)
                }
            }
        } catch (_: Throwable) {
            // Unavailable
        }

        return null
    }

    private fun buildCoreBounds(): List<Triple<File, Long, Long>> {
        val cores = Runtime.getRuntime().availableProcessors().coerceAtLeast(1)
        val result = ArrayList<Triple<File, Long, Long>>(cores)
        for (i in 0 until cores) {
            val curFile = File("/sys/devices/system/cpu/cpu$i/cpufreq/scaling_cur_freq")
            val maxFile = File("/sys/devices/system/cpu/cpu$i/cpufreq/cpuinfo_max_freq")
            val minFile = File("/sys/devices/system/cpu/cpu$i/cpufreq/cpuinfo_min_freq")
            if (curFile.canRead() && maxFile.canRead()) {
                val max = maxFile.readText().trim().toLongOrNull() ?: continue
                val min = if (minFile.canRead()) {
                    minFile.readText().trim().toLongOrNull() ?: 0L
                } else {
                    0L
                }
                if (max > 0L) {
                    result.add(Triple(curFile, min.coerceIn(0L, max - 1L), max))
                }
            }
        }
        return result
    }

    private data class GpsInfo(
        val status: String,
        val satellites: Int,
    )

    fun readIsOnline(): Boolean {
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val network = cm.activeNetwork ?: return false
                val caps = cm.getNetworkCapabilities(network) ?: return false
                val hasTransport = caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                hasTransport &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
            } else {
                @Suppress("DEPRECATION")
                cm.activeNetworkInfo?.isConnected == true
            }
        } catch (_: Throwable) {
            false
        }
    }

    private fun registerNetworkCallback() {
        if (networkCallback != null || Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                notifyConnectivity()
            }

            override fun onCapabilitiesChanged(
                network: Network,
                networkCapabilities: NetworkCapabilities,
            ) {
                notifyConnectivity()
            }

            override fun onLost(network: Network) {
                notifyConnectivity()
            }

            override fun onUnavailable() {
                notifyConnectivity()
            }
        }
        try {
            cm.registerDefaultNetworkCallback(callback)
            networkCallback = callback
        } catch (_: Throwable) {
            // Ignore on restricted devices
        }
    }

    private fun unregisterNetworkCallback() {
        val cb = networkCallback ?: return
        networkCallback = null
        try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            cm?.unregisterNetworkCallback(cb)
        } catch (_: Throwable) {
            // Ignore
        }
    }

    private fun notifyConnectivity() {
        val listener = connectivityListener ?: return
        val online = readIsOnline()
        mainHandler.post { listener(online) }
    }

    private fun readGps(): GpsInfo {
        return try {
            val lm = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
                ?: return GpsInfo("OFF", 0)
            val gpsEnabled = lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
            if (!gpsEnabled) {
                unregisterGnssCallback()
                return GpsInfo("OFF", 0)
            }

            val hasFine = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED
            val hasCoarse = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED

            if (!hasFine && !hasCoarse) {
                return GpsInfo("STANDBY", 0)
            }

            if (hasFine) {
                ensureGnssCallbackRegistered(lm)
            }

            val used = gnssUsedInFix
            val visible = gnssVisible
            when {
                used > 0 -> GpsInfo("LOCK", used)
                visible > 0 -> GpsInfo("SEARCH", visible)
                else -> GpsInfo("READY", 0)
            }
        } catch (_: Throwable) {
            GpsInfo("OFF", 0)
        }
    }

    private fun ensureGnssCallbackRegistered(lm: LocationManager) {
        if (gnssCallback != null || Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val callback = object : GnssStatus.Callback() {
            override fun onSatelliteStatusChanged(status: GnssStatus) {
                var used = 0
                val total = status.satelliteCount
                for (i in 0 until total) {
                    if (status.usedInFix(i)) {
                        used++
                    }
                }
                gnssUsedInFix = used
                gnssVisible = total
            }

            override fun onStopped() {
                gnssUsedInFix = 0
                gnssVisible = 0
            }
        }
        try {
            @Suppress("DEPRECATION")
            lm.registerGnssStatusCallback(callback, mainHandler)
            gnssCallback = callback
        } catch (_: SecurityException) {
            // Permission revoked
        } catch (_: Throwable) {
            // Ignore on unsupported devices
        }
    }

    private fun unregisterGnssCallback() {
        val cb = gnssCallback ?: return
        gnssCallback = null
        gnssUsedInFix = 0
        gnssVisible = 0
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                val lm = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
                lm?.unregisterGnssStatusCallback(cb)
            } catch (_: Throwable) {
                // Ignore
            }
        }
    }
}
