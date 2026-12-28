package com.example.kasa

import android.content.Context
import org.kiwix.libkiwix.Book
import org.kiwix.libkiwix.JNIKiwix
import org.kiwix.libkiwix.Library
import org.kiwix.libkiwix.Server
import org.kiwix.libzim.Archive
import org.kiwix.libzim.Entry
import org.kiwix.libzim.Query
import org.kiwix.libzim.Searcher
import org.kiwix.libzim.SuggestionSearcher
import java.io.File
import java.net.HttpURLConnection
import java.net.ServerSocket
import java.net.URL
import java.nio.charset.StandardCharsets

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

        val rootUrl = "http://127.0.0.1:$freePort/"
        val candidates = listOfNotNull(
            book.id?.takeIf { it.isNotBlank() }?.let { "http://127.0.0.1:$freePort/content/$it/" },
            book.name?.takeIf { it.isNotBlank() }?.let { "http://127.0.0.1:$freePort/content/$it/" },
            "http://127.0.0.1:$freePort/content/${file.nameWithoutExtension}/"
        )
        val contentUrl = candidates.firstOrNull { isLocalUrlReachable(it) } ?: rootUrl

        return mapOf(
            "url" to contentUrl,
            "rootUrl" to rootUrl,
            "port" to freePort,
            "title" to (book.title ?: file.nameWithoutExtension)
        )
    }

    private fun isLocalUrlReachable(urlStr: String): Boolean {
        return try {
            val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                instanceFollowRedirects = true
                connectTimeout = 500
                readTimeout = 500
            }
            val code = conn.responseCode
            conn.disconnect()
            code in 200..399
        } catch (_: Exception) {
            false
        }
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

    /**
     * Kurulu `.zim` arşivlerinin içinde doğrudan C++ `libzim` ile tam metin,
     * başlık ve gömülü PDF araması yapar.
     */
    fun searchZims(
        context: Context,
        zimPaths: List<String>,
        queries: List<String>,
        maxResults: Int = 3,
    ): List<Map<String, Any>> {
        if (zimPaths.isEmpty() || queries.isEmpty()) return emptyList()

        if (jniKiwix == null) {
            jniKiwix = JNIKiwix(context.applicationContext)
        }

        val cleanedQueries = queries
            .map { it.trim() }
            .filter { it.length >= 2 }
            .distinct()
        if (cleanedQueries.isEmpty()) return emptyList()

        val results = mutableListOf<Map<String, Any>>()
        val seenKeys = HashSet<String>()
        val cacheDir = File(context.cacheDir, "kasa_rag_pdfs").apply { mkdirs() }

        for (zimPath in zimPaths) {
            if (results.size >= maxResults) break
            val file = File(zimPath)
            if (!file.exists() || !file.isFile) continue

            var localArchive: Archive? = null
            try {
                localArchive = Archive(file.absolutePath)
                val zimTitle = try {
                    localArchive.getMetadata("Title").takeIf { it.isNotBlank() }
                } catch (_: Throwable) {
                    null
                } ?: file.nameWithoutExtension.replace('_', ' ')

                var foundInThisZim = 0

                // 1) Xapian Tam Metin Arama (hem HTML hem indekslenmiş PDF'leri bulur)
                if (localArchive.hasFulltextIndex()) {
                    for (q in cleanedQueries) {
                        if (results.size >= maxResults || foundInThisZim >= 2) break
                        var searcher: Searcher? = null
                        var queryObj: Query? = null
                        var search: org.kiwix.libzim.Search? = null
                        var iter: org.kiwix.libzim.SearchIterator? = null
                        try {
                            searcher = Searcher(localArchive)
                            queryObj = Query(q)
                            search = searcher.search(queryObj)
                            iter = search.getResults(0, 4)
                            while (iter.hasNext() && results.size < maxResults && foundInThisZim < 2) {
                                val snippet = try { iter.getSnippet() } catch (_: Throwable) { "" }
                                val entry = iter.next()
                                val key = "${file.name}::${entry.getPath()}"
                                if (!seenKeys.add(key)) continue
                                val hit = buildRagHit(
                                    zimFile = file,
                                    zimTitle = zimTitle,
                                    entry = entry,
                                    rawSnippet = snippet,
                                    cacheDir = cacheDir,
                                )
                                if (hit != null) {
                                    results.add(hit)
                                    foundInThisZim++
                                }
                            }
                        } catch (_: Throwable) {
                        } finally {
                            try { iter?.dispose() } catch (_: Throwable) {}
                            try { search?.dispose() } catch (_: Throwable) {}
                            try { queryObj?.dispose() } catch (_: Throwable) {}
                            try { searcher?.dispose() } catch (_: Throwable) {}
                        }
                    }
                }

                // 2) Başlık / Öneri Araması (PDF listeli ZIM'lerde çok etkilidir)
                if (foundInThisZim == 0 && localArchive.hasTitleIndex()) {
                    for (q in cleanedQueries) {
                        if (results.size >= maxResults || foundInThisZim >= 2) break
                        var sugSearcher: SuggestionSearcher? = null
                        var sugSearch: org.kiwix.libzim.SuggestionSearch? = null
                        var sugIter: org.kiwix.libzim.SuggestionIterator? = null
                        try {
                            sugSearcher = SuggestionSearcher(localArchive)
                            sugSearch = sugSearcher.suggest(q)
                            sugIter = sugSearch.getResults(0, 4)
                            while (sugIter.hasNext() && results.size < maxResults && foundInThisZim < 2) {
                                val sugItem = sugIter.next()
                                val entryPath = sugItem.getPath()
                                val key = "${file.name}::$entryPath"
                                if (!seenKeys.add(key)) continue
                                val entry = try {
                                    localArchive.getEntryByPath(entryPath)
                                } catch (_: Throwable) {
                                    null
                                } ?: continue
                                val hit = buildRagHit(
                                    zimFile = file,
                                    zimTitle = zimTitle,
                                    entry = entry,
                                    rawSnippet = if (sugItem.hasSnippet()) sugItem.getSnippet() else "",
                                    cacheDir = cacheDir,
                                )
                                if (hit != null) {
                                    results.add(hit)
                                    foundInThisZim++
                                }
                            }
                        } catch (_: Throwable) {
                        } finally {
                            try { sugIter?.dispose() } catch (_: Throwable) {}
                            try { sugSearch?.dispose() } catch (_: Throwable) {}
                            try { sugSearcher?.dispose() } catch (_: Throwable) {}
                        }
                    }
                }

                // 3) Nautilus ZIM (PDF listeli arşivler) ve indekssiz ZIM'ler için
                // hem başlık hem dosya yolu (`files/*.pdf`) taraması
                if (foundInThisZim == 0 && localArchive.getEntryCount() <= 8000) {
                    val tokens = cleanedQueries
                        .flatMap { it.lowercase().split(Regex("\\s+")) }
                        .filter { it.length >= 3 }
                        .distinct()
                    if (tokens.isNotEmpty()) {
                        var pathIter: org.kiwix.libzim.EntryIterator? = null
                        try {
                            pathIter = localArchive.iterByPath()
                            var scanned = 0
                            while (pathIter.hasNext() && scanned < 6000 && results.size < maxResults && foundInThisZim < 2) {
                                scanned++
                                val entry = pathIter.next()
                                val t = entry.getTitle()
                                val p = entry.getPath()
                                val hay = "$t $p".lowercase()
                                if (tokens.any { hay.contains(it) }) {
                                    val key = "${file.name}::$p"
                                    if (!seenKeys.add(key)) continue
                                    val hit = buildRagHit(
                                        zimFile = file,
                                        zimTitle = zimTitle,
                                        entry = entry,
                                        rawSnippet = "",
                                        cacheDir = cacheDir,
                                    )
                                    if (hit != null) {
                                        results.add(hit)
                                        foundInThisZim++
                                    }
                                }
                            }
                        } catch (_: Throwable) {
                        } finally {
                            try { pathIter?.dispose() } catch (_: Throwable) {}
                        }
                    }
                }
            } catch (_: Throwable) {
            } finally {
                try { localArchive?.dispose() } catch (_: Throwable) {}
            }
        }

        return results
    }

    private fun buildRagHit(
        zimFile: File,
        zimTitle: String,
        entry: Entry,
        rawSnippet: String,
        cacheDir: File,
    ): Map<String, Any>? {
        return try {
            val item = entry.getItem(true)
            val mime = item.getMimetype().lowercase()
            val title = item.getTitle().ifBlank { entry.getTitle() }.ifBlank { item.getPath() }
            val cleanSnippet = stripHtml(rawSnippet)

            when {
                mime.contains("text/html") || mime.contains("text/plain") -> {
                    val blob = item.getData()
                    val bytes = try {
                        blob.getData()
                    } finally {
                        try { blob.dispose() } catch (_: Throwable) {}
                    }
                    val maxBytes = minOf(bytes.size, 32 * 1024)
                    val rawText = String(bytes, 0, maxBytes, StandardCharsets.UTF_8)
                    val plainText = stripHtml(rawText).take(1400)
                    val excerpt = plainText.ifBlank { cleanSnippet }
                    if (excerpt.isBlank()) return null

                    mapOf(
                        "zimTitle" to zimTitle,
                        "title" to title,
                        "path" to item.getPath(),
                        "mimetype" to mime,
                        "excerpt" to excerpt,
                        "pdfTempPath" to "",
                    )
                }

                mime.contains("application/pdf") -> {
                    // Gömülü PDF'i geçici önbelleğe çıkar (Flutter pdfrx ile metin çıkaracak)
                    var pdfTempPath = ""
                    if (item.getSize() in 1..(20 * 1024 * 1024)) {
                        val blob = item.getData()
                        val bytes = try {
                            blob.getData()
                        } finally {
                            try { blob.dispose() } catch (_: Throwable) {}
                        }
                        val safeName = "${zimFile.nameWithoutExtension}_${item.getPath().hashCode()}.pdf"
                        val outFile = File(cacheDir, safeName)
                        outFile.writeBytes(bytes)
                        pdfTempPath = outFile.absolutePath
                    }
                    val cleanTitle = title
                        .substringAfterLast('/')
                        .removeSuffix(".pdf")
                        .replace('_', ' ')
                        .replace('-', ' ')
                        .trim()
                        .ifBlank { title }
                    mapOf(
                        "zimTitle" to zimTitle,
                        "title" to cleanTitle,
                        "path" to item.getPath(),
                        "mimetype" to mime,
                        "excerpt" to cleanSnippet,
                        "pdfTempPath" to pdfTempPath,
                    )
                }

                else -> null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun stripHtml(input: String): String {
        if (input.isBlank()) return ""
        return input
            .replace(Regex("<script[^>]*>[\\s\\S]*?</script>", RegexOption.IGNORE_CASE), " ")
            .replace(Regex("<style[^>]*>[\\s\\S]*?</style>", RegexOption.IGNORE_CASE), " ")
            .replace(Regex("<[^>]+>"), " ")
            .replace("&nbsp;", " ")
            .replace("&amp;", "&")
            .replace("&lt;", "<")
            .replace("&gt;", ">")
            .replace("&quot;", "\"")
            .replace(Regex("\\s+"), " ")
            .trim()
    }
}
