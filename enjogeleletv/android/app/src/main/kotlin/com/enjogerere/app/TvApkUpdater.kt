package com.enjogerere.app

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/** Sideload distribution only. Android retains installation confirmation. */
object TvApkUpdater {
    @Suppress("DEPRECATION")
    private fun version(info: PackageInfo): Long = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
    @Suppress("DEPRECATION")
    private fun signers(info: PackageInfo): Set<String> {
        val signatures = if (Build.VERSION.SDK_INT >= 28) info.signingInfo?.apkContentsSigners else info.signatures
        return signatures?.map { signature ->
            MessageDigest.getInstance("SHA-256").digest(signature.toByteArray()).joinToString("") { "%02x".format(it.toInt() and 255) }
        }?.toSet() ?: emptySet()
    }
    @Suppress("DEPRECATION")
    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "enjogerere/updates").setMethodCallHandler { call, result ->
            if (call.method == "identity") {
                result.success(mapOf("sdk" to Build.VERSION.SDK_INT,
                    "installer" to activity.packageManager.getInstallerPackageName(activity.packageName)))
            } else if (call.method == "install") {
                val path = call.argument<String>("path")
                val checksum = call.argument<String>("sha256")
                val expectedVersion = call.argument<Number>("version_code")?.toLong()
                if (path == null || checksum == null || !checksum.matches(Regex("^[a-f0-9]{64}$")) || expectedVersion == null) {
                    result.error("invalid_update", "Invalid update request", null)
                } else if (activity.packageManager.getInstallerPackageName(activity.packageName) == "com.android.vending") {
                    result.error("store_managed", "Use Google Play for this installation", null)
                } else {
                    Thread {
                        try {
                            val root = File(activity.cacheDir, "tv-updates").canonicalFile
                            val file = File(path).canonicalFile
                            require(file.parentFile == root && file.isFile && file.length() in 1L..(256L * 1024 * 1024))
                            val digest = MessageDigest.getInstance("SHA-256")
                            file.inputStream().use { input ->
                                val buffer = ByteArray(65536)
                                while (true) { val count = input.read(buffer); if (count < 0) break; digest.update(buffer, 0, count) }
                            }
                            require(digest.digest().joinToString("") { "%02x".format(it.toInt() and 255) } == checksum)
                            val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
                            val installed = activity.packageManager.getPackageInfo(activity.packageName, flags)
                            val archive = activity.packageManager.getPackageArchiveInfo(file.path, flags) ?: error("Unreadable APK")
                            require(archive.packageName == activity.packageName && version(archive) == expectedVersion && version(archive) > version(installed))
                            require(archive.applicationInfo?.minSdkVersion?.let { it <= Build.VERSION.SDK_INT } == true)
                            val installedSigners = signers(installed)
                            require(installedSigners.isNotEmpty() && installedSigners == signers(archive))
                            activity.runOnUiThread {
                                try {
                                    if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
                                        activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")))
                                        result.success("permission_required")
                                    } else {
                                        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.tvupdates", file)
                                        activity.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive")
                                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                                        result.success("installer_opened")
                                    }
                                } catch (_: Exception) { result.error("install_unavailable", "Installer unavailable", null) }
                            }
                        } catch (_: Exception) { activity.runOnUiThread { result.error("unverified_update", "Update verification failed", null) } }
                    }.start()
                }
            } else result.notImplemented()
        }
    }
}
