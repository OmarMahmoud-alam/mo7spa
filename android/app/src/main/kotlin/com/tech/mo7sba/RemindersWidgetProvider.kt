package com.tech.mo7sba

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.TimeZone

/**
 * 4×2 widget: the next three reminders (written by HomeWidgetService.syncReminders).
 * Due dates are stored as epoch days so "in N days" stays right without the app
 * running. The ✓ opens the app, which marks the reminder done.
 */
class RemindersWidgetProvider : HomeWidgetProvider() {

    private val rows = arrayOf(R.id.reminder_row_0, R.id.reminder_row_1, R.id.reminder_row_2)
    private val titles = arrayOf(R.id.reminder_title_0, R.id.reminder_title_1, R.id.reminder_title_2)
    private val whens = arrayOf(R.id.reminder_when_0, R.id.reminder_when_1, R.id.reminder_when_2)
    private val dones = arrayOf(R.id.reminder_done_0, R.id.reminder_done_1, R.id.reminder_done_2)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val now = System.currentTimeMillis()
        val today = (now + TimeZone.getDefault().getOffset(now)) / 86_400_000L

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_reminders)
            val openApp = HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, Uri.parse("mo7sba://reminders")
            )
            views.setOnClickPendingIntent(R.id.w_root, openApp)

            var shown = 0
            for (i in 0..2) {
                val id = widgetData.getString("reminder_${i}_id", null)
                val title = widgetData.getString("reminder_${i}_title", null)
                val due = widgetData.getString("reminder_${i}_day", null)?.toLongOrNull()
                if (id == null || title == null || due == null) {
                    views.setViewVisibility(rows[i], View.GONE)
                    continue
                }
                shown++
                val days = due - today
                views.setViewVisibility(rows[i], View.VISIBLE)
                views.setTextViewText(titles[i], title)
                views.setTextViewText(whens[i], label(days))
                views.setTextColor(
                    whens[i],
                    context.getColor(
                        when {
                            days < 0 -> R.color.w_late
                            days == 0L -> R.color.w_today
                            else -> R.color.w_text_secondary
                        }
                    )
                )
                views.setOnClickPendingIntent(rows[i], openApp)
                views.setOnClickPendingIntent(
                    dones[i],
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("mo7sba://reminder_done?id=" + Uri.encode(id))
                    )
                )
            }
            views.setViewVisibility(R.id.reminders_empty, if (shown == 0) View.VISIBLE else View.GONE)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun label(days: Long): String = when {
        days < -1 -> "متأخر ${-days} أيام"
        days == -1L -> "متأخر يوم"
        days == 0L -> "النهارده"
        days == 1L -> "بكره"
        days == 2L -> "بعد يومين"
        else -> "بعد $days أيام"
    }
}
