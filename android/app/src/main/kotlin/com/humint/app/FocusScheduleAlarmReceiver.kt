package com.humint.app

import android.app.AlarmManager
import android.app.ForegroundServiceStartNotAllowedException
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class FocusScheduleAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        ensureFocusChannels(context)
        val now = System.currentTimeMillis()

        when (action) {
            ACTION_FOCUS_PRE_START -> {
                val scheduleId = intent.getStringExtra(EXTRA_SCHEDULE_ID)
                val occurrenceKey = intent.getStringExtra(EXTRA_OCCURRENCE_KEY)
                val preMatch = FocusConfigStore.validatePreStartAlarm(
                    context = context,
                    scheduleId = scheduleId,
                    intentOccurrenceKey = occurrenceKey,
                    nowMillis = now,
                )

                if (preMatch != null && FocusConfigStore.areFocusNotificationsEnabled(context)) {
                    val notifId = FocusScheduleEngine.requestCodeFor(preMatch.id, 0, "pre_notif")
                    postNotification(
                        context = context,
                        id = notifId,
                        title = "Mode Fokus Sebentar Lagi",
                        body = "${preMatch.name} dimulai dalam ${preMatch.minutesBefore} menit.",
                    )
                }
            }

            ACTION_FOCUS_START -> {
                val scheduleId = intent.getStringExtra(EXTRA_SCHEDULE_ID)
                val match = FocusConfigStore.validateStartAlarm(context, scheduleId, now)
                if (match != null) {
                    val alreadyActive = FocusConfigStore.isSessionActive(context)
                    val currentScheduleId = FocusConfigStore.getActiveScheduleId(context)
                    if (!alreadyActive) {
                        FocusConfigStore.activateValidatedSchedule(context, match)
                        startMonitorService(context)
                        if (FocusConfigStore.areFocusNotificationsEnabled(context)) {
                            val notifId = FocusScheduleEngine.requestCodeFor(match.id, 0, "start_notif")
                            postNotification(
                                context = context,
                                id = notifId,
                                title = "Mode Fokus Dimulai",
                                body = "${match.name} aktif. Aplikasi pengganggu diblokir.",
                            )
                        }
                    } else if (currentScheduleId == match.id) {
                        val isEnforcementActive =
                            (FocusConfigStore.getStateMap(context)["isEnforcementActive"] as? Boolean) == true
                        if (!isEnforcementActive) {
                            startMonitorService(context)
                        }
                    }
                }
                scheduleAllAlarms(context)
            }

            ACTION_FOCUS_END -> {
                val intentScheduleId = intent.getStringExtra(EXTRA_SCHEDULE_ID)
                val snap = FocusConfigStore.getRawSessionSnapshot(context)

                if (FocusScheduleEngine.shouldHandleEndAlarm(
                        isActive = snap.isActive,
                        activeWasAutomatic = snap.wasAutomatic,
                        activeScheduleId = snap.scheduleId,
                        intentScheduleId = intentScheduleId,
                        activeEndEpochMs = snap.endEpochMs,
                        nowMillis = now,
                    )
                ) {
                    FocusConfigStore.stopSession(context, endedByAlarm = true)
                    FocusShieldOverlayManager.dismiss(context, abandonAudioFocus = false)
                    FocusShieldActivity.finishIfActive()
                    FocusAudioFocusManager.abandon(context, "alarm_session_ended")
                    context.stopService(Intent(context, FocusMonitorService::class.java))
                    if (FocusConfigStore.areFocusNotificationsEnabled(context)) {
                        val notifId = FocusScheduleEngine.requestCodeFor(snap.scheduleId ?: "focus", 0, "end_notif")
                        val body = if (snap.blockedAttemptsCount > 0) {
                            "${snap.label} selesai • ${snap.blockedAttemptsCount} gangguan berhasil dicegah."
                        } else {
                            "${snap.label} selesai. Aplikasi dibuka kembali."
                        }
                        postNotification(
                            context = context,
                            id = notifId,
                            title = "Sesi Fokus Selesai",
                            body = body,
                        )
                    }
                    val overlapping = FocusConfigStore.findActiveSchedule(
                        context = context,
                        nowMillis = now,
                        excludeScheduleId = snap.scheduleId,
                    )
                    if (overlapping != null) {
                        FocusConfigStore.activateValidatedSchedule(context, overlapping)
                        startMonitorService(context)
                        if (FocusConfigStore.areFocusNotificationsEnabled(context)) {
                            val startNotifId = FocusScheduleEngine.requestCodeFor(overlapping.id, 0, "start_notif")
                            postNotification(
                                context = context,
                                id = startNotifId,
                                title = "Mode Fokus Dimulai",
                                body = "${overlapping.name} aktif. Aplikasi pengganggu diblokir.",
                            )
                        }
                    }
                }
                scheduleAllAlarms(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            ACTION_QUICKBOOT_POWERON,
            ACTION_HTC_QUICKBOOT_POWERON,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            ACTION_EXACT_ALARM_PERMISSION_CHANGED -> {
                val snap = FocusConfigStore.getRawSessionSnapshot(context)
                if (snap.isActive && snap.wasAutomatic && !snap.scheduleId.isNullOrEmpty()) {
                    val activeMatch = FocusConfigStore.findActiveSchedule(context, now)
                    if (activeMatch != null && activeMatch.id == snap.scheduleId) {
                        FocusConfigStore.updateActiveSession(
                            context = context,
                            label = activeMatch.name,
                            endEpochMs = activeMatch.endAtMillis,
                            blockedPackages = null,
                            allowedPackages = null,
                        )
                        startMonitorService(context)
                    } else {
                        FocusConfigStore.stopSession(context, endedByAlarm = false)
                        FocusShieldOverlayManager.dismiss(context, abandonAudioFocus = false)
                        FocusShieldActivity.finishIfActive()
                        FocusAudioFocusManager.abandon(context, "alarm_session_reset")
                        context.stopService(Intent(context, FocusMonitorService::class.java))
                        if (activeMatch != null) {
                            FocusConfigStore.activateValidatedSchedule(context, activeMatch)
                            startMonitorService(context)
                        }
                    }
                } else if (FocusConfigStore.isSessionActive(context)) {
                    startMonitorService(context)
                } else {
                    val activeMatch = FocusConfigStore.findActiveSchedule(context, now)
                    if (activeMatch != null) {
                        FocusConfigStore.activateValidatedSchedule(context, activeMatch)
                        startMonitorService(context)
                    }
                }
                scheduleAllAlarms(context)
            }
        }
    }

    companion object {
        const val ACTION_FOCUS_PRE_START = "com.humint.app.ACTION_FOCUS_PRE_START"
        const val ACTION_FOCUS_START = "com.humint.app.ACTION_FOCUS_START"
        const val ACTION_FOCUS_END = "com.humint.app.ACTION_FOCUS_END"
        const val ACTION_QUICKBOOT_POWERON = "android.intent.action.QUICKBOOT_POWERON"
        const val ACTION_HTC_QUICKBOOT_POWERON = "com.htc.intent.action.QUICKBOOT_POWERON"
        const val ACTION_EXACT_ALARM_PERMISSION_CHANGED = "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"
        const val FOCUS_CHANNEL_ID = "humint_focus"
        const val ONGOING_CHANNEL_ID = "humint_focus_ongoing"

        const val EXTRA_SCHEDULE_ID = "extra_schedule_id"
        const val EXTRA_SCHEDULE_NAME = "extra_schedule_name"
        const val EXTRA_END_EPOCH_MS = "extra_end_epoch_ms"
        const val EXTRA_MINUTES_BEFORE = "extra_minutes_before"
        const val EXTRA_OCCURRENCE_KEY = "extra_occurrence_key"

        fun cancelAllArmedAlarms(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val armed = FocusConfigStore.getArmedAlarms(context)
            for (entry in armed) {
                val parts = entry.split('|', limit = 2)
                if (parts.size != 2) continue
                val requestCode = parts[0].toIntOrNull() ?: continue
                val action = parts[1]
                val intent = Intent(context, FocusScheduleAlarmReceiver::class.java).apply {
                    this.action = action
                }
                val existing = PendingIntent.getBroadcast(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
                )
                if (existing != null) {
                    alarmManager.cancel(existing)
                    existing.cancel()
                }
            }
            FocusConfigStore.setArmedAlarms(context, emptySet())
        }

        fun scheduleAllAlarms(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            cancelAllArmedAlarms(context)

            val events = FocusConfigStore.collectUpcomingAlarmEvents(context, System.currentTimeMillis())
            if (events.isEmpty()) return

            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }

            val armedEntries = mutableSetOf<String>()
            for (event in events) {
                val intent = Intent(context, FocusScheduleAlarmReceiver::class.java).apply {
                    action = event.action
                    putExtra(EXTRA_SCHEDULE_ID, event.scheduleId)
                    putExtra(EXTRA_SCHEDULE_NAME, event.scheduleName)
                    putExtra(EXTRA_END_EPOCH_MS, event.endAtMillis)
                    putExtra(EXTRA_MINUTES_BEFORE, event.minutesBefore)
                    putExtra(EXTRA_OCCURRENCE_KEY, event.occurrenceKey)
                }
                val pending = PendingIntent.getBroadcast(
                    context,
                    event.requestCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                try {
                    if (canExact) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            event.triggerAtMillis,
                            pending,
                        )
                    } else {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            event.triggerAtMillis,
                            pending,
                        )
                    }
                    armedEntries.add("${event.requestCode}|${event.action}")
                } catch (_: SecurityException) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        event.triggerAtMillis,
                        pending,
                    )
                    armedEntries.add("${event.requestCode}|${event.action}")
                }
            }
            FocusConfigStore.setArmedAlarms(context, armedEntries)
        }

        private const val TAG = "HumintFocus"

        fun startMonitorService(context: Context): Boolean {
            if (!FocusConfigStore.hasUsageAccessPermission(context)) {
                Log.w(TAG, "startMonitorService skipped: missing_usage_access")
                FocusMonitorService.markStopped()
                FocusConfigStore.setEnforcementState(context, false, "missing_usage_access")
                return false
            }
            if (!FocusConfigStore.hasOverlayPermission(context)) {
                Log.w(TAG, "startMonitorService skipped: missing_overlay_permission")
                FocusMonitorService.markStopped()
                FocusConfigStore.setEnforcementState(context, false, "missing_overlay_permission")
                return false
            }

            val serviceIntent = Intent(context, FocusMonitorService::class.java)
            return try {
                Log.i(TAG, "Starting FocusMonitorService via startForegroundService")
                ContextCompat.startForegroundService(context, serviceIntent)
                FocusMonitorService.markStartRequested()
                FocusConfigStore.setEnforcementState(context, true, null)
                true
            } catch (e: Exception) {
                Log.e(TAG, "startForegroundService failed: ${e.javaClass.simpleName}: ${e.message}", e)
                FocusMonitorService.markStopped()
                val isFgsDenied = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    e is ForegroundServiceStartNotAllowedException
                val errorCode = if (isFgsDenied || e is IllegalStateException) {
                    "fgs_start_rejected"
                } else {
                    "service_start_failed"
                }
                FocusConfigStore.setEnforcementState(context, false, errorCode)
                false
            }
        }

        fun ensureFocusChannels(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
                if (manager.getNotificationChannel(FOCUS_CHANNEL_ID) == null) {
                    val channel = NotificationChannel(
                        FOCUS_CHANNEL_ID,
                        "Mode Fokus",
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        description = "Notifikasi jadwal, pengingat, dan status sesi fokus"
                    }
                    manager.createNotificationChannel(channel)
                }
                if (manager.getNotificationChannel(ONGOING_CHANNEL_ID) == null) {
                    val ongoingChannel = NotificationChannel(
                        ONGOING_CHANNEL_ID,
                        "Status Mode Fokus",
                        NotificationManager.IMPORTANCE_LOW,
                    ).apply {
                        description = "Menampilkan status layanan pemblokir selama sesi fokus berjalan"
                        setSound(null, null)
                        enableVibration(false)
                    }
                    manager.createNotificationChannel(ongoingChannel)
                }
            }
        }

        fun postNotification(
            context: Context,
            id: Int,
            title: String,
            body: String,
        ) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            val openIntent = Intent(Intent.ACTION_VIEW, Uri.parse("humint://focus"), context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                id,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val notification = NotificationCompat.Builder(context, FOCUS_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(pending)
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setColor(0xFFFF6B35.toInt())
                .build()
            manager.notify(id, notification)
        }
    }
}
