package com.humint.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class HumintSmallWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        HumintWidgetHelper.handleSystemBroadcast(
            context,
            intent,
            HumintSmallWidgetProvider::class.java,
            ::onUpdate,
        )
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val nowMillis = System.currentTimeMillis()
        val snapshot = HumintWidgetHelper.computeSnapshot(widgetData, nowMillis)
        val nearest = snapshot.deadlines.firstOrNull()

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_small).apply {
                setTextViewText(R.id.widget_count, snapshot.todayCount.toString())
                setTextViewText(R.id.widget_title, "tugas hari ini")

                if (snapshot.overdueCount > 0) {
                    setViewVisibility(R.id.widget_overdue_badge, View.VISIBLE)
                    setTextViewText(
                        R.id.widget_overdue_badge,
                        "${snapshot.overdueCount} telat",
                    )
                } else {
                    setViewVisibility(R.id.widget_overdue_badge, View.GONE)
                }

                val launchHomeIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_container, launchHomeIntent)

                if (nearest != null) {
                    val isOverdue = nearest.dueAtMillis < nowMillis
                    val dueLabel = if (widgetData.contains("widget_tasks_json")) {
                        HumintWidgetHelper.formatDeadline(nearest.dueAtMillis, nowMillis)
                    } else {
                        widgetData.getString("small_widget_nearest_due", "")
                            ?.takeIf { it.isNotEmpty() }
                            ?: HumintWidgetHelper.formatDeadline(nearest.dueAtMillis, nowMillis)
                    }

                    setViewVisibility(R.id.widget_nearest_dot, View.VISIBLE)
                    setImageViewBitmap(
                        R.id.widget_nearest_dot,
                        HumintWidgetHelper.createCircleDotBitmap(nearest.effectiveColor, 20),
                    )
                    setTextViewText(R.id.widget_nearest_title, nearest.title)
                    setViewVisibility(R.id.widget_nearest_due, View.VISIBLE)
                    setTextViewText(R.id.widget_nearest_due, dueLabel)
                    setTextColor(
                        R.id.widget_nearest_due,
                        if (isOverdue) {
                            HumintWidgetHelper.EMBER_COLOR_INT
                        } else {
                            HumintWidgetHelper.MUTED_COLOR_INT
                        },
                    )

                    val taskIntent = if (nearest.id.isNotEmpty() && !nearest.id.startsWith("fallback-")) {
                        HomeWidgetLaunchIntent.getActivity(
                            context,
                            MainActivity::class.java,
                            Uri.parse("humint://task/${nearest.id}"),
                        )
                    } else {
                        launchHomeIntent
                    }
                    setOnClickPendingIntent(R.id.widget_nearest_row, taskIntent)
                } else {
                    setViewVisibility(R.id.widget_nearest_dot, View.GONE)
                    setTextViewText(R.id.widget_nearest_title, "Tidak ada tenggat")
                    setViewVisibility(R.id.widget_nearest_due, View.GONE)
                    setOnClickPendingIntent(R.id.widget_nearest_row, launchHomeIntent)
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
