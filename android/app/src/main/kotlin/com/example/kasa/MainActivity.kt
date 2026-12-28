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
        private const val EMERGENCY_TOOLS_CHANNEL = "com.example.kasa/emergency_tools"
        private const val COMPASS_EVENT_CHANNEL = "com.example.kasa/compass"
    }

    private val kiwixServerManager = KiwixServerManager()
    private val kiwixExecutor = Executors.newSingleThreadExecutor()
    private val telemetryExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var telemetryManager: DeviceTelemetryManager? = null
    private var emergencyToolsManager: EmergencyToolsManager? = null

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

                    "searchZims" -> {
                        val zimPaths = call.argument<List<String>>("zimPaths") ?: emptyList()
                        val queries = call.argument<List<String>>("queries") ?: emptyList()
                        val maxResults = call.argument<Int>("maxResults") ?: 3
                        kiwixExecutor.execute {
                            try {
                                val hits = kiwixServerManager.searchZims(
                                    applicationContext,
                                    zimPaths,
                                    queries,
                                    maxResults,
                                )
                                mainHandler.post { result.success(hits) }
                            } catch (e: Throwable) {
                                mainHandler.post {
                                    result.error("KIWIX_SEARCH_ERROR", e.message ?: "ZIM search error", null)
                                }
                            }
                        }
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

        val emergencyTools = emergencyToolsManager ?: EmergencyToolsManager(applicationContext).also {
            emergencyToolsManager = it
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EMERGENCY_TOOLS_CHANNEL
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "hasTorch" -> result.success(emergencyTools.hasTorch())
                    "setTorch" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(emergencyTools.setTorch(enabled))
                    }
                    "setWhistle" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(emergencyTools.setWhistle(enabled))
                    }
                    "warmUpTts" -> {
                        emergencyTools.warmUpTts()
                        result.success(true)
                    }
                    "speak" -> {
                        val text = call.argument<String>("text")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing text", null)
                        val locale = call.argument<String>("locale") ?: "en-US"
                        result.success(emergencyTools.speak(text, locale))
                    }
                    "stopSpeaking" -> {
                        emergencyTools.stopSpeaking()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Throwable) {
                result.error("EMERGENCY_TOOL_ERROR", e.message ?: "Emergency tool error", null)
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            COMPASS_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                emergencyTools.startCompass(events)
            }

            override fun onCancel(arguments: Any?) {
                emergencyTools.stopCompass()
            }
        })
    }

    override fun onDestroy() {
        emergencyToolsManager?.dispose()
        telemetryManager?.dispose()
        telemetryExecutor.shutdownNow()
        kiwixServerManager.stop()
        super.onDestroy()
    }
}
