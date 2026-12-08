package com.humint.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class FocusScheduleEngineTest {
    private val tz = TimeZone.getTimeZone("Asia/Jakarta")

    private fun millisAt(year: Int, month: Int, day: Int, hour: Int, minute: Int): Long {
        return Calendar.getInstance(tz).apply {
            set(year, month - 1, day, hour, minute, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
    }

    private fun mondaySchedule(
        id: String = "sched-mon",
        isEnabled: Boolean = true,
        startMinutes: Int = 19 * 60,
        endMinutes: Int = 21 * 60,
        daysMask: Int = 1, // Monday only (bit 0)
        notifyBeforeMinutes: Int = 5,
    ): StoredFocusSchedule {
        return StoredFocusSchedule(
            id = id,
            name = "Belajar Senin",
            daysMask = daysMask,
            startMinutes = startMinutes,
            endMinutes = endMinutes,
            isEnabled = isEnabled,
            notifyBeforeMinutes = notifyBeforeMinutes,
            blockedPackages = setOf("com.instagram.android"),
            allowedPackages = setOf("com.whatsapp"),
        )
    }

    @Test
    fun weeklyOneDayScheduleRollsOverToNextWeekWithoutDuplicates() {
        // 2026-12-07 is Monday; at 21:05 Monday's session already ended.
        val now = millisAt(2026, 12, 7, 21, 5)
        val events = FocusScheduleEngine.collectUpcomingAlarmEvents(
            schedules = listOf(mondaySchedule()),
            nowMillis = now,
            timeZone = tz,
        )

        // Must schedule next Monday (2026-12-14) pre, start, end — exactly 3 events.
        assertEquals(3, events.size)
        val nextMondayStart = millisAt(2026, 12, 14, 19, 0)
        val startEvent = events.first { it.action == FocusScheduleAlarmReceiver.ACTION_FOCUS_START }
        assertEquals(nextMondayStart, startEvent.triggerAtMillis)
    }

    @Test
    fun overnightSessionRecoversEndAlarmAfterMidnight() {
        // Friday (bit 4 -> 16): 22:00 -> 05:00
        val overnight = StoredFocusSchedule(
            id = "sched-night",
            name = "Fokus Malam",
            daysMask = 16,
            startMinutes = 22 * 60,
            endMinutes = 5 * 60,
            isEnabled = true,
            notifyBeforeMinutes = 5,
            blockedPackages = setOf("com.zhiliaoapp.musically"),
            allowedPackages = emptySet(),
        )
        // Sync happens on Saturday 2026-12-12 at 01:00.
        val sat0100 = millisAt(2026, 12, 12, 1, 0)
        val events = FocusScheduleEngine.collectUpcomingAlarmEvents(
            schedules = listOf(overnight),
            nowMillis = sat0100,
            timeZone = tz,
        )

        val expectedSat0500 = millisAt(2026, 12, 12, 5, 0)
        val recoveryEnd = events.firstOrNull {
            it.action == FocusScheduleAlarmReceiver.ACTION_FOCUS_END &&
                it.triggerAtMillis == expectedSat0500
        }
        assertNotNull(recoveryEnd)
    }

    @Test
    fun staleStartAlarmRejectedForDeletedDisabledDismissedOrOutOfWindow() {
        val monday1930 = millisAt(2026, 12, 7, 19, 30)
        val enabled = mondaySchedule(isEnabled = true)
        val disabled = mondaySchedule(isEnabled = false)

        // Deleted (not in list)
        assertNull(FocusScheduleEngine.validateStartAlarm(emptyList(), "sched-mon", monday1930, emptySet(), tz))
        // Disabled
        assertNull(FocusScheduleEngine.validateStartAlarm(listOf(disabled), "sched-mon", monday1930, emptySet(), tz))
        // Out of window (Monday 14:00)
        val monday1400 = millisAt(2026, 12, 7, 14, 0)
        assertNull(FocusScheduleEngine.validateStartAlarm(listOf(enabled), "sched-mon", monday1400, emptySet(), tz))

        // Valid inside window
        val match = FocusScheduleEngine.validateStartAlarm(listOf(enabled), "sched-mon", monday1930, emptySet(), tz)
        assertNotNull(match)

        // Dismissed for this occurrence -> rejected, while next Monday still works!
        val dismissed = setOf(match!!.occurrenceKey)
        assertNull(FocusScheduleEngine.validateStartAlarm(listOf(enabled), "sched-mon", monday1930, dismissed, tz))
        val nextMon1900 = millisAt(2026, 12, 14, 19, 0)
        assertNotNull(FocusScheduleEngine.validateStartAlarm(listOf(enabled), "sched-mon", nextMon1900, dismissed, tz))
    }

    @Test
    fun staleEndAlarmCannotTerminateManualOrDifferentScheduleSession() {
        // Manual session active
        assertFalse(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = false,
                activeScheduleId = null,
                intentScheduleId = "sched-mon",
            ),
        )
        // Different schedule active
        assertFalse(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-other",
                intentScheduleId = "sched-mon",
            ),
        )
        // Matching automatic session
        assertTrue(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-mon",
                intentScheduleId = "sched-mon",
            ),
        )
    }

    @Test
    fun endAlarmHandlesRawBoundaryWithinToleranceAndRejectsEarlyStaleAlarm() {
        val scheduledEnd = millisAt(2026, 12, 7, 21, 0)

        // Exact boundary (now == endEpochMs), delayed arrival, and within 2-min tolerance succeed.
        assertTrue(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-mon",
                intentScheduleId = "sched-mon",
                activeEndEpochMs = scheduledEnd,
                nowMillis = scheduledEnd,
            ),
        )
        assertTrue(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-mon",
                intentScheduleId = "sched-mon",
                activeEndEpochMs = scheduledEnd,
                nowMillis = scheduledEnd + 15_000L,
            ),
        )
        assertTrue(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-mon",
                intentScheduleId = "sched-mon",
                activeEndEpochMs = scheduledEnd,
                nowMillis = scheduledEnd - 60_000L,
            ),
        )

        // Schedule was extended by 1 hour -> stale old alarm fires 1 hour early -> MUST reject.
        val extendedEnd = millisAt(2026, 12, 7, 22, 0)
        assertFalse(
            FocusScheduleEngine.shouldHandleEndAlarm(
                isActive = true,
                activeWasAutomatic = true,
                activeScheduleId = "sched-mon",
                intentScheduleId = "sched-mon",
                activeEndEpochMs = extendedEnd,
                nowMillis = scheduledEnd,
            ),
        )
    }

    @Test
    fun preStartAlarmValidatorRejectsObsoleteMismatchDisabledAndAcceptsMidnightCrossing() {
        val schedule = mondaySchedule(startMinutes = 19 * 60, endMinutes = 21 * 60, notifyBeforeMinutes = 5)
        val expectedKey = "sched-mon|2026-12-7|1260"

        // Valid at 18:55 (exact pre-start) and 18:58 (3 min delayed)
        assertNotNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 18, 55),
                timeZone = tz,
            ),
        )
        assertNotNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 18, 58),
                timeZone = tz,
            ),
        )

        // Obsolete: > 5 min late (at 19:01, already past startMinutes) or way too early (14:00)
        assertNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 19, 1),
                timeZone = tz,
            ),
        )
        assertNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 14, 0),
                timeZone = tz,
            ),
        )

        // Occurrence mismatch after schedule endMinutes edited
        val editedSchedule = mondaySchedule(startMinutes = 19 * 60, endMinutes = 22 * 60, notifyBeforeMinutes = 5)
        assertNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(editedSchedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 18, 55),
                timeZone = tz,
            ),
        )

        // Disabled or dismissed -> rejected
        assertNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule.copy(isEnabled = false)),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 18, 55),
                timeZone = tz,
            ),
        )
        assertNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(schedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = expectedKey,
                nowMillis = millisAt(2026, 12, 7, 18, 55),
                dismissedKeys = setOf(expectedKey),
                timeZone = tz,
            ),
        )

        // Post-midnight start (Monday 00:02 with 10 min notifyBefore -> Sunday 23:52)
        val midnightSchedule = mondaySchedule(startMinutes = 2, endMinutes = 60, notifyBeforeMinutes = 10)
        val sun2352 = millisAt(2026, 12, 6, 23, 52)
        assertNotNull(
            FocusScheduleEngine.validatePreStartAlarm(
                schedules = listOf(midnightSchedule),
                scheduleId = "sched-mon",
                intentOccurrenceKey = "sched-mon|2026-12-7|60",
                nowMillis = sun2352,
                timeZone = tz,
            ),
        )
    }

    @Test
    fun foregroundTrackerHandlesScreenLockPauseAndSilentBalBackoff() {
        val tracker = FocusForegroundTracker()

        // Blocked app opens at t=10_000 -> first launch + increment attempt
        tracker.onForegroundEvent("com.instagram.android")
        val first = tracker.evaluateBlockedPackage("com.instagram.android", nowMs = 10_000L)
        assertTrue(first.shouldLaunchShield)
        assertTrue(first.shouldIncrementAttempts)
        assertFalse(first.markShieldLaunchBlocked)

        // Screen locks -> clears foreground, prevents false launches, unlock asks for refresh
        tracker.onScreenInactiveOrLocked()
        assertNull(tracker.currentForegroundPackage)
        assertTrue(tracker.wasScreenOffOrLocked)
        assertTrue(tracker.onScreenInteractiveAndUnlocked())
        assertFalse(tracker.onScreenInteractiveAndUnlocked())

        // ACTIVITY_PAUSED clears foreground when same package pauses
        tracker.onForegroundEvent("com.instagram.android")
        tracker.onBackgroundOrPauseEvent("com.instagram.android")
        assertNull(tracker.currentForegroundPackage)

        // Simulate silent BAL denial where com.instagram.android remains in foreground
        val balTracker = FocusForegroundTracker()
        balTracker.onForegroundEvent("com.instagram.android")
        val d1 = balTracker.evaluateBlockedPackage("com.instagram.android", nowMs = 1_000L)
        assertTrue(d1.shouldLaunchShield)
        assertTrue(d1.shouldIncrementAttempts)

        // At 3_000ms (2s elapsed < 3s backoff) -> throttled
        val throttled = balTracker.evaluateBlockedPackage("com.instagram.android", nowMs = 3_000L)
        assertFalse(throttled.shouldLaunchShield)

        // At 4_500ms (3.5s elapsed >= 3s backoff) -> retry WITHOUT inflating attempt count
        val d2 = balTracker.evaluateBlockedPackage("com.instagram.android", nowMs = 4_500L)
        assertTrue(d2.shouldLaunchShield)
        assertFalse(d2.shouldIncrementAttempts)
        assertFalse(d2.markShieldLaunchBlocked)

        // At 10_600ms (6.1s >= 6s backoff) -> 3rd unconfirmed attempt marks shield_launch_blocked
        val d3 = balTracker.evaluateBlockedPackage("com.instagram.android", nowMs = 10_600L)
        assertTrue(d3.shouldLaunchShield)
        assertFalse(d3.shouldIncrementAttempts)
        assertTrue(d3.markShieldLaunchBlocked)

        // Switching to Humint resets consecutive counter
        balTracker.onForegroundEvent("com.humint.app")
        assertEquals(0, balTracker.consecutiveUnconfirmedLaunches)
    }

    @Test
    fun packageMatcherNormalizesCasesHandlesTikTokAliasesAndRespectsExceptions() {
        // Selecting TikTok preset (com.zhiliaoapp.musically) must also block SEA/ID TikTok.
        assertTrue(
            FocusPackageMatcher.shouldBlock(
                packageName = "com.ss.android.ugc.trill",
                blockedPackages = setOf("com.zhiliaoapp.musically"),
                allowedPackages = emptySet(),
                isSystemSafe = false,
            ),
        )
        // Selecting SEA/ID TikTok also blocks musically + handles case/whitespace for Snapchat.
        assertTrue(
            FocusPackageMatcher.shouldBlock(
                packageName = " com.snapchat.android ",
                blockedPackages = setOf("COM.SNAPCHAT.ANDROID", "com.ss.android.ugc.trill"),
                allowedPackages = emptySet(),
                isSystemSafe = false,
            ),
        )
        // Explicit exception overrides both exact and regional aliases.
        assertFalse(
            FocusPackageMatcher.shouldBlock(
                packageName = "com.ss.android.ugc.trill",
                blockedPackages = setOf("com.zhiliaoapp.musically"),
                allowedPackages = setOf("com.zhiliaoapp.musically"),
                isSystemSafe = false,
            ),
        )
        // System-safe package (launcher/Humint) is never blocked even if listed.
        assertFalse(
            FocusPackageMatcher.shouldBlock(
                packageName = "com.miui.home",
                blockedPackages = setOf("com.miui.home"),
                allowedPackages = emptySet(),
                isSystemSafe = true,
            ),
        )
    }

    @Test
    fun overlayTrackerHandlesSteadyOverlayAndHomeDismissGrace() {
        val tracker = FocusForegroundTracker()

        // First detection of TikTok -> attach overlay + increment attempts
        tracker.onForegroundEvent("com.ss.android.ugc.trill")
        val first = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = false,
            nowMs = 1_000L,
        )
        assertTrue(first.shouldLaunchShield)
        assertTrue(first.shouldIncrementAttempts)

        // Next 500ms poll while overlay is already attached -> no duplicate attach or increment
        val steady = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = true,
            nowMs = 1_500L,
        )
        assertFalse(steady.shouldLaunchShield)
        assertFalse(steady.shouldIncrementAttempts)

        // User taps "Ke Layar Utama" -> short grace window prevents flicker before launcher resumes
        tracker.onOverlayDismissedToHome("com.ss.android.ugc.trill", nowMs = 2_000L)
        val duringGrace = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = false,
            nowMs = 2_600L,
        )
        assertFalse(duringGrace.shouldLaunchShield)

        // Switching to another app clears grace; reopening TikTok triggers block immediately
        tracker.onForegroundEvent("com.miui.home")
        tracker.onForegroundEvent("com.ss.android.ugc.trill")
        val reopened = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = false,
            nowMs = 2_800L,
        )
        assertTrue(reopened.shouldLaunchShield)
        assertTrue(reopened.shouldIncrementAttempts)
    }

    @Test
    fun shieldActivityHandoffPreventsDuplicateTriggerAndAllowsCleanReblockAfterHome() {
        val tracker = FocusForegroundTracker()

        // TikTok enters foreground -> initial block triggers
        tracker.onForegroundEvent("com.ss.android.ugc.trill")
        val initial = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = false,
            nowMs = 1_000L,
        )
        assertTrue(initial.shouldLaunchShield)
        assertTrue(initial.shouldIncrementAttempts)

        // FocusShieldActivity takes foreground (evicting TikTok) and dismisses overlay
        tracker.onForegroundEvent("com.humint.app")
        assertEquals(0, tracker.consecutiveUnconfirmedLaunches)

        // If TikTok is polled again while FocusShieldActivity is active -> suppressed cleanly
        tracker.onForegroundEvent("com.ss.android.ugc.trill")
        val duringActiveShield = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = true,
            nowMs = 1_400L,
        )
        assertFalse(duringActiveShield.shouldLaunchShield)
        assertFalse(duringActiveShield.shouldIncrementAttempts)

        // User leaves to Home, then reopens TikTok -> fresh block + increment fires cleanly
        tracker.onForegroundEvent("com.miui.home")
        tracker.onForegroundEvent("com.ss.android.ugc.trill")
        val reblocked = tracker.evaluateOverlayBlock(
            packageName = "com.ss.android.ugc.trill",
            isOverlayAlreadyShowingForPackage = false,
            nowMs = 3_000L,
        )
        assertTrue(reblocked.shouldLaunchShield)
        assertTrue(reblocked.shouldIncrementAttempts)
    }

    @Test
    fun systemSafelistProtectsEssentialPackagesFromLockout() {
        val essentialPackages = listOf(
            "com.humint.app",
            "com.google.android.dialer",
            "com.android.incallui",
            "com.android.emergency",
            "com.android.systemui",
            "com.custom.home",
            "com.android.settings",
            "com.google.android.packageinstaller",
            "com.google.android.permissioncontroller",
            "com.miui.securitycenter",
        )

        for (pkg in essentialPackages) {
            val isSafe = FocusPackageMatcher.isKnownSystemSafePackage(
                packageName = pkg,
                selfPackageName = "com.humint.app",
                defaultLauncherPackage = "com.custom.home",
            )
            assertTrue("Expected $pkg to be protected by system safelist", isSafe)
            assertFalse(
                FocusPackageMatcher.shouldBlock(
                    packageName = pkg,
                    blockedPackages = essentialPackages.toSet(),
                    allowedPackages = emptySet(),
                    isSystemSafe = isSafe,
                ),
            )
        }

        assertFalse(
            FocusPackageMatcher.isKnownSystemSafePackage(
                packageName = "com.ss.android.ugc.trill",
                selfPackageName = "com.humint.app",
                defaultLauncherPackage = "com.custom.home",
            ),
        )
    }

    @Test
    fun overlappingSchedulesHandOffCleanlyWhenFirstScheduleEnds() {
        val schedA = StoredFocusSchedule(
            id = "sched-a",
            name = "Belajar A",
            daysMask = 1,
            startMinutes = 19 * 60,
            endMinutes = 20 * 60,
            isEnabled = true,
            notifyBeforeMinutes = 5,
            blockedPackages = setOf("com.instagram.android"),
            allowedPackages = emptySet(),
        )
        val schedB = StoredFocusSchedule(
            id = "sched-b",
            name = "Belajar B",
            daysMask = 1,
            startMinutes = 19 * 60 + 30,
            endMinutes = 21 * 60,
            isEnabled = true,
            notifyBeforeMinutes = 5,
            blockedPackages = setOf("com.ss.android.ugc.trill"),
            allowedPackages = emptySet(),
        )
        val at2000 = millisAt(2026, 12, 7, 20, 0)

        // When sched-a ends at 20:00, excluding sched-a hands off cleanly to sched-b.
        val next = FocusScheduleEngine.findActiveSchedule(
            schedules = listOf(schedA, schedB),
            nowMillis = at2000,
            timeZone = tz,
            excludeScheduleId = "sched-a",
        )
        assertNotNull(next)
        assertEquals("sched-b", next!!.id)
    }
}
