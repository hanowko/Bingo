package com.example.bingo

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.Executors
import javax.net.ssl.HttpsURLConnection

class BingoUpdateProvider : FileProvider()

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var generation = 0
    private var verified: File? = null
    private val directory get() = File(cacheDir, "bingo-updates")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bingo/telegram").setMethodCallHandler { call, result ->
            if (call.method != "openBot") {
                result.notImplemented()
            } else {
                // A fixed public bot link, with no account or verification data.
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("tg://resolve?domain=BingoAuthBot")))
                    result.success(true)
                } catch (_: android.content.ActivityNotFoundException) {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://t.me/BingoAuthBot")))
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                } catch (_: SecurityException) {
                    result.success(false)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bingo/share").setMethodCallHandler { call, result ->
            val text = call.arguments as? String
            if (call.method != "text" || text.isNullOrBlank() || text.length > 20000) {
                result.notImplemented()
            } else {
                try {
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                    }
                    startActivity(Intent.createChooser(send, null))
                    result.success(null)
                } catch (_: Exception) {
                    result.error("SHARE_FAILED", null, null)
                }
            }
        }
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bingo/updates")
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "download" -> {
                        val build = requireNotNull(call.argument<Int>("build"))
                        val url = URL(requireNotNull(call.argument<String>("url")))
                        val size = requireNotNull(call.argument<Number>("size")).toLong()
                        val digest = requireNotNull(call.argument<String>("digest"))
                        require(size in 1..536870912L && digest.matches(Regex("[a-f0-9]{64}")))
                        require(url.host == "github.com" && url.path.startsWith("/hanowko/Bingo/releases/download/"))
                        verified = null
                        val job = ++generation
                        worker.execute {
                            try {
                                val apk = fetch(url, size, digest, build, job) { bytes ->
                                    runOnUiThread {
                                        if (generation == job) channel.invokeMethod("progress", bytes)
                                    }
                                }
                                runOnUiThread {
                                    if (generation == job) verified = apk
                                    if (!isDestroyed) result.success(generation == job)
                                }
                            } catch (_: Exception) {
                                runOnUiThread {
                                    if (!isDestroyed) result.error("DOWNLOAD", "APK unavailable", null)
                                }
                            }
                        }
                    }
                    "cancel" -> {
                        generation++
                        verified = null
                        result.success(null)
                    }
                    "install" -> {
                        val file = verified
                        if (file == null || !file.isFile) {
                            result.success("missing")
                        } else if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
                            if (call.argument<Boolean>("settings") == true) {
                                startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                            }
                            result.success("permission")
                        } else {
                            val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
                            startActivity(Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            })
                            result.success("opened")
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("UPDATE", "Android could not open this update", null)
            }
        }
    }

    private fun fetch(initial: URL, size: Long, digest: String, build: Int, job: Int, progress: (Long) -> Unit): File {
        val dir = directory
        check(dir.isDirectory || dir.mkdirs())
        val target = File(dir, "$build.apk")
        dir.listFiles()?.filter { it != target && it.extension == "apk" }?.forEach { it.delete() }
        if (target.length() == size && valid(target, digest, build)) {
            progress(size)
            return target
        }
        val part = File.createTempFile("update", ".apk", dir)
        try {
            var url = initial
            repeat(6) {
                check(generation == job)
                require(url.protocol == "https" && url.userInfo == null && url.port in listOf(-1,443))
                require(url.host == "github.com" || url.host.endsWith(".githubusercontent.com"))
                val connection = url.openConnection() as HttpsURLConnection
                try {
                    connection.instanceFollowRedirects = false
                    connection.connectTimeout = 15000
                    connection.readTimeout = 30000
                    connection.setRequestProperty("Accept-Encoding", "identity")
                    when (connection.responseCode) {
                        301,302,303,307,308 -> {
                            url = URL(url, requireNotNull(connection.getHeaderField("Location")))
                            return@repeat
                        }
                        200 -> Unit
                        else -> error("HTTP download failed")
                    }
                    var total = 0L
                    var reported = 0L
                    connection.inputStream.use { input ->
                        part.outputStream().buffered().use { out ->
                            val buffer = ByteArray(65536)
                            while (true) {
                                check(generation == job)
                                val n = input.read(buffer)
                                if (n < 0) break
                                total += n
                                check(total <= size)
                                out.write(buffer,0,n)
                                if (total - reported >= 262144 || total == size) {
                                    progress(total)
                                    reported = total
                                }
                            }
                        }
                    }
                    check(total == size && valid(part, digest, build) && generation == job)
                    check(part.renameTo(target))
                    return target
                } finally {
                    connection.disconnect()
                }
            }
            error("Too many redirects")
        } finally {
            part.delete()
        }
    }

    @Suppress("DEPRECATION")
    private fun valid(file: File, expected: String, build: Int): Boolean {
        val hash = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val bytes = ByteArray(65536)
            while (true) {
                val n = input.read(bytes)
                if (n < 0) break
                hash.update(bytes, 0, n)
            }
        }
        if (hash.digest().joinToString("") { "%02x".format(it) } != expected) return false
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val update = packageManager.getPackageArchiveInfo(file.absolutePath, flags) ?: return false
        val current = packageManager.getPackageInfo(packageName, flags)
        fun signers(info: PackageInfo) = if (Build.VERSION.SDK_INT >= 28)
            info.signingInfo?.apkContentsSigners?.toSet() else info.signatures?.toSet()
        val installed = signers(current)
        return update.packageName == packageName && update.versionCode == build && build > current.versionCode &&
            !installed.isNullOrEmpty() && installed == signers(update)
    }

    override fun onDestroy() {
        generation++
        worker.shutdownNow()
        super.onDestroy()
    }
}
