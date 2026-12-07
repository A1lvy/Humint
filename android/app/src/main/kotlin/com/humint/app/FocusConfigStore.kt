package com.humint.app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.UUID

data class RawFocusSessionSnapshot(
    val isActive: Boolean,
    val wasAutomatic: Boolean,
    val scheduleId: String?,
    val label: String,
    val endEpochMs: Long,
    val blockedAttemptsCount: Int,
)

object FocusConfigStore {
    private const val TAG = "HumintFocus"
    private const val PREFS_NAME = "humint_focus_prefs"
    private const val KEY_IS_ACTIVE = "is_active"
    private const val KEY_SESSION_ID = "session_id"
    private const val KEY_ACTIVE_SCHEDULE_ID = "active_schedule_id"
    private const val KEY_LABEL = "label"
    private const val KEY_END_EPOCH_MS = "end_epoch_ms"
    private const val KEY_WAS_AUTOMATIC = "was_automatic"
    private const val KEY_BLOCKED_ATTEMPTS = "blocked_attempts"
    private const val KEY_GLOBAL_BLOCKED_PACKAGES = "global_blocked_packages"
    private const val KEY_GLOBAL_ALLOWED_PACKAGES = "global_allowed_packages"
    private const val KEY_ACTIVE_BLOCKED_PACKAGES = "active_blocked_packages"
    private const val KEY_ACTIVE_ALLOWED_PACKAGES = "active_allowed_packages"
    private const val KEY_SCHEDULES_JSON = "schedules_json"
    private const val KEY_FOCUS_NOTIFICATIONS_ENABLED = "focus_notifications_enabled"
    private const val KEY_DISMISSED_OCCURRENCES = "dismissed_occurrences"
    private const val KEY_ARMED_ALARMS = "armed_alarms"
    private const val KEY_ENFORCEMENT_ACTIVE = "enforcement_active"
    private const val KEY_ENFORCEMENT_ERROR = "enforcement_error"
    private const val KEY_ENDED_BY_ALARM = "ended_by_alarm"

    private const val LAUNCHER_CACHE_TTL_MS = 5 * 60_000L

    @Volatile
    private var cachedLauncherPkg: String? = null

    @Volatile
    private var cachedLauncherUpdatedAtMs: Long = 0L

    private val ALWAYS_ALLOWED_PACKAGES = setOf(
        "com.humint.app",
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.android.phone",
        "com.android.server.telecom",
        "com.android.emergency",
        "com.android.systemui",
        "com.android.settings",
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.miui.home",
        "com.mi.android.globallauncher",
    )

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun hasUsageAccessPermission(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun hasOverlayPermission(context: Context): Boolean {
        return Settings.canDrawOverlays(context)
    }

    fun canEnforceAppBlocking(context: Context): Boolean {
        return hasUsageAccessPermission(context) && hasOverlayPermission(context)
    }

    fun areNotificationsEnabled(context: Context): Boolean {
        return NotificationManagerCompat.from(context.applicationContext).areNotificationsEnabled()
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = context.applicationContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
            ?: return true
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun isXiaomiHyperOs(): Boolean {
        val manufacturer = Build.MANUFACTURER.orEmpty().lowercase()
        val brand = Build.BRAND.orEmpty().lowercase()
        if (manufacturer.contains("xiaomi") ||
            manufacturer.contains("redmi") ||
            manufacturer.contains("poco") ||
            brand.contains("xiaomi") ||
            brand.contains("redmi") ||
            brand.contains("poco")
        ) {
            return true
        }
        return try {
            val clazz = Class.forName("android.os.SystemProperties")
            val getMethod = clazz.getMethod("get", String::class.java, String::class.java)
            val hyperOs = getMethod.invoke(null, "ro.mi.os.version.name", "") as? String
            val miui = getMethod.invoke(null, "ro.miui.ui.version.name", "") as? String
            (hyperOs?.isNotBlank() == true) || (miui?.isNotBlank() == true)
        } catch (_: Exception) {
            false
        }
    }

    fun getDefaultLauncherPackage(context: Context): String? {
        val now = System.currentTimeMillis()
        if (cachedLauncherPkg != null && (now - cachedLauncherUpdatedAtMs) < LAUNCHER_CACHE_TTL_MS) {
            return cachedLauncherPkg
        }
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.resolveActivity(
                homeIntent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.resolveActivity(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
        }
        val pkg = resolveInfo?.activityInfo?.packageName
        if (pkg != null && pkg != "android") {
            cachedLauncherPkg = pkg
            cachedLauncherUpdatedAtMs = now
            return pkg
        }
        return null
    }

    fun isSystemSafePackage(context: Context, packageName: String): Boolean {
        val normalized = packageName.trim().lowercase()
        if (normalized.isEmpty()) return true
        if (normalized == context.packageName.lowercase()) return true
        if (ALWAYS_ALLOWED_PACKAGES.contains(normalized)) return true
        if (normalized == getDefaultLauncherPackage(context)?.lowercase()) return true
        return normalized.contains("launcher") ||
            normalized.contains("dialer") ||
            normalized.contains("emergency") ||
            normalized.contains("inputmethod")
    }

    fun areFocusNotificationsEnabled(context: Context): Boolean {
        return prefs(context).getBoolean(KEY_FOCUS_NOTIFICATIONS_ENABLED, true)
    }

    fun getArmedAlarms(context: Context): Set<String> {
        return prefs(context).getStringSet(KEY_ARMED_ALARMS, emptySet())?.toSet() ?: emptySet()
    }

    fun setArmedAlarms(context: Context, entries: Set<String>) {
        prefs(context).edit().putStringSet(KEY_ARMED_ALARMS, entries).apply()
    }

    fun getDismissedOccurrences(context: Context): Set<String> {
        val raw = prefs(context).getStringSet(KEY_DISMISSED_OCCURRENCES, emptySet()) ?: emptySet()
        return pruneDismissedOccurrences(raw)
    }

    private fun pruneDismissedOccurrences(keys: Set<String>): Set<String> {
        val minCal = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, -2)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val minMillis = minCal.timeInMillis
        val kept = mutableSetOf<String>()
        for (entry in keys) {
            val parts = entry.split('|')
            if (parts.size != 3) continue
            val dateParts = parts[1].split('-')
            if (dateParts.size != 3) continue
            val y = dateParts[0].toIntOrNull() ?: continue
            val m = dateParts[1].toIntOrNull() ?: continue
            val d = dateParts[2].toIntOrNull() ?: continue
            val cal = Calendar.getInstance().apply {
                set(y, m - 1, d, 0, 0, 0)
                set(Calendar.MILLISECOND, 0)
            }
            if (cal.timeInMillis >= minMillis) {
                kept.add(entry)
            }
        }
        return kept
    }

    fun setEnforcementState(context: Context, active: Boolean, error: String?) {
        val editor = prefs(context).edit()
            .putBoolean(KEY_ENFORCEMENT_ACTIVE, active)
        if (error != null) {
            editor.putString(KEY_ENFORCEMENT_ERROR, error)
        } else {
            editor.remove(KEY_ENFORCEMENT_ERROR)
        }
        editor.commit()
    }

    fun syncConfig(
        context: Context,
        blockedPackages: List<String>,
        allowedPackages: List<String>,
        schedules: List<Map<String, Any?>>,
        focusNotificationsEnabled: Boolean = true,
        dismissedOccurrences: List<String>? = null,
    ) {
        val array = JSONArray()
        for (item in schedules) {
            val obj = JSONObject()
            obj.put("id", item["id"] as? String ?: "")
            obj.put("name", item["name"] as? String ?: "Mode Fokus")
            obj.put("daysMask", (item["daysMask"] as? Number)?.toInt() ?: 0)
            obj.put("startMinutes", (item["startMinutes"] as? Number)?.toInt() ?: 0)
            obj.put("endMinutes", (item["endMinutes"] as? Number)?.toInt() ?: 0)
            obj.put("isEnabled", item["isEnabled"] == true)
            obj.put("notifyBeforeMinutes", (item["notifyBeforeMinutes"] as? Number)?.toInt() ?: 5)

            val blockedArr = JSONArray()
            @Suppress("UNCHECKED_CAST")
            val blockedList = item["blockedPackages"] as? List<String> ?: emptyList()
            for (pkg in FocusPackageMatcher.normalizeSet(blockedList)) blockedArr.put(pkg)
            obj.put("blockedPackages", blockedArr)

            val allowedArr = JSONArray()
            @Suppress("UNCHECKED_CAST")
            val allowedList = item["allowedPackages"] as? List<String> ?: emptyList()
            for (pkg in FocusPackageMatcher.normalizeSet(allowedList)) allowedArr.put(pkg)
            obj.put("allowedPackages", allowedArr)

            array.put(obj)
        }

        val normalizedBlocked = FocusPackageMatcher.normalizeSet(blockedPackages)
        val normalizedAllowed = FocusPackageMatcher.normalizeSet(allowedPackages)

        val p = prefs(context)
        val editor = p.edit()
            .putStringSet(KEY_GLOBAL_BLOCKED_PACKAGES, normalizedBlocked)
            .putStringSet(KEY_GLOBAL_ALLOWED_PACKAGES, normalizedAllowed)
            .putString(KEY_SCHEDULES_JSON, array.toString())
            .putBoolean(KEY_FOCUS_NOTIFICATIONS_ENABLED, focusNotificationsEnabled)

        if (dismissedOccurrences != null) {
            editor.putStringSet(
                KEY_DISMISSED_OCCURRENCES,
                pruneDismissedOccurrences(dismissedOccurrences.toSet()),
            )
        }

        // Refresh pre-resolved active sets if a session is currently running.
        if (p.getBoolean(KEY_IS_ACTIVE, false)) {
            val activeScheduleId = p.getString(KEY_ACTIVE_SCHEDULE_ID, null)
            val parsed = parseSchedules(array.toString())
            val activeSchedule = if (!activeScheduleId.isNullOrEmpty()) {
                parsed.firstOrNull { it.id == activeScheduleId }
            } else {
                null
            }
            val effectiveAllowed = normalizedAllowed.toMutableSet()
            val effectiveBlocked = normalizedBlocked.toMutableSet()
            if (activeSchedule != null) {
                effectiveAllowed.addAll(FocusPackageMatcher.normalizeSet(activeSchedule.allowedPackages))
                effectiveBlocked.addAll(FocusPackageMatcher.normalizeSet(activeSchedule.blockedPackages))
            }
            effectiveBlocked.removeAll(effectiveAllowed)
            editor.putStringSet(KEY_ACTIVE_BLOCKED_PACKAGES, effectiveBlocked)
            editor.putStringSet(KEY_ACTIVE_ALLOWED_PACKAGES, effectiveAllowed)
        }

        editor.commit()
        Log.i(TAG, "Config synced: blocked=$normalizedBlocked allowed=$normalizedAllowed schedules=${array.length()}")
    }

    fun startSession(
        context: Context,
        sessionId: String,
        scheduleId: String? = null,
        label: String,
        endEpochMs: Long,
        blockedPackages: Set<String>?,
        allowedPackages: Set<String>?,
        wasAutomatic: Boolean,
    ) {
        val p = prefs(context)
        val globalAllowed = FocusPackageMatcher.normalizeSet(
            p.getStringSet(KEY_GLOBAL_ALLOWED_PACKAGES, emptySet()) ?: emptySet(),
        )
        val globalBlocked = FocusPackageMatcher.normalizeSet(
            p.getStringSet(KEY_GLOBAL_BLOCKED_PACKAGES, emptySet()) ?: emptySet(),
        )

        val resolvedAllowed = FocusPackageMatcher.normalizeSet(allowedPackages ?: globalAllowed)
        val resolvedBlocked = FocusPackageMatcher.normalizeSet(blockedPackages ?: globalBlocked)
            .toMutableSet()
            .apply {
                removeAll(resolvedAllowed)
            }

        val editor = p.edit()
            .putBoolean(KEY_IS_ACTIVE, true)
            .putString(KEY_SESSION_ID, sessionId)
            .putString(KEY_LABEL, label)
            .putLong(KEY_END_EPOCH_MS, endEpochMs)
            .putBoolean(KEY_WAS_AUTOMATIC, wasAutomatic)
            .putInt(KEY_BLOCKED_ATTEMPTS, 0)
            .putBoolean(KEY_ENDED_BY_ALARM, false)
            .putStringSet(KEY_ACTIVE_BLOCKED_PACKAGES, resolvedBlocked)
            .putStringSet(KEY_ACTIVE_ALLOWED_PACKAGES, resolvedAllowed)

        if (!scheduleId.isNullOrEmpty()) {
            editor.putString(KEY_ACTIVE_SCHEDULE_ID, scheduleId)
        } else {
            editor.remove(KEY_ACTIVE_SCHEDULE_ID)
        }
        editor.commit()
        Log.i(TAG, "Session persisted: id=$sessionId label=$label blocked=$resolvedBlocked allowed=$resolvedAllowed")
    }

    fun updateActiveSession(
        context: Context,
        label: String,
        endEpochMs: Long,
        blockedPackages: Set<String>?,
        allowedPackages: Set<String>?,
    ) {
        val p = prefs(context)
        if (!p.getBoolean(KEY_IS_ACTIVE, false)) return

        val editor = p.edit()
            .putString(KEY_LABEL, label)
            .putLong(KEY_END_EPOCH_MS, endEpochMs)

        if (blockedPackages != null && allowedPackages != null) {
            val resolvedAllowed = FocusPackageMatcher.normalizeSet(allowedPackages)
            val resolvedBlocked = FocusPackageMatcher.normalizeSet(blockedPackages)
                .toMutableSet()
                .apply {
                    removeAll(resolvedAllowed)
                }
            editor.putStringSet(KEY_ACTIVE_BLOCKED_PACKAGES, resolvedBlocked)
            editor.putStringSet(KEY_ACTIVE_ALLOWED_PACKAGES, resolvedAllowed)
        }
        editor.commit()
    }

    fun stopSession(context: Context, endedByAlarm: Boolean = false) {
        prefs(context).edit()
            .putBoolean(KEY_IS_ACTIVE, false)
            .remove(KEY_SESSION_ID)
            .remove(KEY_ACTIVE_SCHEDULE_ID)
            .remove(KEY_LABEL)
            .putLong(KEY_END_EPOCH_MS, 0L)
            .putBoolean(KEY_WAS_AUTOMATIC, false)
            .putBoolean(KEY_ENDED_BY_ALARM, endedByAlarm)
            .remove(KEY_ACTIVE_BLOCKED_PACKAGES)
            .remove(KEY_ACTIVE_ALLOWED_PACKAGES)
            .putBoolean(KEY_ENFORCEMENT_ACTIVE, false)
            .remove(KEY_ENFORCEMENT_ERROR)
            .commit()
        Log.i(TAG, "Session stopped in FocusConfigStore (endedByAlarm=$endedByAlarm)")
    }

    fun getRawSessionSnapshot(context: Context): RawFocusSessionSnapshot {
        val p = prefs(context)
        return RawFocusSessionSnapshot(
            isActive = p.getBoolean(KEY_IS_ACTIVE, false),
            wasAutomatic = p.getBoolean(KEY_WAS_AUTOMATIC, false),
            scheduleId = p.getString(KEY_ACTIVE_SCHEDULE_ID, null),
            label = p.getString(KEY_LABEL, null) ?: "Mode Fokus",
            endEpochMs = p.getLong(KEY_END_EPOCH_MS, 0L),
            blockedAttemptsCount = p.getInt(KEY_BLOCKED_ATTEMPTS, 0),
        )
    }

    fun incrementBlockedAttempts(context: Context): Int {
        val p = prefs(context)
        val next = p.getInt(KEY_BLOCKED_ATTEMPTS, 0) + 1
        p.edit().putInt(KEY_BLOCKED_ATTEMPTS, next).apply()
        return next
    }

    fun getStateMap(context: Context): Map<String, Any?> {
        val p = prefs(context)
        val rawActive = p.getBoolean(KEY_IS_ACTIVE, false)
        val endEpochMs = p.getLong(KEY_END_EPOCH_MS, 0L)
        val isActive = rawActive && endEpochMs > 0L && System.currentTimeMillis() < endEpochMs
        val storedEnforcement = p.getBoolean(KEY_ENFORCEMENT_ACTIVE, false)
        val effectiveEnforcement = isActive &&
            storedEnforcement &&
            FocusMonitorService.isRunningOrStarting() &&
            canEnforceAppBlocking(context)
        return mapOf(
            "isActive" to isActive,
            "sessionId" to p.getString(KEY_SESSION_ID, null),
            "scheduleId" to p.getString(KEY_ACTIVE_SCHEDULE_ID, null),
            "label" to p.getString(KEY_LABEL, null),
            "endEpochMs" to endEpochMs,
            "blockedAttemptsCount" to p.getInt(KEY_BLOCKED_ATTEMPTS, 0),
            "wasAutomatic" to p.getBoolean(KEY_WAS_AUTOMATIC, false),
            "isEnforcementActive" to effectiveEnforcement,
            "enforcementError" to p.getString(KEY_ENFORCEMENT_ERROR, null),
            "endedByAlarm" to p.getBoolean(KEY_ENDED_BY_ALARM, false),
        )
    }

    fun isSessionActive(context: Context): Boolean {
        val p = prefs(context)
        if (!p.getBoolean(KEY_IS_ACTIVE, false)) return false
        val endEpochMs = p.getLong(KEY_END_EPOCH_MS, 0L)
        return endEpochMs > 0L && System.currentTimeMillis() < endEpochMs
    }

    fun getSessionLabel(context: Context): String {
        return prefs(context).getString(KEY_LABEL, null) ?: "Mode Fokus"
    }

    fun getSessionEndEpochMs(context: Context): Long {
        return prefs(context).getLong(KEY_END_EPOCH_MS, 0L)
    }

    fun getActiveScheduleId(context: Context): String? {
        return prefs(context).getString(KEY_ACTIVE_SCHEDULE_ID, null)
    }

    fun isActiveWasAutomatic(context: Context): Boolean {
        return prefs(context).getBoolean(KEY_WAS_AUTOMATIC, false)
    }

    fun getEffectiveAllowedPackages(context: Context): Set<String> {
        val p = prefs(context)
        val raw = p.getStringSet(KEY_ACTIVE_ALLOWED_PACKAGES, null)
            ?: p.getStringSet(KEY_GLOBAL_ALLOWED_PACKAGES, emptySet())
            ?: emptySet()
        return FocusPackageMatcher.normalizeSet(raw)
    }

    fun getEffectiveBlockedPackages(context: Context): Set<String> {
        val p = prefs(context)
        val raw = p.getStringSet(KEY_ACTIVE_BLOCKED_PACKAGES, null)
            ?: p.getStringSet(KEY_GLOBAL_BLOCKED_PACKAGES, emptySet())
            ?: emptySet()
        return FocusPackageMatcher.normalizeSet(raw)
    }

    fun shouldBlockPackage(context: Context, packageName: String): Boolean {
        if (!isSessionActive(context)) return false
        return FocusPackageMatcher.shouldBlock(
            packageName = packageName,
            blockedPackages = getEffectiveBlockedPackages(context),
            allowedPackages = getEffectiveAllowedPackages(context),
            isSystemSafe = isSystemSafePackage(context, packageName),
        )
    }

    fun getAppLabel(context: Context, packageName: String): String {
        return try {
            val pm = context.packageManager
            val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            pm.getApplicationLabel(appInfo).toString()
        } catch (_: Exception) {
            packageName
        }
    }

    fun activateValidatedSchedule(context: Context, match: ActiveScheduleMatch) {
        val p = prefs(context)
        val blocked = FocusPackageMatcher.normalizeSet(
            p.getStringSet(KEY_GLOBAL_BLOCKED_PACKAGES, emptySet()) ?: emptySet(),
        ).toMutableSet()
        val allowed = FocusPackageMatcher.normalizeSet(
            p.getStringSet(KEY_GLOBAL_ALLOWED_PACKAGES, emptySet()) ?: emptySet(),
        ).toMutableSet()
        blocked.addAll(FocusPackageMatcher.normalizeSet(match.blockedPackages))
        allowed.addAll(FocusPackageMatcher.normalizeSet(match.allowedPackages))
        blocked.removeAll(allowed)

        startSession(
            context = context,
            sessionId = UUID.randomUUID().toString(),
            scheduleId = match.id,
            label = match.name,
            endEpochMs = match.endAtMillis,
            blockedPackages = blocked,
            allowedPackages = allowed,
            wasAutomatic = true,
        )
    }

    fun getStoredSchedules(context: Context): List<StoredFocusSchedule> {
        val raw = prefs(context).getString(KEY_SCHEDULES_JSON, null) ?: return emptyList()
        return parseSchedules(raw)
    }

    fun findActiveSchedule(context: Context, nowMillis: Long): ActiveScheduleMatch? {
        return FocusScheduleEngine.findActiveSchedule(
            schedules = getStoredSchedules(context),
            nowMillis = nowMillis,
            dismissedKeys = getDismissedOccurrences(context),
        )
    }

    fun validateStartAlarm(context: Context, scheduleId: String?, nowMillis: Long): ActiveScheduleMatch? {
        return FocusScheduleEngine.validateStartAlarm(
            schedules = getStoredSchedules(context),
            scheduleId = scheduleId,
            nowMillis = nowMillis,
            dismissedKeys = getDismissedOccurrences(context),
        )
    }

    fun validatePreStartAlarm(
        context: Context,
        scheduleId: String?,
        intentOccurrenceKey: String?,
        nowMillis: Long,
    ): PreStartMatch? {
        return FocusScheduleEngine.validatePreStartAlarm(
            schedules = getStoredSchedules(context),
            scheduleId = scheduleId,
            intentOccurrenceKey = intentOccurrenceKey,
            nowMillis = nowMillis,
            dismissedKeys = getDismissedOccurrences(context),
        )
    }

    fun collectUpcomingAlarmEvents(context: Context, nowMillis: Long): List<FocusAlarmEvent> {
        return FocusScheduleEngine.collectUpcomingAlarmEvents(
            schedules = getStoredSchedules(context),
            nowMillis = nowMillis,
            dismissedKeys = getDismissedOccurrences(context),
        )
    }

    private fun parseSchedules(raw: String): List<StoredFocusSchedule> {
        val array = try {
            JSONArray(raw)
        } catch (_: Exception) {
            return emptyList()
        }
        val list = mutableListOf<StoredFocusSchedule>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            list.add(
                StoredFocusSchedule(
                    id = obj.optString("id"),
                    name = obj.optString("name", "Mode Fokus"),
                    daysMask = obj.optInt("daysMask", 0),
                    startMinutes = obj.optInt("startMinutes", 0),
                    endMinutes = obj.optInt("endMinutes", 0),
                    isEnabled = obj.optBoolean("isEnabled", false),
                    notifyBeforeMinutes = obj.optInt("notifyBeforeMinutes", 5),
                    blockedPackages = jsonArrayToSet(obj.optJSONArray("blockedPackages")),
                    allowedPackages = jsonArrayToSet(obj.optJSONArray("allowedPackages")),
                ),
            )
        }
        return list
    }

    private fun jsonArrayToSet(array: JSONArray?): Set<String> {
        if (array == null) return emptySet()
        val set = mutableSetOf<String>()
        for (i in 0 until array.length()) {
            val v = array.optString(i).trim()
            if (v.isNotEmpty()) set.add(v)
        }
        return set
    }
}
