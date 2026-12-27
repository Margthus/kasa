package com.example.kasa

import android.content.Context
import org.kiwix.libkiwix.Book
import org.kiwix.libkiwix.JNIKiwix
import org.kiwix.libkiwix.Library
import org.kiwix.libkiwix.Server
import org.kiwix.libzim.Archive
import java.io.File
import java.net.ServerSocket

/**
 * Resmi C++ `libkiwix` (v2.7.0) yerel HTTP sunucusu yöneticisi.
 * Seçilen `.zim` arşivini yalnızca `127.0.0.1` üzerinde açar;
 * tam madde okuma, gömülü görseller ve dahili Kiwix arama çubuğunu sunar.
 */
class KiwixServerManager {
    private var jniKiwix: JNIKiwix? = null
    private var server: Server? = null
    private var library: Library? = null
    private var archive: Archive? = null

    @Synchronized
    fun startForZim(context: Context, zimFilePath: String): Map<String, Any> {
        stop()

        if (jniKiwix == null) {
            jniKiwix = JNIKiwix(context.applicationContext)
        }

        val file = File(zimFilePath)
        if (!file.exists()) {
            throw IllegalArgumentException("ZIM dosyası bulunamadı: $zimFilePath")
        }

        val freePort = ServerSocket(0).use { it.localPort }
        val zimArchive = Archive(file.absolutePath)
        val book = Book().apply { update(zimArchive) }
        val lib = Library().apply { addBook(book) }

        val kiwixServer = Server(lib).apply {
            setAddress("127.0.0.1")
            setPort(freePort)
            setNbThreads(2)
            setTaskbar(true, false) // Dahili Kiwix arama ve gezinme çubuğu
            setBlockExternalLinks(true) // Tamamen çevrimdışı güvenli mod
        }

        val started = kiwixServer.start()
        if (!started) {
            throw IllegalStateException("libkiwix yerel sunucusu başlatılamadı.")
        }

        archive = zimArchive
        library = lib
        server = kiwixServer

        val slug = file.nameWithoutExtension
        val contentUrl = "http://127.0.0.1:$freePort/content/$slug/"
        val rootUrl = "http://127.0.0.1:$freePort/"

        return mapOf(
            "url" to contentUrl,
            "rootUrl" to rootUrl,
            "port" to freePort,
            "title" to (book.title ?: slug)
        )
    }

    @Synchronized
    fun stop() {
        try {
            server?.stop()
        } catch (_: Exception) {
        } finally {
            server = null
            library = null
            archive = null
        }
    }
}
