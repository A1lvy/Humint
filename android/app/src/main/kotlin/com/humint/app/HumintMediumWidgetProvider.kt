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

class HumintMediumWidgetProvider : HomeWidgetProvider() {

    private data class RowIds(
        val containerId: Int,
        val dotId: Int,
        val titleId: Int,
        val dueId: Int,
    )

    private val rows = listOf(
        RowIds(R.id.widget_row_1, R.id.widget_dot_1, R.id.widget_task_1, R.id.widget_due_1),
        RowIds(R.id.widget_row_2, R.id.widget_dot_2, R.id.widget_task_2, R.id.widget_due_2),
        RowIds(R.id.widget_row_3, R.id.widget_dot_3, R.id.widget_task_3, R.id.widget_due_3),
    )

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        HumintWidgetHelper.handleSystemBroadcast(
            context,
            intent,
            HumintMediumWidgetProvider::class.java,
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
        val topThree = snapshot.deadlines.take(3)
        val hasJson = widgetData.contains("widget_tasks_json")

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_medium).apply {
                setTextViewText(R.id.widget_today_count, "${snapshot.todayCount} hari ini")

                if (snapshot.overdueCount > 0) {
                    setViewVisibility(R.id.widget_overdue_count, View.VISIBLE)
                    setTextViewText(
                        R.id.widget_overdue_count,
                        "${snapshot.overdueCount} telat",
                    )
                } else {
                    setViewVisibility(R.id.widget_overdue_count, View.GONE)
                }

                val launchHomeIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_container, launchHomeIntent)

                if (topThree.isEmpty()) {
                    setViewVisibility(R.id.widget_empty_state, View.VISIBLE)
                    rows.forEach { row ->
                        setViewVisibility(row.containerId, View.GONE)
                    }
                } else {
                    setViewVisibility(R.id.widget_empty_state, View.GONE)
                    rows.forEachIndexed { index, row ->
                        if (index < topThree.size) {
                            val item = topThree[index]
                            val isOverdue = item.dueAtMillis < nowMillis
                            val dueText = if (hasJson) {
                                HumintWidgetHelper.formatDeadline(item.dueAtMillis, nowMillis)
                            } else {
                                widgetData.getString("medium_widget_task_${index + 1}_due", "")
                                    ?.takeIf { it.isNotEmpty() }
                                    ?: HumintWidgetHelper.formatDeadline(item.dueAtMillis, nowMillis)
                            }

                            setViewVisibility(row.containerId, View.VISIBLE)
                            setImageViewBitmap(
                                row.dotId,
                                HumintWidgetHelper.createCircleDotBitmap(item.effectiveColor, 24),
                            )
                            setTextViewText(row.titleId, item.title)
                            setTextViewText(row.dueId, dueText)
                            setTextColor(
                                row.dueId,
                                if (isOverdue) {
                                    HumintWidgetHelper.EMBER_COLOR_INT
                                } else {
                                    HumintWidgetHelper.MUTED_COLOR_INT
                                },
                            )

                            val taskIntent = if (item.id.isNotEmpty() && !item.id.startsWith("fallback-")) {
                                HomeWidgetLaunchIntent.getActivity(
                                    context,
                                    MainActivity::class.java,
                                    Uri.parse("humint://task/${item.id}"),
                                )
                            } else {
                                launchHomeIntent
                            }
                            setOnClickPendingIntent(row.containerId, taskIntent)
                        } else {
                            setViewVisibility(row.containerId, View.GONE)
                        }
                    }
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
