package com.example.aplikasilaporan

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.MediaScannerConnection
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// [MODIFIKASI] Handler native Android untuk notifikasi sistem bergaya WhatsApp (heads-up banner, suara sistem, getar, & tap ke detail laporan)
class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME_FLUTTER = "com.example.aplikasilaporan/native_notifications"
        private const val CHANNEL_FILE_EXPORT = "com.example.aplikasilaporan/file_export"
        private const val NOTIF_CHANNEL_ID = "lapor_permata_high_channel"
        private const val NOTIF_CHANNEL_TITLE = "Notifikasi Lapor Permata"
        private const val REQUEST_POST_NOTIFICATIONS = 4109
    }

    private var methodChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingLaporanId: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureNotificationChannel()
        val initialId = extractLaporanId(intent)
        if (!initialId.isNullOrEmpty()) {
            pendingLaporanId = initialId
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val tappedId = extractLaporanId(intent)
        if (!tappedId.isNullOrEmpty()) {
            val channel = methodChannel
            if (channel != null) {
                pendingLaporanId = null
                channel.invokeMethod("onNotificationTap", tappedId)
            } else {
                pendingLaporanId = tappedId
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannel()
        registerFileExportChannel(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME_FLUTTER)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "ensureChannel" -> {
                    ensureNotificationChannel()
                    result.success(true)
                }
                "isPermissionGranted" -> {
                    result.success(isNotificationPermissionGranted())
                }
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        if (isNotificationPermissionGranted()) {
                            result.success(true)
                        } else {
                            pendingPermissionResult?.success(false)
                            pendingPermissionResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQUEST_POST_NOTIFICATIONS
                            )
                        }
                    } else {
                        result.success(areNotificationsEnabledOnDevice())
                    }
                }
                "showNotification" -> {
                    val id = (call.argument<Number>("id")?.toInt())
                        ?: ((System.currentTimeMillis() and 0x7FFFFFFF).toInt())
                    val title = call.argument<String>("title") ?: "Lapor Permata"
                    val body = call.argument<String>("body") ?: ""
                    val idLaporan = call.argument<String>("id_laporan")
                    showSystemNotification(id = id, title = title, body = body, idLaporan = idLaporan)
                    result.success(true)
                }
                "playNotificationSound" -> {
                    playSystemAlertSound()
                    result.success(true)
                }
                "getInitialNotificationTap" -> {
                    val id = pendingLaporanId
                    pendingLaporanId = null
                    result.success(id)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            val callback = pendingPermissionResult
            pendingPermissionResult = null
            callback?.success(granted && areNotificationsEnabledOnDevice())
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun extractLaporanId(intent: Intent?): String? {
        val raw = intent?.getStringExtra("id_laporan")?.trim()
        if (!raw.isNullOrEmpty()) {
            intent?.removeExtra("id_laporan")
            return raw
        }
        return null
    }

    private fun notificationManager(): NotificationManager {
        return getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    }

    private fun areNotificationsEnabledOnDevice(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            notificationManager().areNotificationsEnabled()
        } else {
            true
        }
    }

    private fun isNotificationPermissionGranted(): Boolean {
        val runtimeGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        return runtimeGranted && areNotificationsEnabledOnDevice()
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = notificationManager()
        val existing = manager.getNotificationChannel(NOTIF_CHANNEL_ID)
        if (existing != null) return

        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audioAttributes = AudioAttributes.Builder()
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .build()

        val channel = NotificationChannel(
            NOTIF_CHANNEL_ID,
            NOTIF_CHANNEL_TITLE,
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Pemberitahuan laporan baru, tindak lanjut, approval, dan pengingat tenggat penyelesaian"
            enableLights(true)
            lightColor = 0xFF8C3DD8.toInt()
            enableVibration(true)
            vibrationPattern = longArrayOf(0L, 250L, 150L, 250L)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(true)
            setSound(soundUri, audioAttributes)
        }
        manager.createNotificationChannel(channel)
    }

    private fun showSystemNotification(
        id: Int,
        title: String,
        body: String,
        idLaporan: String?
    ) {
        ensureNotificationChannel()
        val manager = notificationManager()

        val tapIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (!idLaporan.isNullOrBlank()) {
                putExtra("id_laporan", idLaporan.trim())
            }
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            id,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val largeIcon = runCatching {
            BitmapFactory.decodeResource(resources, R.mipmap.launcher_icon)
        }.getOrNull()

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }

        builder
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setColor(0xFF8C3DD8.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setShowWhen(true)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)

        if (largeIcon != null) {
            builder.setLargeIcon(largeIcon)
        }

        manager.notify(id, builder.build())
    }

    private fun playSystemAlertSound() {
        runCatching {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            val ringtone = RingtoneManager.getRingtone(applicationContext, uri)
            ringtone?.play()
        }
    }

    // [MODIFIKASI] Channel native Android untuk menyimpan file export ke folder Download & membuka sheet bagikan/buka
    private fun registerFileExportChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_FILE_EXPORT)
            .setMethodCallHandler { call, result ->
                if (call.method != "saveAndShareFile") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val fileName = call.argument<String>("file_name")?.trim()
                val bytes = call.argument<ByteArray>("bytes")
                val mimeType = call.argument<String>("mime_type")?.trim()
                    ?: "application/octet-stream"
                val share = call.argument<Boolean>("share") ?: true

                if (fileName.isNullOrEmpty() || bytes == null || bytes.isEmpty()) {
                    result.error("INVALID_ARGS", "Nama file atau isi berkas kosong.", null)
                    return@setMethodCallHandler
                }

                try {
                    val savedLocation = saveAndShareFileOnAndroid(
                        fileName = fileName,
                        bytes = bytes,
                        mimeType = mimeType,
                        share = share,
                    )
                    result.success(savedLocation)
                } catch (error: Exception) {
                    result.error(
                        "EXPORT_FAILED",
                        error.message ?: "Gagal menyimpan file export di Android.",
                        null,
                    )
                }
            }
    }

    private fun saveAndShareFileOnAndroid(
        fileName: String,
        bytes: ByteArray,
        mimeType: String,
        share: Boolean,
    ): String {
        val safeName = fileName.replace(Regex("""[\\/:*?"<>|]"""), "_")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore gagal membuat berkas di Download.")
            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Tidak dapat membuka stream berkas Download.")

                val publishValues = ContentValues().apply {
                    put(MediaStore.Downloads.IS_PENDING, 0)
                }
                resolver.update(uri, publishValues, null, null)
            } catch (error: Exception) {
                runCatching { resolver.delete(uri, null, null) }
                throw error
            }

            if (share) {
                launchAndroidShareSheet(uri, mimeType)
            }
            return "Folder Download ($safeName)"
        }

        val (targetFile, isPublicDir) = writeLegacyDownloadFile(safeName, bytes)
        MediaScannerConnection.scanFile(
            applicationContext,
            arrayOf(targetFile.absolutePath),
            arrayOf(mimeType),
        ) { _, scannedUri ->
            if (share && scannedUri != null) {
                runOnUiThread {
                    launchAndroidShareSheet(scannedUri, mimeType)
                }
            }
        }
        return if (isPublicDir) {
            "Folder Download ($safeName)"
        } else {
            targetFile.absolutePath
        }
    }

    @Suppress("DEPRECATION")
    private fun writeLegacyDownloadFile(fileName: String, bytes: ByteArray): Pair<File, Boolean> {
        val publicDownloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS
        )
        val appDownloads = applicationContext.getExternalFilesDir(
            Environment.DIRECTORY_DOWNLOADS
        )
        val candidates = listOfNotNull(
            publicDownloads?.let { it to true },
            appDownloads?.let { it to false },
        )
        var lastError: Exception? = null
        for ((dir, isPublic) in candidates) {
            try {
                if (!dir.exists()) {
                    dir.mkdirs()
                }
                val file = File(dir, fileName)
                file.writeBytes(bytes)
                return file to isPublic
            } catch (error: Exception) {
                lastError = error
            }
        }
        throw lastError ?: IllegalStateException("Gagal menulis berkas ke folder Download.")
    }

    private fun launchAndroidShareSheet(uri: Uri, mimeType: String) {
        runCatching {
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(shareIntent, "Bagikan atau Buka File").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(chooser)
        }
    }
}
