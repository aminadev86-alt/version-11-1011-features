package com.enjogerere.app

import android.app.Notification
import android.app.PendingIntent
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val notifications = getSystemService(NotificationManager::class.java)
                if (notifications == null) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "takeRetryTask" -> {
                            val task = intent.getStringExtra(RETRY_EXTRA)
                            intent.removeExtra(RETRY_EXTRA)
                            result.success(task)
                        }
                        "notificationsEnabled" ->
                            result.success(notifications.areNotificationsEnabled())
                        "openNotificationSettings" -> {
                            val settings = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(Uri.fromParts("package", packageName, null))
                            }
                            startActivity(settings)
                            result.success(true)
                        }
                        "clearStaleSaving" -> {
                            for (active in notifications.activeNotifications) {
                                if (active.tag?.startsWith(TAG_PREFIX) == true &&
                                    active.notification.extras.getBoolean(SAVING_EXTRA)
                                ) {
                                    notifications.cancel(active.tag, active.id)
                                }
                            }
                            result.success(true)
                        }
                        "update" -> {
                            val taskId = call.argument<String>("taskId")
                            val state = call.argument<String>("state")
                            if (taskId.isNullOrBlank() || state == null || state !in STATES) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            val tag = TAG_PREFIX + taskId
                            if (state == "dismiss") {
                                notifications.cancel(tag, NOTIFICATION_ID)
                                result.success(true)
                            } else {
                                val title = call.argument<String>("title").orEmpty()
                                val progress = call.argument<String>("progress")?.toIntOrNull()
                                result.success(showOfflineSave(notifications, tag, title, state, progress))
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: android.content.ActivityNotFoundException) {
                    result.success(false)
                } catch (_: SecurityException) {
                    // Permission can be denied or revoked while saving.
                    result.success(false)
                }
            }
    }

    private fun showOfflineSave(
        notifications: NotificationManager,
        tag: String,
        title: String,
        state: String,
        progress: Int?,
    ): Boolean {
        if (!notifications.areNotificationsEnabled()) return false
        val inProgress = state == "saving" || state == "downloading"
        if (state == "downloading" && notifications.activeNotifications.any {
                it.tag != tag && it.notification.extras
                    .getCharSequence(Notification.EXTRA_TITLE)?.toString() == "Enjogerere • $title"
            }) {
            notifications.cancel(tag, NOTIFICATION_ID)
            return true
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Offline download status",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
        }

        val heading = when (state) {
            "downloading" -> "Downloading"
            "saving" -> "Saving for offline viewing"
            "saved" -> "Ready to watch offline"
            else -> "Could not save download"
        }
        val icon = when (state) {
            "saving", "downloading" -> android.R.drawable.stat_sys_download
            "saved" -> android.R.drawable.stat_sys_download_done
            else -> android.R.drawable.stat_notify_error
        }
        builder
            .setSmallIcon(icon)
            .setContentTitle(heading)
            .setContentText(if (state == "saved") "$title • 100%" else title)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setExtras(Bundle().apply { putBoolean(SAVING_EXTRA, inProgress) })
            .setOngoing(inProgress)
            .setProgress(
                if (progress != null) 100 else 0,
                progress?.coerceIn(0, 99) ?: 0,
                inProgress && progress == null,
            )

        if (state == "failed") {
            val taskId = tag.removePrefix(TAG_PREFIX)
            val retryIntent = Intent(this, MainActivity::class.java)
                .setAction("com.enjogerere.app.RETRY_OFFLINE")
                .setData(Uri.parse("enjogerere-retry://task/" + Uri.encode(taskId)))
                .putExtra(RETRY_EXTRA, taskId)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val retry = PendingIntent.getActivity(this, 0, retryIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            builder.addAction(android.R.drawable.ic_popup_sync, "Retry", retry)
        }

        if (!inProgress && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setTimeoutAfter(10 * 60 * 1000L)
        }
        notifications.notify(tag, NOTIFICATION_ID, builder.build())
        return true
    }

    private companion object {
        const val CHANNEL = "com.enjogerere.app/offline_save_notification"
        const val CHANNEL_ID = "enjogerere_offline_save_v1"
        const val TAG_PREFIX = "enj-offline-save:"
        const val RETRY_EXTRA = "enjogerere.retry_task"
        const val SAVING_EXTRA = "enjogerere.saving"
        const val NOTIFICATION_ID = 1
        val STATES = setOf("downloading", "saving", "saved", "failed", "dismiss")
    }
}
