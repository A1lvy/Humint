package com.humint.app

import java.util.Calendar
import java.util.TimeZone

data class StoredFocusSchedule(
    val id: String,
    val name: String,
    val daysMask: Int,
    val startMinutes: Int,
    val endMinutes: Int,
    val isEnabled: Boolean,
    val notifyBeforeMinutes: Int,
    val blockedPackages: Set<String>,
    val allowedPackages: Set<String>,
) {
    val isOvernight: Boolean
        get() = endMinutes <= startMinutes

    fun isDayActive(isoWeekday: Int): Boolean {
        return isoWeekday in 1..7 && (daysMask and (1 shl (isoWeekday - 1))) != 0
    }
}

data class FocusAlarmEvent(
    val requestCode: Int,
    val action: String,
    val triggerAtMillis: Long,
    val scheduleId: String,
    val scheduleName: String,
    val endAtMillis: Long,
    val minutesBefore: Int,
    val occurrenceKey: String,
)

data class ActiveScheduleMatch(
    val id: String,
    val name: String,
    val endAtMillis: Long,
    val occurrenceKey: String,
    val blockedPackages: Set<String>,
    val allowedPackages: Set<String>,
)

data class PreStartMatch(
    val id: String,
    val name: String,
    val minutesBefore: Int,
    val occurrenceKey: String,
)

data class BlockDecision(
    val shouldLaunchShield: Boolean,
    val shouldIncrementAttempts: Boolean,
    val markShieldLaunchBlocked: Boolean,
)

object FocusPackageMatcher {
    private val PACKAGE_ALIAS_GROUPS = listOf(
        setOf(
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "com.zhiliaoapp.musically.go",
        ),
    )

    private val SYSTEM_SAFE_PACKAGES = setOf(
        "com.humint.app",
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.android.phone",
        "com.android.server.telecom",
        "com.android.incallui",
        "com.samsung.android.incallui",
        "com.android.emergency",
        "com.android.systemui",
        "com.android.settings",
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller",
        "com.miui.securitycenter",
        "com.lbe.security.miui",
        "com.miui.home",
        "com.mi.android.globallauncher",
    )

    fun normalize(packageName: String): String = packageName.trim().lowercase()

    fun isKnownSystemSafePackage(
        packageName: String,
        selfPackageName: String = "com.humint.app",
        defaultLauncherPackage: String? = null,
    ): Boolean {
        val normalized = normalize(packageName)
        if (normalized.isEmpty()) return true
        val normalizedSelf = normalize(selfPackageName)
        if (normalizedSelf.isNotEmpty() && normalized == normalizedSelf) return true
        if (SYSTEM_SAFE_PACKAGES.contains(normalized)) return true
        val normalizedLauncher = defaultLauncherPackage?.let { normalize(it) }
        if (!normalizedLauncher.isNullOrEmpty() && normalized == normalizedLauncher) return true
        return normalized.contains("launcher") ||
            normalized.contains("dialer") ||
            normalized.contains("incallui") ||
            normalized.contains("emergency") ||
            normalized.contains("inputmethod") ||
            normalized.contains("permissioncontroller")
    }

    fun normalizeSet(packages: Collection<String>): Set<String> {
        if (packages.isEmpty()) return emptySet()
        val result = mutableSetOf<String>()
        for (pkg in packages) {
            val normalized = normalize(pkg)
            if (normalized.isNotEmpty()) {
                result.add(normalized)
            }
        }
        return result
    }

    fun expandAliases(packages: Collection<String>): Set<String> {
        val normalized = normalizeSet(packages)
        if (normalized.isEmpty()) return emptySet()
        val expanded = normalized.toMutableSet()
        for (pkg in normalized) {
            for (group in PACKAGE_ALIAS_GROUPS) {
                if (group.contains(pkg)) {
                    expanded.addAll(group)
                }
            }
        }
        return expanded
    }

    fun shouldBlock(
        packageName: String,
        blockedPackages: Set<String>,
        allowedPackages: Set<String>,
        isSystemSafe: Boolean,
    ): Boolean {
        if (isSystemSafe) return false
        val pkg = normalize(packageName)
        if (pkg.isEmpty()) return false
        val allowedExpanded = expandAliases(allowedPackages)
        if (allowedExpanded.contains(pkg)) return false
        val blockedExpanded = expandAliases(blockedPackages)
        return blockedExpanded.contains(pkg)
    }
}

class FocusForegroundTracker {
    var currentForegroundPackage: String? = null
        private set
    var wasScreenOffOrLocked: Boolean = false
        private set
    var lastBlockedPackage: String? = null
        private set
    var lastShieldLaunchMs: Long = 0L
        private set
    var consecutiveUnconfirmedLaunches: Int = 0
        private set
    private var dismissedPackage: String? = null
    private var dismissedAtMs: Long = 0L

    fun onScreenInactiveOrLocked() {
        wasScreenOffOrLocked = true
        currentForegroundPackage = null
        consecutiveUnconfirmedLaunches = 0
        dismissedPackage = null
        dismissedAtMs = 0L
    }

    fun onScreenInteractiveAndUnlocked(): Boolean {
        if (!wasScreenOffOrLocked) return false
        wasScreenOffOrLocked = false
        currentForegroundPackage = null
        consecutiveUnconfirmedLaunches = 0
        dismissedPackage = null
        dismissedAtMs = 0L
        return true
    }

    fun onForegroundEvent(packageName: String) {
        val normalized = FocusPackageMatcher.normalize(packageName)
        if (dismissedPackage != null && normalized != dismissedPackage) {
            dismissedPackage = null
            dismissedAtMs = 0L
        }
        currentForegroundPackage = packageName
        if (packageName != lastBlockedPackage) {
            consecutiveUnconfirmedLaunches = 0
        }
    }

    fun onOverlayDismissedToHome(blockedPackage: String?, nowMs: Long) {
        val normalized = blockedPackage?.let { FocusPackageMatcher.normalize(it) }?.takeIf { it.isNotEmpty() }
        dismissedPackage = normalized
        dismissedAtMs = if (normalized != null) nowMs else 0L
        currentForegroundPackage = null
        consecutiveUnconfirmedLaunches = 0
    }

    fun isWithinDismissGrace(
        packageName: String,
        nowMs: Long,
        graceMs: Long = 1200L,
    ): Boolean {
        val dismissed = dismissedPackage ?: return false
        val normalized = FocusPackageMatcher.normalize(packageName)
        if (normalized != dismissed) return false
        val elapsed = nowMs - dismissedAtMs
        return elapsed in 0 until graceMs
    }

    fun onBackgroundOrPauseEvent(packageName: String) {
        if (currentForegroundPackage == packageName) {
            currentForegroundPackage = null
        }
    }

    fun onScreenNonInteractiveEvent() {
        currentForegroundPackage = null
        consecutiveUnconfirmedLaunches = 0
        dismissedPackage = null
        dismissedAtMs = 0L
    }

    fun evaluateOverlayBlock(
        packageName: String,
        isOverlayAlreadyShowingForPackage: Boolean,
        nowMs: Long,
    ): BlockDecision {
        if (isOverlayAlreadyShowingForPackage) {
            return BlockDecision(
                shouldLaunchShield = false,
                shouldIncrementAttempts = false,
                markShieldLaunchBlocked = false,
            )
        }
        if (isWithinDismissGrace(packageName, nowMs)) {
            return BlockDecision(
                shouldLaunchShield = false,
                shouldIncrementAttempts = false,
                markShieldLaunchBlocked = false,
            )
        }
        lastBlockedPackage = packageName
        lastShieldLaunchMs = nowMs
        consecutiveUnconfirmedLaunches = 0
        return BlockDecision(
            shouldLaunchShield = true,
            shouldIncrementAttempts = true,
            markShieldLaunchBlocked = false,
        )
    }

    fun evaluateBlockedPackage(
        packageName: String,
        nowMs: Long,
        baseCooldownMs: Long = 1500L,
    ): BlockDecision {
        if (packageName != lastBlockedPackage || consecutiveUnconfirmedLaunches == 0) {
            if (packageName == lastBlockedPackage && (nowMs - lastShieldLaunchMs) < baseCooldownMs) {
                return BlockDecision(
                    shouldLaunchShield = false,
                    shouldIncrementAttempts = false,
                    markShieldLaunchBlocked = false,
                )
            }
            lastBlockedPackage = packageName
            lastShieldLaunchMs = nowMs
            consecutiveUnconfirmedLaunches = 1
            return BlockDecision(
                shouldLaunchShield = true,
                shouldIncrementAttempts = true,
                markShieldLaunchBlocked = false,
            )
        }

        val shift = consecutiveUnconfirmedLaunches.coerceAtMost(4)
        val backoffMs = baseCooldownMs * (1L shl shift)
        if ((nowMs - lastShieldLaunchMs) < backoffMs) {
            return BlockDecision(
                shouldLaunchShield = false,
                shouldIncrementAttempts = false,
                markShieldLaunchBlocked = false,
            )
        }
        lastShieldLaunchMs = nowMs
        consecutiveUnconfirmedLaunches++
        return BlockDecision(
            shouldLaunchShield = true,
            shouldIncrementAttempts = false,
            markShieldLaunchBlocked = consecutiveUnconfirmedLaunches >= 3,
        )
    }
}

object FocusScheduleEngine {
    const val START_EARLY_TOLERANCE_MS = 120_000L
    const val END_EARLY_TOLERANCE_MS = 120_000L
    const val PRE_START_EARLY_TOLERANCE_MS = 120_000L
    const val PRE_START_LATE_TOLERANCE_MS = 300_000L

    fun occurrenceKey(scheduleId: String, endCal: Calendar, endMinutes: Int): String {
        val y = endCal.get(Calendar.YEAR)
        val m = endCal.get(Calendar.MONTH) + 1
        val d = endCal.get(Calendar.DAY_OF_MONTH)
        return "$scheduleId|$y-$m-$d|$endMinutes"
    }

    fun requestCodeFor(scheduleId: String, weekday: Int, kind: String): Int {
        val raw = "$scheduleId:$weekday:$kind".hashCode()
        return (raw and 0x7FFFFFFF).coerceAtLeast(1000)
    }

    fun toIsoWeekday(calendarDayOfWeek: Int): Int {
        return when (calendarDayOfWeek) {
            Calendar.MONDAY -> 1
            Calendar.TUESDAY -> 2
            Calendar.WEDNESDAY -> 3
            Calendar.THURSDAY -> 4
            Calendar.FRIDAY -> 5
            Calendar.SATURDAY -> 6
            else -> 7
        }
    }

    fun findActiveSchedule(
        schedules: List<StoredFocusSchedule>,
        nowMillis: Long,
        dismissedKeys: Set<String> = emptySet(),
        timeZone: TimeZone = TimeZone.getDefault(),
        excludeScheduleId: String? = null,
    ): ActiveScheduleMatch? {
        val cal = Calendar.getInstance(timeZone).apply { timeInMillis = nowMillis }
        val isoWeekday = toIsoWeekday(cal.get(Calendar.DAY_OF_WEEK))
        val prevIsoWeekday = if (isoWeekday == 1) 7 else isoWeekday - 1
        val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)

        for (schedule in schedules) {
            if (excludeScheduleId != null && schedule.id == excludeScheduleId) continue
            if (!schedule.isEnabled || schedule.daysMask == 0 || schedule.id.isEmpty()) continue
            val dayActive = schedule.isDayActive(isoWeekday)
            val prevActive = schedule.isDayActive(prevIsoWeekday)

            val matches = if (!schedule.isOvernight) {
                dayActive && nowMinutes in schedule.startMinutes until schedule.endMinutes
            } else {
                (dayActive && nowMinutes >= schedule.startMinutes) ||
                    (prevActive && nowMinutes < schedule.endMinutes)
            }

            if (!matches) continue

            val endCal = midnightCalendar(nowMillis, timeZone).apply {
                if (schedule.isOvernight && dayActive && nowMinutes >= schedule.startMinutes) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
                add(Calendar.MINUTE, schedule.endMinutes)
            }
            val key = occurrenceKey(schedule.id, endCal, schedule.endMinutes)
            if (dismissedKeys.contains(key)) continue

            return ActiveScheduleMatch(
                id = schedule.id,
                name = schedule.name,
                endAtMillis = endCal.timeInMillis,
                occurrenceKey = key,
                blockedPackages = schedule.blockedPackages,
                allowedPackages = schedule.allowedPackages,
            )
        }
        return null
    }

    fun validateStartAlarm(
        schedules: List<StoredFocusSchedule>,
        scheduleId: String?,
        nowMillis: Long,
        dismissedKeys: Set<String> = emptySet(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): ActiveScheduleMatch? {
        if (scheduleId.isNullOrEmpty()) return null
        val schedule = schedules.firstOrNull { it.id == scheduleId } ?: return null
        if (!schedule.isEnabled || schedule.daysMask == 0) return null

        val baseMidnight = midnightCalendar(nowMillis, timeZone)
        // Check today (offset = 0) and yesterday (offset = -1, for overnight spans)
        for (dayOffset in listOf(0, -1)) {
            val startDayCal = (baseMidnight.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            val startWeekday = toIsoWeekday(startDayCal.get(Calendar.DAY_OF_WEEK))
            if (!schedule.isDayActive(startWeekday)) continue
            if (dayOffset == -1 && !schedule.isOvernight) continue

            val startMillis = (startDayCal.clone() as Calendar).apply {
                add(Calendar.MINUTE, schedule.startMinutes)
            }.timeInMillis

            val endCal = (startDayCal.clone() as Calendar).apply {
                if (schedule.isOvernight) add(Calendar.DAY_OF_YEAR, 1)
                add(Calendar.MINUTE, schedule.endMinutes)
            }
            val endMillis = endCal.timeInMillis

            if (nowMillis in (startMillis - START_EARLY_TOLERANCE_MS) until endMillis) {
                val key = occurrenceKey(schedule.id, endCal, schedule.endMinutes)
                if (dismissedKeys.contains(key)) return null
                return ActiveScheduleMatch(
                    id = schedule.id,
                    name = schedule.name,
                    endAtMillis = endMillis,
                    occurrenceKey = key,
                    blockedPackages = schedule.blockedPackages,
                    allowedPackages = schedule.allowedPackages,
                )
            }
        }
        return null
    }

    fun validatePreStartAlarm(
        schedules: List<StoredFocusSchedule>,
        scheduleId: String?,
        intentOccurrenceKey: String?,
        nowMillis: Long,
        dismissedKeys: Set<String> = emptySet(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): PreStartMatch? {
        if (scheduleId.isNullOrEmpty()) return null
        val schedule = schedules.firstOrNull { it.id == scheduleId } ?: return null
        if (!schedule.isEnabled || schedule.daysMask == 0 || schedule.notifyBeforeMinutes <= 0) {
            return null
        }

        val baseMidnight = midnightCalendar(nowMillis, timeZone)
        // Check today (offset = 0) and tomorrow (offset = 1, for post-midnight starts whose pre-start is late evening).
        for (dayOffset in listOf(0, 1)) {
            val startDayCal = (baseMidnight.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            val startWeekday = toIsoWeekday(startDayCal.get(Calendar.DAY_OF_WEEK))
            if (!schedule.isDayActive(startWeekday)) continue

            val startMillis = (startDayCal.clone() as Calendar).apply {
                add(Calendar.MINUTE, schedule.startMinutes)
            }.timeInMillis
            val preMillis = startMillis - schedule.notifyBeforeMinutes * 60_000L

            val endCal = (startDayCal.clone() as Calendar).apply {
                if (schedule.isOvernight) add(Calendar.DAY_OF_YEAR, 1)
                add(Calendar.MINUTE, schedule.endMinutes)
            }
            val key = occurrenceKey(schedule.id, endCal, schedule.endMinutes)

            if (!intentOccurrenceKey.isNullOrEmpty() && intentOccurrenceKey != key) {
                continue
            }
            if (dismissedKeys.contains(key)) return null

            val withinPreWindow =
                nowMillis >= preMillis - PRE_START_EARLY_TOLERANCE_MS &&
                    nowMillis < startMillis &&
                    nowMillis <= preMillis + PRE_START_LATE_TOLERANCE_MS
            if (withinPreWindow) {
                return PreStartMatch(
                    id = schedule.id,
                    name = schedule.name,
                    minutesBefore = schedule.notifyBeforeMinutes,
                    occurrenceKey = key,
                )
            }
        }
        return null
    }

    fun shouldHandleEndAlarm(
        isActive: Boolean,
        activeWasAutomatic: Boolean,
        activeScheduleId: String?,
        intentScheduleId: String?,
        activeEndEpochMs: Long = 0L,
        nowMillis: Long = Long.MAX_VALUE,
    ): Boolean {
        if (!isActive || !activeWasAutomatic) return false
        if (activeScheduleId.isNullOrEmpty() || intentScheduleId.isNullOrEmpty()) return false
        if (activeScheduleId != intentScheduleId) return false
        if (activeEndEpochMs > 0L && nowMillis < activeEndEpochMs - END_EARLY_TOLERANCE_MS) {
            return false
        }
        return true
    }

    fun collectUpcomingAlarmEvents(
        schedules: List<StoredFocusSchedule>,
        nowMillis: Long,
        dismissedKeys: Set<String> = emptySet(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): List<FocusAlarmEvent> {
        val events = mutableListOf<FocusAlarmEvent>()
        val scheduledSlots = mutableSetOf<Triple<String, Int, String>>()
        val baseDay = midnightCalendar(nowMillis, timeZone)

        for (schedule in schedules) {
            if (!schedule.isEnabled || schedule.daysMask == 0 || schedule.id.isEmpty()) continue

            // 1. Overnight post-midnight END recovery from yesterday (offset = -1)
            if (schedule.isOvernight) {
                val yesterdayCal = (baseDay.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_YEAR, -1)
                }
                val yesterdayIso = toIsoWeekday(yesterdayCal.get(Calendar.DAY_OF_WEEK))
                if (schedule.isDayActive(yesterdayIso)) {
                    val endCal = (yesterdayCal.clone() as Calendar).apply {
                        add(Calendar.DAY_OF_YEAR, 1)
                        add(Calendar.MINUTE, schedule.endMinutes)
                    }
                    val endMillis = endCal.timeInMillis
                    val key = occurrenceKey(schedule.id, endCal, schedule.endMinutes)
                    if (endMillis > nowMillis && !dismissedKeys.contains(key)) {
                        val slot = Triple(schedule.id, yesterdayIso, "end")
                        if (scheduledSlots.add(slot)) {
                            events.add(
                                FocusAlarmEvent(
                                    requestCode = requestCodeFor(schedule.id, yesterdayIso, "end"),
                                    action = FocusScheduleAlarmReceiver.ACTION_FOCUS_END,
                                    triggerAtMillis = endMillis,
                                    scheduleId = schedule.id,
                                    scheduleName = schedule.name,
                                    endAtMillis = endMillis,
                                    minutesBefore = schedule.notifyBeforeMinutes,
                                    occurrenceKey = key,
                                ),
                            )
                        }
                    }
                }
            }

            // 2. Rolling 8-day scan (offset 0..7) for weekly rollover
            for (offset in 0..7) {
                val dayCal = (baseDay.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_YEAR, offset)
                }
                val isoWeekday = toIsoWeekday(dayCal.get(Calendar.DAY_OF_WEEK))
                if (!schedule.isDayActive(isoWeekday)) continue

                val startMillis = (dayCal.clone() as Calendar).apply {
                    add(Calendar.MINUTE, schedule.startMinutes)
                }.timeInMillis

                val endCal = (dayCal.clone() as Calendar).apply {
                    if (schedule.isOvernight) add(Calendar.DAY_OF_YEAR, 1)
                    add(Calendar.MINUTE, schedule.endMinutes)
                }
                val endMillis = endCal.timeInMillis
                val key = occurrenceKey(schedule.id, endCal, schedule.endMinutes)
                val isDismissed = dismissedKeys.contains(key)

                if (schedule.notifyBeforeMinutes > 0 && !isDismissed) {
                    val preMillis = startMillis - schedule.notifyBeforeMinutes * 60_000L
                    if (preMillis > nowMillis) {
                        val slot = Triple(schedule.id, isoWeekday, "pre")
                        if (scheduledSlots.add(slot)) {
                            events.add(
                                FocusAlarmEvent(
                                    requestCode = requestCodeFor(schedule.id, isoWeekday, "pre"),
                                    action = FocusScheduleAlarmReceiver.ACTION_FOCUS_PRE_START,
                                    triggerAtMillis = preMillis,
                                    scheduleId = schedule.id,
                                    scheduleName = schedule.name,
                                    endAtMillis = endMillis,
                                    minutesBefore = schedule.notifyBeforeMinutes,
                                    occurrenceKey = key,
                                ),
                            )
                        }
                    }
                }

                if (startMillis > nowMillis && !isDismissed) {
                    val slot = Triple(schedule.id, isoWeekday, "start")
                    if (scheduledSlots.add(slot)) {
                        events.add(
                            FocusAlarmEvent(
                                requestCode = requestCodeFor(schedule.id, isoWeekday, "start"),
                                action = FocusScheduleAlarmReceiver.ACTION_FOCUS_START,
                                triggerAtMillis = startMillis,
                                scheduleId = schedule.id,
                                scheduleName = schedule.name,
                                endAtMillis = endMillis,
                                minutesBefore = schedule.notifyBeforeMinutes,
                                occurrenceKey = key,
                            ),
                        )
                    }
                }

                if (endMillis > nowMillis && !isDismissed) {
                    val slot = Triple(schedule.id, isoWeekday, "end")
                    if (scheduledSlots.add(slot)) {
                        events.add(
                            FocusAlarmEvent(
                                requestCode = requestCodeFor(schedule.id, isoWeekday, "end"),
                                action = FocusScheduleAlarmReceiver.ACTION_FOCUS_END,
                                triggerAtMillis = endMillis,
                                scheduleId = schedule.id,
                                scheduleName = schedule.name,
                                endAtMillis = endMillis,
                                minutesBefore = schedule.notifyBeforeMinutes,
                                occurrenceKey = key,
                            ),
                        )
                    }
                }
            }
        }
        return events
    }

    private fun midnightCalendar(nowMillis: Long, timeZone: TimeZone): Calendar {
        return Calendar.getInstance(timeZone).apply {
            timeInMillis = nowMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
    }
}
