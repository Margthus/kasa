package com.example.kasa

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val TORRENT_METHOD_CHANNEL = "com.example.kasa/torrent"
        private const val TORRENT_EVENT_CHANNEL = "com.example.kasa/torrent_events"
    }

    private val torrentEngine = TorrentEngineManager()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TORRENT_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                torrentEngine.setEventSink(events)
            }

            override fun onCancel(arguments: Any?) {
                torrentEngine.setEventSink(null)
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

                        val meta = torrentEngine.startTorrent(id, torrentPath, saveDir)
                        result.success(meta)
                    }

                    "pauseTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        torrentEngine.pauseTorrent(id)
                        result.success(true)
                    }

                    "resumeTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        torrentEngine.resumeTorrent(id)
                        result.success(true)
                    }

                    "cancelTorrent" -> {
                        val id = call.argument<String>("id")
                            ?: return@setMethodCallHandler result.error("ARG", "Missing id", null)
                        torrentEngine.cancelTorrent(id)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("TORRENT_ERROR", e.message ?: "Torrent engine error", null)
            }
        }
    }

    override fun onDestroy() {
        torrentEngine.shutdown()
        super.onDestroy()
    }
}
