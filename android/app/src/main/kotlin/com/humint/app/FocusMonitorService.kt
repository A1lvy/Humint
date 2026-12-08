package com.humint.app

import android.app.ForegroundServiceStartNotAllowedException
import android.app.KeyguardManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat

class FocusMonitorService : Service() {
    private var workerThread: HandlerThread? = null
    private var workerHandler: Handler? = null

    private val tracker = FocusForegroundTracker()
    private var lastProcessedEventTimestampMs: Long = 0L
    private var lastLoggedForegroundPkg: String? = null

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!FocusConfigStore.isSessionActive(applicationContext)) {
                Log.i(TAG, "Stopping FocusMonitorService: session no longer active")
                val snap = FocusConfigStore.getRawSessionSnapshot(applicationContext)
                if (snap.isActive && !snap.wasAutomatic) {
                    FocusConfigStore.stopSession(applicationContext, endedByAlarm = true)
                    if (FocusConfigStore.areFocusNotificationsEnabled(applicationContext)) {
                        val notifId = FocusScheduleEngine.requestCodeFor("manual", 0, "end_notif")
                        val body = if (snap.blockedAttemptsCount > 0) {
                            "${snap.label} selesai • ${snap.blockedAttemptsCount} gangguan berhasil dicegah."
                        } else {
                            "${snap.label} selesai. Hebat, terus pertahankan!"
                        }
                        FocusScheduleAlarmReceiver.postNotification(
                            context = applicationContext,
                            id = notifId,
                            title = "Sesi Fokus Selesai",
                            body = body,
                        )
                    }
                }
                FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
                FocusShieldActivity.finishIfActive()
                FocusAudioFocusManager.abandon(applicationContext, "session_inactive")
                markStopped()
                FocusConfigStore.setEnforcementState(applicationContext, false, null)
                stopSelf()
                return
            }

            if (!FocusConfigStore.canEnforceAppBlocking(applicationContext)) {
                val error = if (!FocusConfigStore.hasUsageAccessPermission(applicationContext)) {
                    "missing_usage_access"
                } else {
                    "missing_overlay_permission"
                }
                Log.w(TAG, "Stopping FocusMonitorService: missing permission ($error)")
                FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
                FocusShieldActivity.finishIfActive()
                FocusAudioFocusManager.abandon(applicationContext, error)
                markStopped()
                FocusConfigStore.setEnforcementState(applicationContext, false, error)
                stopSelf()
                return
            }

            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            val isInteractive = pm?.isInteractive ?: true
            val isLocked = km?.isKeyguardLocked ?: false
            if (!isInteractive || isLocked) {
                FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
                FocusShieldActivity.finishIfActive()
                FocusAudioFocusManager.abandon(applicationContext, "screen_off_or_locked")
                tracker.onScreenInactiveOrLocked()
                lastLoggedForegroundPkg = null
                workerHandler?.postDelayed(this, SCREEN_OFF_POLL_INTERVAL_MS)
                return
            }
            if (tracker.onScreenInteractiveAndUnlocked()) {
                lastProcessedEventTimestampMs = 0L
                lastLoggedForegroundPkg = null
            }

            checkForegroundApp()
            workerHandler?.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        val thread = HandlerThread("HumintFocusMonitor").apply { start() }
        workerThread = thread
        workerHandler = Handler(thread.looper)
        // Warm launcher package cache once off UI thread on service startup.
        workerHandler?.post {
            FocusConfigStore.getDefaultLauncherPackage(applicationContext)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        FocusScheduleAlarmReceiver.ensureFocusChannels(this)

        val openIntent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("humint://focus"),
            this,
            MainActivity::class.java,
        ).apply {
            this.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            910100,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val label = FocusConfigStore.getSessionLabel(this)
        val notification = NotificationCompat.Builder(this, FocusScheduleAlarmReceiver.ONGOING_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Mode Fokus Aktif")
            .setContentText("$label sedang berjalan")
            .setOngoing(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(pendingIntent)
            .setColor(0xFFFF6B35.toInt())
            .build()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    ONGOING_NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(ONGOING_NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            val isFgsDenied = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                e is ForegroundServiceStartNotAllowedException
            val errorCode = if (isFgsDenied || e is IllegalStateException || e is SecurityException) {
                "fgs_start_rejected"
            } else {
                "service_start_failed"
            }
            Log.e(TAG, "startForeground failed ($errorCode): ${e.javaClass.simpleName}: ${e.message}", e)
            markStopped()
            FocusConfigStore.setEnforcementState(applicationContext, false, errorCode)
            stopSelf()
            return START_NOT_STICKY
        }

        if (!FocusConfigStore.isSessionActive(this)) {
            Log.i(TAG, "onStartCommand aborted: session inactive")
            FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
            FocusShieldActivity.finishIfActive()
            FocusAudioFocusManager.abandon(applicationContext, "start_command_inactive")
            markStopped()
            FocusConfigStore.setEnforcementState(this, false, null)
            stopSelf()
            return START_NOT_STICKY
        }

        if (!FocusConfigStore.canEnforceAppBlocking(this)) {
            val error = if (!FocusConfigStore.hasUsageAccessPermission(this)) {
                "missing_usage_access"
            } else {
                "missing_overlay_permission"
            }
            Log.w(TAG, "onStartCommand aborted: $error")
            FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
            FocusShieldActivity.finishIfActive()
            FocusAudioFocusManager.abandon(applicationContext, error)
            markStopped()
            FocusConfigStore.setEnforcementState(this, false, error)
            stopSelf()
            return START_NOT_STICKY
        }

        isServiceRunning = true
        lastStartRequestedAtMs = 0L
        FocusConfigStore.setEnforcementState(this, true, null)
        Log.i(
            TAG,
            "FocusMonitorService running: label='$label', " +
                "blocked=${FocusConfigStore.getEffectiveBlockedPackages(this)}, " +
                "allowed=${FocusConfigStore.getEffectiveAllowedPackages(this)}",
        )
        workerHandler?.removeCallbacks(pollRunnable)
        workerHandler?.post(pollRunnable)
        return START_STICKY
    }

    override fun onDestroy() {
        Log.i(TAG, "FocusMonitorService destroyed")
        FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
        FocusShieldActivity.finishIfActive()
        FocusAudioFocusManager.abandon(applicationContext, "service_destroyed")
        markStopped()
        workerHandler?.removeCallbacks(pollRunnable)
        workerThread?.quitSafely()
        workerHandler = null
        workerThread = null
        if (!FocusConfigStore.isSessionActive(applicationContext)) {
            FocusConfigStore.setEnforcementState(applicationContext, false, null)
        }
        super.onDestroy()
    }

    private fun checkForegroundApp() {
        val usageStats = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return
        val now = System.currentTimeMillis()
        val windowStart = if (lastProcessedEventTimestampMs > 0L) {
            maxOf(lastProcessedEventTimestampMs - 1000L, now - 15_000L)
        } else {
            now - 60_000L
        }

        var needsFallback = false
        val events = usageStats.queryEvents(windowStart, now)
        if (events != null) {
            val event = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                if (event.timeStamp <= lastProcessedEventTimestampMs) {
                    continue
                }
                lastProcessedEventTimestampMs = maxOf(lastProcessedEventTimestampMs, event.timeStamp)

                val eventPkg = event.packageName
                @Suppress("DEPRECATION")
                val isForegroundEvent = event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                    (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                        event.eventType == UsageEvents.Event.ACTIVITY_RESUMED)
                @Suppress("DEPRECATION")
                val isBackgroundEvent = event.eventType == UsageEvents.Event.MOVE_TO_BACKGROUND ||
                    (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                        event.eventType == UsageEvents.Event.ACTIVITY_PAUSED)

                if (isForegroundEvent && !eventPkg.isNullOrEmpty()) {
                    tracker.onForegroundEvent(eventPkg)
                    needsFallback = false
                    if (eventPkg == packageName) {
                        FocusConfigStore.setEnforcementState(applicationContext, true, null)
                    }
                } else if (isBackgroundEvent && !eventPkg.isNullOrEmpty()) {
                    tracker.onBackgroundOrPauseEvent(eventPkg)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    event.eventType == UsageEvents.Event.SCREEN_NON_INTERACTIVE
                ) {
                    tracker.onScreenNonInteractiveEvent()
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    event.eventType == UsageEvents.Event.SCREEN_INTERACTIVE
                ) {
                    needsFallback = true
                }
            }
        }

        // Fallback if no transition was processed yet or screen just woke up.
        if (tracker.currentForegroundPackage == null || needsFallback) {
            val recentPkg = resolveRecentForegroundFromEvents(usageStats, now)
                ?: resolveRecentForegroundFromUsageStats(usageStats, now)
            if (!recentPkg.isNullOrEmpty()) {
                tracker.onForegroundEvent(recentPkg)
            }
        }

        val pkg = tracker.currentForegroundPackage ?: return
        val shouldBlock = FocusConfigStore.shouldBlockPackage(this, pkg)
        if (pkg != lastLoggedForegroundPkg) {
            lastLoggedForegroundPkg = pkg
            Log.i(TAG, "Foreground app -> $pkg (shouldBlock=$shouldBlock)")
        }

        if (shouldBlock) {
            val alreadyShielded = FocusShieldOverlayManager.isShowingFor(pkg) ||
                FocusShieldActivity.isActiveFor(pkg)
            val decision = tracker.evaluateOverlayBlock(
                packageName = pkg,
                isOverlayAlreadyShowingForPackage = alreadyShielded,
                nowMs = now,
            )
            if (decision.shouldLaunchShield) {
                Log.i(TAG, "BLOCK TRIGGERED for $pkg")
                FocusAudioFocusManager.acquire(applicationContext, pkg)

                val overlayShown = FocusShieldOverlayManager.show(applicationContext, pkg) {
                    tracker.onOverlayDismissedToHome(pkg, System.currentTimeMillis())
                    lastLoggedForegroundPkg = null
                }
                val activityDispatched = launchShieldActivityToEvict(pkg)
                Log.i(
                    TAG,
                    "Block enforcement outcome for $pkg -> " +
                        "overlayShown=$overlayShown, activityDispatched=$activityDispatched",
                )

                if (overlayShown || activityDispatched) {
                    if (decision.shouldIncrementAttempts) {
                        FocusConfigStore.incrementBlockedAttempts(this)
                    }
                    FocusConfigStore.setEnforcementState(applicationContext, true, null)
                } else {
                    val fallbackDecision = tracker.evaluateBlockedPackage(pkg, now, SHIELD_COOLDOWN_MS)
                    if (fallbackDecision.shouldIncrementAttempts) {
                        FocusConfigStore.incrementBlockedAttempts(this)
                    }
                    if (fallbackDecision.markShieldLaunchBlocked) {
                        FocusConfigStore.setEnforcementState(
                            applicationContext,
                            false,
                            "overlay_window_failed",
                        )
                    }
                }
            }
        } else if (FocusShieldOverlayManager.isShowing() && !FocusShieldActivity.isActive) {
            FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = true)
        } else if (!FocusShieldOverlayManager.isShowing() &&
            !FocusShieldActivity.isActive &&
            FocusAudioFocusManager.isHoldingFocus
        ) {
            FocusAudioFocusManager.abandon(applicationContext, "foreground_non_blocked:$pkg")
        }
    }

    private fun resolveRecentForegroundFromEvents(
        usageStats: UsageStatsManager,
        now: Long,
    ): String? {
        val events = usageStats.queryEvents(now - 300_000L, now) ?: return null
        val event = UsageEvents.Event()
        var latestPkg: String? = null
        var latestTs = 0L
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            @Suppress("DEPRECATION")
            val isForegroundEvent = event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED)
            if (isForegroundEvent && !event.packageName.isNullOrEmpty() && event.timeStamp >= latestTs) {
                latestTs = event.timeStamp
                latestPkg = event.packageName
            }
        }
        return latestPkg
    }

    private fun resolveRecentForegroundFromUsageStats(
        usageStats: UsageStatsManager,
        now: Long,
    ): String? {
        val stats = usageStats.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            now - 3_600_000L,
            now,
        )
        if (stats.isNullOrEmpty()) return null
        val recent = stats
            .filter { it.lastTimeUsed >= now - 3_600_000L }
            .maxByOrNull { it.lastTimeUsed }
        return recent?.packageName?.takeIf { it.isNotEmpty() }
    }

    @Suppress("DEPRECATION")
    private fun launchShieldActivityToEvict(blockedPackage: String): Boolean {
        if (!FocusConfigStore.hasOverlayPermission(applicationContext)) {
            return false
        }
        val shieldIntent = Intent(this, FocusShieldActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_NO_ANIMATION
            putExtra(FocusShieldActivity.EXTRA_BLOCKED_PACKAGE, blockedPackage)
        }
        return try {
            startActivity(shieldIntent)
            Log.i(TAG, "Dispatched FocusShieldActivity to evict $blockedPackage")
            true
        } catch (e: Exception) {
            Log.w(
                TAG,
                "FocusShieldActivity dispatch failed for $blockedPackage (keeping overlay + audio focus): ${e.message}",
            )
            false
        }
    }

    companion object {
        private const val TAG = "HumintFocus"
        private const val ONGOING_NOTIFICATION_ID = 910100
        private const val POLL_INTERVAL_MS = 500L
        private const val SCREEN_OFF_POLL_INTERVAL_MS = 5000L
        private const val SHIELD_COOLDOWN_MS = 1500L
        private const val START_GRACE_WINDOW_MS = 3000L

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        @Volatile
        var lastStartRequestedAtMs: Long = 0L
            private set

        fun isRunningOrStarting(nowMs: Long = System.currentTimeMillis()): Boolean {
            return isServiceRunning ||
                (lastStartRequestedAtMs > 0L && (nowMs - lastStartRequestedAtMs) < START_GRACE_WINDOW_MS)
        }

        fun markStartRequested(nowMs: Long = System.currentTimeMillis()) {
            lastStartRequestedAtMs = nowMs
        }

        fun markStopped() {
            isServiceRunning = false
            lastStartRequestedAtMs = 0L
        }
    }
}
