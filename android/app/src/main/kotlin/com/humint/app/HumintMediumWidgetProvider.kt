package com.humint.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class HumintMediumWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_medium).apply {
                val todayCount = widgetData.getInt("medium_widget_today_count", 0)
                val overdueCount = widgetData.getInt("medium_widget_overdue_count", 0)
                val task1 = widgetData.getString("medium_widget_task_1", "") ?: ""
                val task2 = widgetData.getString("medium_widget_task_2", "") ?: ""
                val task3 = widgetData.getString("medium_widget_task_3", "") ?: ""

                setTextViewText(R.id.widget_today_count, "$todayCount hari ini")
                setTextViewText(R.id.widget_overdue_count, if (overdueCount > 0) "$overdueCount telat" else "")
                setTextViewText(R.id.widget_task_1, if (task1.isNotEmpty()) "• $task1" else "Tidak ada tugas mendesak")
                setTextViewText(R.id.widget_task_2, if (task2.isNotEmpty()) "• $task2" else "")
                setTextViewText(R.id.widget_task_3, if (task3.isNotEmpty()) "• $task3" else "")

                val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java
                )
                setOnClickPendingIntent(R.id.widget_container, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
