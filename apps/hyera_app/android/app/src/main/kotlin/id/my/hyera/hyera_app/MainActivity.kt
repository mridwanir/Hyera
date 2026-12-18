package id.my.hyera.hyera_app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

/**
 * Menerima menu Bagikan Android (SEND / SEND_MULTIPLE), awal dan onNewIntent,
 * lalu meneruskannya ke Dart lewat SATU MethodChannel. Kotlin sengaja kecil:
 * tidak mempercayai nama atau MIME pengirim (Dart mengendus isi), tidak
 * meminta izin penyimpanan, dan tidak pernah mengirim apa pun sendiri.
 *
 * - Dart -> Kotlin `takePending`: isi yang tiba sebelum Dart siap.
 * - Kotlin -> Dart `shared`: isi yang tiba sesudahnya (onNewIntent).
 *
 * Isi: {text: String?, files: [{path, name, size}], tooLarge: [name], skipped: Int}
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val pending = ArrayList<Map<String, Any?>>()
    private var dartReady = false
    private val io = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        ch.setMethodCallHandler { call, result ->
            if (call.method == "takePending") {
                dartReady = true
                result.success(ArrayList(pending))
                pending.clear()
            } else if (call.method == "openAppSettings") {
                result.success(openAppSettings())
            } else {
                result.notImplemented()
            }
        }
        channel = ch
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (isShare(intent) && !fromHistory) {
            handle(intent)
        } else {
            // Peluncuran biasa: salinan bagikan yang tertinggal dibuang.
            io.execute { File(cacheDir, DIR).deleteRecursively() }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isShare(intent)) handle(intent)
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }

    /**
     * app-v0.3.2 V2: halaman izin App di Pengaturan HP (mikrofon ditolak
     * permanen). Tanpa izin manifest baru; `false` bila gagal dan Dart
     * menampilkan jalur manual.
     */
    private fun openAppSettings(): Boolean = try {
        val i = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            .setData(Uri.parse("package:$packageName"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(i)
        true
    } catch (e: Exception) {
        false
    }

    private fun isShare(i: Intent?): Boolean =
        i?.action == Intent.ACTION_SEND || i?.action == Intent.ACTION_SEND_MULTIPLE

    private fun handle(intent: Intent) {
        // Isi intent dibaca sekarang; penyalinan berkas di thread lain.
        val isText = intent.type?.startsWith("text/plain") == true
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.take(MAX_TEXT)
        val uris = if (isText) emptyList() else streamUris(intent)
        io.execute {
            val payload = copyAll(text, uris)
            runOnUiThread {
                val ch = channel
                if (dartReady && ch != null) ch.invokeMethod("shared", payload) else pending.add(payload)
            }
        }
        // Agar peluncuran ulang dari riwayat tidak memutar isi yang sama.
        intent.action = Intent.ACTION_MAIN
    }

    @Suppress("DEPRECATION")
    private fun streamUris(intent: Intent): List<Uri> {
        val list = ArrayList<Uri>()
        if (intent.action == Intent.ACTION_SEND_MULTIPLE) {
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.let { list.addAll(it) }
        } else {
            (intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))?.let { list.add(it) }
        }
        return list.filter { it.scheme == "content" }
    }

    private fun copyAll(text: String?, uris: List<Uri>): Map<String, Any?> {
        val files = ArrayList<Map<String, Any?>>()
        val tooLarge = ArrayList<String>()
        var skipped = 0
        val root = File(cacheDir, DIR).apply { mkdirs() }
        uris.forEachIndexed { index, uri ->
            if (index >= MAX_FILES) {
                skipped++
                return@forEachIndexed
            }
            val name = displayName(uri)
            // Nama di disk bukan nama pengirim: tidak ada jalur dari luar.
            val dir = File(root, "${System.nanoTime()}-$index").apply { mkdirs() }
            val dest = File(dir, "f")
            when (val size = streamCopy(uri, dest)) {
                -2L -> {
                    tooLarge.add(name)
                    dir.deleteRecursively()
                }
                -1L -> {
                    skipped++
                    dir.deleteRecursively()
                }
                else -> files.add(mapOf("path" to dest.absolutePath, "name" to name, "size" to size))
            }
        }
        return mapOf("text" to text, "files" to files, "tooLarge" to tooLarge, "skipped" to skipped)
    }

    private fun displayName(uri: Uri): String = try {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst() && !it.isNull(0)) it.getString(0) else null
        }?.take(255) ?: "berkas"
    } catch (e: Exception) {
        "berkas"
    }

    /** Salin streaming; berhenti dan buang bila lewat batas. -2 = terlalu besar, -1 = gagal. */
    private fun streamCopy(uri: Uri, dest: File): Long {
        return try {
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(dest).use { out ->
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        total += n
                        if (total > MAX_BYTES) {
                            dest.delete()
                            return -2L
                        }
                        out.write(buf, 0, n)
                    }
                    total
                }
            } ?: -1L
        } catch (e: Exception) {
            dest.delete()
            -1L
        }
    }

    companion object {
        const val CHANNEL = "id.my.hyera/share"
        const val DIR = "hyera_share"
        const val MAX_BYTES = 20L * 1024 * 1024
        const val MAX_FILES = 10
        const val MAX_TEXT = 20000
    }
}
