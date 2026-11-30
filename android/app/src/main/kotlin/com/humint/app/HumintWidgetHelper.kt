package com.humint.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.max

data class WidgetTaskItem(
    val id: String,
    val title: String,
    val dueAtMillis: Long,
    val priority: Int,
    val createdAtMillis: Long,
    val subjectName: String?,
    val subjectColor: Int?,
) {
    val effectiveColor: Int
        get() = subjectColor ?: HumintWidgetHelper.NEUTRAL_COLOR_INT
}

data class WidgetComputedSnapshot(
    val todayCount: Int,
    val overdueCount: Int,
    val deadlines: List<WidgetTaskItem>,
)

object HumintWidgetHelper {
    const val NEUTRAL_COLOR_INT: Int = 0xFF8A949E.toInt()
    const val EMBER_COLOR_INT: Int = 0xFFFF6B35.toInt()
    const val MUTED_COLOR_INT: Int = 0xFF9AA4AD.toInt()

    private val SHORT_MONTHS = arrayOf(
        "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
        "Jul", "Agu", "Sep", "Okt", "Nov", "Des"
    )

    private val SYSTEM_REFRESH_ACTIONS = setOf(
        Intent.ACTION_BOOT_COMPLETED,
        Intent.ACTION_TIME_CHANGED,
        Intent.ACTION_TIMEZONE_CHANGED,
        Intent.ACTION_DATE_CHANGED,
        Intent.ACTION_MY_PACKAGE_REPLACED,
    )

    fun computeSnapshot(
        widgetData: SharedPreferences,
        nowMillis: Long = System.currentTimeMillis(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): WidgetComputedSnapshot {
        val rawJson = widgetData.getString("widget_tasks_json", null)
        if (rawJson != null) {
            return computeSnapshotFromJson(rawJson, nowMillis, timeZone)
        }
        return computeFallbackSnapshot(widgetData, nowMillis)
    }

    fun computeSnapshotFromJson(
        rawJson: String,
        nowMillis: Long = System.currentTimeMillis(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): WidgetComputedSnapshot {
        val parsedById = LinkedHashMap<String, WidgetTaskItem>()
        try {
            val array = JSONArray(rawJson)
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                val id = obj.optString("id", "").trim()
                val title = obj.optString("title", "").trim()
                if (id.isEmpty() || title.isEmpty() || !obj.has("dueAtMillis")) {
                    continue
                }
                val dueAtMillis = obj.optLong("dueAtMillis", Long.MIN_VALUE)
                if (dueAtMillis == Long.MIN_VALUE) continue

                val priority = obj.optInt("priority", 0)
                val createdAtMillis = obj.optLong("createdAtMillis", 0L)
                val subjectName = if (obj.isNull("subjectName")) {
                    null
                } else {
                    obj.optString("subjectName", "").ifEmpty { null }
                }
                val subjectColor = if (obj.isNull("subjectColor")) {
                    null
                } else {
                    obj.optLong("subjectColor", NEUTRAL_COLOR_INT.toLong()).toInt()
                }

                parsedById[id] = WidgetTaskItem(
                    id = id,
                    title = title,
                    dueAtMillis = dueAtMillis,
                    priority = priority,
                    createdAtMillis = createdAtMillis,
                    subjectName = subjectName,
                    subjectColor = subjectColor,
                )
            }
        } catch (_: Exception) {
            return WidgetComputedSnapshot(0, 0, emptyList())
        }

        val nowCal = Calendar.getInstance(timeZone).apply { timeInMillis = nowMillis }
        val nowYear = nowCal.get(Calendar.YEAR)
        val nowDayOfYear = nowCal.get(Calendar.DAY_OF_YEAR)

        var todayCount = 0
        var overdueCount = 0
        val dueCal = Calendar.getInstance(timeZone)

        for (item in parsedById.values) {
            dueCal.timeInMillis = item.dueAtMillis
            if (dueCal.get(Calendar.YEAR) == nowYear &&
                dueCal.get(Calendar.DAY_OF_YEAR) == nowDayOfYear
            ) {
                todayCount++
            }
            if (item.dueAtMillis < nowMillis) {
                overdueCount++
            }
        }

        val sorted = parsedById.values.sortedWith { a, b ->
            val aOverdue = a.dueAtMillis < nowMillis
            val bOverdue = b.dueAtMillis < nowMillis
            if (aOverdue != bOverdue) {
                return@sortedWith if (aOverdue) -1 else 1
            }

            // Overdue: most recently overdue first (dueAt descending).
            // Upcoming: chronological order (dueAt ascending).
            val dueCompare = if (aOverdue) {
                b.dueAtMillis.compareTo(a.dueAtMillis)
            } else {
                a.dueAtMillis.compareTo(b.dueAtMillis)
            }
            if (dueCompare != 0) return@sortedWith dueCompare

            val priorityCompare = b.priority.compareTo(a.priority)
            if (priorityCompare != 0) return@sortedWith priorityCompare

            val createdCompare = a.createdAtMillis.compareTo(b.createdAtMillis)
            if (createdCompare != 0) return@sortedWith createdCompare

            a.id.compareTo(b.id)
        }

        return WidgetComputedSnapshot(
            todayCount = todayCount,
            overdueCount = overdueCount,
            deadlines = sorted,
        )
    }

    private fun computeFallbackSnapshot(
        widgetData: SharedPreferences,
        nowMillis: Long,
    ): WidgetComputedSnapshot {
        val todayCount = if (widgetData.contains("medium_widget_today_count")) {
            widgetData.getInt("medium_widget_today_count", 0)
        } else {
            widgetData.getInt("small_widget_task_count", 0)
        }
        val overdueCount = if (widgetData.contains("medium_widget_overdue_count")) {
            widgetData.getInt("medium_widget_overdue_count", 0)
        } else {
            widgetData.getInt("small_widget_overdue_count", 0)
        }

        val items = mutableListOf<WidgetTaskItem>()
        for (i in 1..3) {
            val title = widgetData.getString("medium_widget_task_$i", "") ?: ""
            if (title.isEmpty()) continue
            val id = widgetData.getString("medium_widget_task_${i}_id", "") ?: ""
            val color = if (widgetData.contains("medium_widget_task_${i}_color")) {
                widgetData.getInt("medium_widget_task_${i}_color", NEUTRAL_COLOR_INT)
            } else {
                NEUTRAL_COLOR_INT
            }
            val isOverdue = widgetData.getBoolean("medium_widget_task_${i}_overdue", false)
            items.add(
                WidgetTaskItem(
                    id = id.ifEmpty { "fallback-$i" },
                    title = title,
                    dueAtMillis = if (isOverdue) nowMillis - 60_000L else nowMillis + 60_000L,
                    priority = 0,
                    createdAtMillis = i.toLong(),
                    subjectName = widgetData.getString("medium_widget_task_${i}_subject", null),
                    subjectColor = color,
                )
            )
        }

        return WidgetComputedSnapshot(
            todayCount = todayCount,
            overdueCount = overdueCount,
            deadlines = items,
        )
    }

    fun formatDeadline(
        dueAtMillis: Long,
        nowMillis: Long = System.currentTimeMillis(),
        timeZone: TimeZone = TimeZone.getDefault(),
    ): String {
        val nowCal = Calendar.getInstance(timeZone).apply { timeInMillis = nowMillis }
        val dueCal = Calendar.getInstance(timeZone).apply { timeInMillis = dueAtMillis }

        val nowDay = startOfDayMillis(nowCal, timeZone)
        val dueDay = startOfDayMillis(dueCal, timeZone)
        val dayDiff = ((dueDay - nowDay) / 86_400_000L).toInt()

        val clock = String.format(
            Locale.US,
            "%02d.%02d",
            dueCal.get(Calendar.HOUR_OF_DAY),
            dueCal.get(Calendar.MINUTE),
        )

        if (dueAtMillis < nowMillis) {
            val diffMinutes = ((nowMillis - dueAtMillis) / 60_000L).coerceAtLeast(0L)
            if (diffMinutes < 60L) {
                return "Terlambat $diffMinutes menit"
            }
            val diffHours = (nowMillis - dueAtMillis) / 3_600_000L
            if (diffHours < 24L && dayDiff == 0) {
                return "Terlambat $diffHours jam"
            }
            val overdueDays = max(1, -dayDiff)
            return "Terlambat $overdueDays hari"
        }

        val minutesLeft = (dueAtMillis - nowMillis) / 60_000L
        if (minutesLeft < 60L) {
            return "$minutesLeft menit lagi"
        }

        return when (dayDiff) {
            0 -> "Hari ini, $clock"
            1 -> "Besok, $clock"
            else -> {
                val monthIdx = dueCal.get(Calendar.MONTH).coerceIn(0, 11)
                val day = dueCal.get(Calendar.DAY_OF_MONTH)
                "$day ${SHORT_MONTHS[monthIdx]}, $clock"
            }
        }
    }

    private fun startOfDayMillis(cal: Calendar, timeZone: TimeZone): Long {
        val copy = Calendar.getInstance(timeZone).apply {
            set(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH), 0, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return copy.timeInMillis
    }

    fun createCircleDotBitmap(colorInt: Int, sizePx: Int = 24): Bitmap {
        val opaqueColor = if ((colorInt ushr 24) == 0) {
            colorInt or 0xFF000000.toInt()
        } else {
            colorInt
        }
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = opaqueColor
            style = Paint.Style.FILL
        }
        val radius = sizePx / 2f
        canvas.drawCircle(radius, radius, radius, paint)
        return bitmap
    }

    fun handleSystemBroadcast(
        context: Context,
        intent: Intent?,
        providerClass: Class<*>,
        updater: (Context, AppWidgetManager, IntArray, SharedPreferences) -> Unit,
    ): Boolean {
        val action = intent?.action ?: return false
        if (action !in SYSTEM_REFRESH_ACTIONS) return false

        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, providerClass))
        if (ids.isNotEmpty()) {
            val widgetData = HomeWidgetPlugin.getData(context)
            updater(context, manager, ids, widgetData)
        }
        return true
    }
}
