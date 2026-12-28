package com.example.kasa

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Büyük ZIM paketleri inerken Android'in işlemi arka planda öldürmesini engelleyen
 * ForegroundService (`dataSync`). `TorrentEngineManager` yaşam döngüsünü tutar.
 */
class TorrentForegroundService : Service() {
    companion object {
        private const val CHANNEL_ID = "kasa_downloads_channel"
        private const val NOTIFICATION_ID = 4201

        @Volatile
        private var instance: TorrentForegroundService? = null

        val engine: TorrentEngineManager by lazy {
            TorrentEngineManager { activeCount, summary ->
                val svc = instance ?: return@TorrentEngineManager
                if (activeCount <= 0) {
                    svc.stopForegroundAndSelf()
                } else {
                    svc.updateNotification(
                        if (summary != null) "İndiriliyor: $summary" else "$activeCount paket indiriliyor..."
                    )
                }
            }
        }

        fun ensureRunning(context: Context) {
            val intent = Intent(context, TorrentForegroundService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = buildNotification("KASA çevrimdışı paket indiriliyor...")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "KASA İndirmeleri",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Çevrimdışı bilgi arşivi ve paket indirmeleri"
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(contentText: String): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("KASA Kaynaklar")
            .setContentText(contentText)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .build()
    }

    fun updateNotification(contentText: String) {
        val nm = getSystemService(NotificationManager::class.java)
        nm?.notify(NOTIFICATION_ID, buildNotification(contentText))
    }

    fun stopForegroundAndSelf() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        if (engine.activeCount() == 0) {
            engine.shutdownAsync()
        }
        instance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
