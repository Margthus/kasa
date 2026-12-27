package com.example.kasa

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val TORRENT_METHOD_CHANNEL = "com.example.kasa/torrent"
        private const val TORRENT_EVENT_CHANNEL = "com.example.kasa/torrent_events"
        private const val KIWIX_METHOD_CHANNEL = "com.example.kasa/kiwix"
        private const val TELEMETRY_METHOD_CHANNEL = "com.example.kasa/telemetry"
        private const val CONNECTIVITY_EVENT_CHANNEL = "com.example.kasa/connectivity"
    }

    private val kiwixServerManager = KiwixServerManager()
    private val kiwixExecutor = Executors.newSingleThreadExecutor()
    private val telemetryExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var telemetryManager: DeviceTelemetryManager? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TORRENT_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                TorrentForegroundService.engine.setEventSink(events)
            }

            override fun onCancel(arguments: Any?) {
                TorrentForegroundService.engine.setEventSink(null)
            }
        })

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TORRENT_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "startTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        val torrentPath = call.argument<String>("torrentPath")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing torrentPath", null)
                        val saveDir = call.argument<String>("saveDir")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing saveDir", null)
                        val urlSeeds = call.argument<List<String>>("urlSeeds") ?: emptyList()

                        TorrentForegroundService.ensureRunning(applicationContext)
                        val meta = TorrentForegroundService.engine.startTorrent(
                            id,
                            torrentPath,
                            saveDir,
                            urlSeeds
                        )
                        result.success(meta)
                    }

                    "pauseTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        TorrentForegroundService.engine.pauseTorrent(id)
                        result.success(true)
                    }

                    "resumeTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        TorrentForegroundService.ensureRunning(applicationContext)
                        TorrentForegroundService.engine.resumeTorrent(id)
                        result.success(true)
                    }

                    "cancelTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        TorrentForegroundService.engine.cancelTorrent(id)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("TORRENT_ERROR", e.message ?: "Torrent engine error", null)
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            KIWIX_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "startZimServer" -> {
                        val zimPath = call.argument<String>("zimPath")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing zimPath", null)
                        kiwixExecutor.execute {
                            try {
                                val info = kiwixServerManager.startForZim(applicationContext, zimPath)
                                mainHandler.post { result.success(info) }
                            } catch (e: Throwable) {
                                mainHandler.post {
                                    result.error("KIWIX_ERROR", e.message ?: "Kiwix server error", null)
                                }
                            }
                        }
                    }

                    "stopZimServer" -> {
                        kiwixServerManager.stop()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            } catch (e: Throwable) {
                result.error("KIWIX_ERROR", e.message ?: "Kiwix server error", null)
            }
        }

        val telemetry = telemetryManager ?: DeviceTelemetryManager(applicationContext).also {
            telemetryManager = it
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TELEMETRY_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getTelemetry" -> {
                    telemetryExecutor.execute {
                        try {
                            val data = telemetry.getTelemetry()
                            mainHandler.post { result.success(data) }
                        } catch (e: Throwable) {
                            mainHandler.post {
                                result.error("TELEMETRY_ERROR", e.message ?: "Telemetry error", null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CONNECTIVITY_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                telemetry.setConnectivityListener { online ->
                    events?.success(online)
                }
            }

            override fun onCancel(arguments: Any?) {
                telemetry.setConnectivityListener(null)
            }
        })
    }

    override fun onDestroy() {
        telemetryManager?.dispose()
        telemetryExecutor.shutdownNow()
        kiwixServerManager.stop()
        super.onDestroy()
    }
}
