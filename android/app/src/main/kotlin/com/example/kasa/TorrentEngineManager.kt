package com.example.kasa

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import org.libtorrent4j.AddTorrentParams
import org.libtorrent4j.SessionHandle
import org.libtorrent4j.SessionManager
import org.libtorrent4j.SessionParams
import org.libtorrent4j.SettingsPack
import org.libtorrent4j.Sha1Hash
import org.libtorrent4j.StorageMode
import org.libtorrent4j.TorrentInfo
import org.libtorrent4j.swig.settings_pack
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * KASA için hafif, seeding-kapalı Android `libtorrent4j` indirme motoru.
 * - WebSeed + P2P için optimize (`connectionsLimit = 200`, `max_out_request_queue = 500`).
 * - Büyük ZIM dosyaları için `StorageMode.STORAGE_MODE_SPARSE`.
 * - `TorrentForegroundService` yaşam döngüsüne bağlı çalışır.
 */
class TorrentEngineManager(
    private val onActiveTasksChanged: ((activeCount: Int, summaryText: String?) -> Unit)? = null
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val lifecycleExecutor = Executors.newSingleThreadExecutor()
    private val session = SessionManager()
    private val activeTasks = ConcurrentHashMap<String, ActiveTorrentTask>()

    @Volatile
    private var isStarted = false

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    private var scheduler: ScheduledExecutorService? = null

    private data class ActiveTorrentTask(
        val id: String,
        val infoHash: Sha1Hash,
        val saveDir: File,
        val primaryFileName: String,
        val totalBytes: Long,
        val torrentFile: File,
        @Volatile var isPaused: Boolean = false
    )

    fun setEventSink(sink: EventChannel.EventSink?) {
        eventSink = sink
    }

    fun activeCount(): Int = activeTasks.size

    @Synchronized
    private fun ensureStarted() {
        if (isStarted) return

        val settings = SettingsPack().apply {
            downloadRateLimit(0) // sınırsız indirme
            uploadRateLimit(0) // ACK/request boğulmasını önler (bitince zaten oturumdan silinir)
            connectionsLimit(200)
            activeDownloads(3)
            activeSeeds(0)
            setInteger(settings_pack.int_types.max_out_request_queue.swigValue(), 500)
            setInteger(settings_pack.int_types.aio_threads.swigValue(), 4)
            setInteger(settings_pack.int_types.max_http_recv_buffer_size.swigValue(), 4 * 1024 * 1024)
            setInteger(settings_pack.int_types.urlseed_wait_retry.swigValue(), 5)
            setInteger(settings_pack.int_types.urlseed_pipeline_size.swigValue(), 10)
            setInteger(settings_pack.int_types.urlseed_max_request_bytes.swigValue(), 4 * 1024 * 1024)
            setBoolean(settings_pack.bool_types.rate_limit_ip_overhead.swigValue(), false)
            setBoolean(settings_pack.bool_types.ssrf_mitigation.swigValue(), false)
            setBoolean(settings_pack.bool_types.allow_multiple_connections_per_ip.swigValue(), true)
            setBoolean(settings_pack.bool_types.validate_https_trackers.swigValue(), false)
            setBoolean(settings_pack.bool_types.enable_dht.swigValue(), true)
            setBoolean(settings_pack.bool_types.enable_lsd.swigValue(), true)
            setBoolean(settings_pack.bool_types.enable_upnp.swigValue(), true)
            setBoolean(settings_pack.bool_types.enable_natpmp.swigValue(), true)
            setString(
                settings_pack.string_types.user_agent.swigValue(),
                "qBittorrent/4.6.5"
            )
            setString(
                settings_pack.string_types.dht_bootstrap_nodes.swigValue(),
                "router.bittorrent.com:6881,dht.transmissionbt.com:6881,router.utorrent.com:6881,dht.aelitis.com:6881"
            )
        }

        session.start(SessionParams(settings))
        isStarted = true

        scheduler = Executors.newSingleThreadScheduledExecutor().also { exec ->
            exec.scheduleAtFixedRate({ pollProgress() }, 500, 500, TimeUnit.MILLISECONDS)
        }
    }

    fun startTorrent(
        id: String,
        torrentFilePath: String,
        saveDirPath: String,
        extraUrlSeeds: List<String> = emptyList()
    ): Map<String, Any> {
        ensureStarted()

        val torrentFile = File(torrentFilePath)
        if (!torrentFile.exists()) {
            throw IllegalArgumentException("Torrent dosyası bulunamadı: $torrentFilePath")
        }

        val saveDir = File(saveDirPath)
        if (!saveDir.exists()) {
            saveDir.mkdirs()
        }

        val info = TorrentInfo(torrentFile)
        val existingHandle = session.find(info.infoHash())
        if (existingHandle != null && existingHandle.isValid) {
            existingHandle.resume()
        } else {
            // Büyük ZIM dosyalarında ön-tahsis kilitlenmesini önlemek için SPARSE depolama modu
            // ve .meta4'ten çözümlenen doğrudan hızlı mirror WebSeed'lerinin eklenmesi.
            val addParams = AddTorrentParams().apply {
                setTorrentInfo(info)
                setSavePath(saveDir.absolutePath)
                setStorageMode(StorageMode.STORAGE_MODE_SPARSE)
                if (extraUrlSeeds.isNotEmpty()) {
                    setUrlSeeds(extraUrlSeeds)
                }
            }
            session.swig().async_add_torrent(addParams.swig())
        }

        val primaryName = if (info.numFiles() > 0) info.files().filePath(0) else info.name()
        val task = ActiveTorrentTask(
            id = id,
            infoHash = info.infoHash(),
            saveDir = saveDir,
            primaryFileName = primaryName,
            totalBytes = info.totalSize(),
            torrentFile = torrentFile,
            isPaused = false
        )
        activeTasks[id] = task
        notifyActiveChanged(primaryName)

        return mapOf(
            "id" to id,
            "totalBytes" to info.totalSize(),
            "fileName" to primaryName
        )
    }

    fun pauseTorrent(id: String) {
        val task = activeTasks[id] ?: return
        task.isPaused = true
        val handle = session.find(task.infoHash)
        if (handle != null && handle.isValid) {
            handle.pause()
        }
        emitEvent(
            mapOf(
                "id" to id,
                "status" to "paused",
                "downloadedBytes" to (handle?.status()?.totalDone() ?: 0L),
                "totalBytes" to task.totalBytes,
                "bytesPerSecond" to 0.0,
                "peers" to 0
            )
        )
    }

    fun resumeTorrent(id: String) {
        val task = activeTasks[id] ?: return
        task.isPaused = false
        val handle = session.find(task.infoHash)
        if (handle != null && handle.isValid) {
            handle.resume()
        }
    }

    fun cancelTorrent(id: String) {
        val task = activeTasks.remove(id) ?: return
        val handle = session.find(task.infoHash)
        if (handle != null && handle.isValid) {
            session.remove(handle, SessionHandle.DELETE_FILES)
        }
        if (task.torrentFile.exists()) {
            task.torrentFile.delete()
        }
        emitEvent(
            mapOf(
                "id" to id,
                "status" to "cancelled"
            )
        )
        notifyActiveChanged(null)
    }

    private fun pollProgress() {
        if (!isStarted || activeTasks.isEmpty()) return

        for ((id, task) in activeTasks.entries.toList()) {
            val handle = session.find(task.infoHash) ?: continue
            if (!handle.isValid) continue

            val status = handle.status()
            val doneBytes = status.totalDone()
            val totalBytes = if (status.totalWanted() > 0) status.totalWanted() else task.totalBytes
            val speed = status.downloadPayloadRate().toDouble()
            val peers = status.numPeers()

            if (status.isFinished || status.isSeeding || (totalBytes > 0 && doneBytes >= totalBytes)) {
                // İndirme tamamlandı: seeding yapmadan oturumdan çıkar, dosyayı koru.
                activeTasks.remove(id)
                session.remove(handle)
                if (task.torrentFile.exists()) {
                    task.torrentFile.delete()
                }
                val finalFile = File(task.saveDir, task.primaryFileName)
                emitEvent(
                    mapOf(
                        "id" to id,
                        "status" to "completed",
                        "downloadedBytes" to totalBytes,
                        "totalBytes" to totalBytes,
                        "bytesPerSecond" to 0.0,
                        "peers" to peers,
                        "localPath" to finalFile.absolutePath
                    )
                )
                notifyActiveChanged(null)
            } else if (!task.isPaused) {
                emitEvent(
                    mapOf(
                        "id" to id,
                        "status" to "downloading",
                        "downloadedBytes" to doneBytes,
                        "totalBytes" to totalBytes,
                        "bytesPerSecond" to speed,
                        "peers" to peers
                    )
                )
            }
        }
    }

    private fun notifyActiveChanged(summary: String?) {
        val cb = onActiveTasksChanged ?: return
        val count = activeTasks.size
        mainHandler.post { cb(count, summary) }
    }

    private fun emitEvent(payload: Map<String, Any>) {
        val sink = eventSink ?: return
        mainHandler.post {
            sink.success(payload)
        }
    }

    fun shutdownAsync() {
        scheduler?.shutdownNow()
        scheduler = null
        activeTasks.clear()
        lifecycleExecutor.execute {
            shutdown()
        }
    }

    @Synchronized
    fun shutdown() {
        scheduler?.shutdownNow()
        scheduler = null
        activeTasks.clear()
        if (isStarted) {
            try {
                session.stop()
            } catch (_: Throwable) {
                // Oturum kapanış hatalarını yut.
            } finally {
                isStarted = false
            }
        }
    }
}
