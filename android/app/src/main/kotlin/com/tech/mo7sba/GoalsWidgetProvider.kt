package com.tech.mo7sba

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.util.Calendar

/**
 * 4x3 "أهدافي النهارده" widget. Reads the JSON written by
 * HomeWidgetService.syncGoals (key goals_widget_json): up to 4 goals with
 * emoji, title, streak and a check. Auto money goals show their status text
 * instead of the check. The check runs the Dart background callback
 * (mo7sba://goal_done?id=...) which queues the tap in shared storage and
 * redraws the widget; the app merges the queue into the goals on start/resume.
 * Tapping a title opens the goal page (mo7sba://goal?id=...).
 */
class GoalsWidgetProvider : HomeWidgetProvider() {

    private val rows = intArrayOf(R.id.goal_row_0, R.id.goal_row_1, R.id.goal_row_2, R.id.goal_row_3)
    private val emojis = intArrayOf(R.id.goal_emoji_0, R.id.goal_emoji_1, R.id.goal_emoji_2, R.id.goal_emoji_3)
    private val opens = intArrayOf(R.id.goal_open_0, R.id.goal_open_1, R.id.goal_open_2, R.id.goal_open_3)
    private val titles = intArrayOf(R.id.goal_title_0, R.id.goal_title_1, R.id.goal_title_2, R.id.goal_title_3)
    private val subs = intArrayOf(R.id.goal_sub_0, R.id.goal_sub_1, R.id.goal_sub_2, R.id.goal_sub_3)
    private val checks = intArrayOf(R.id.goal_check_0, R.id.goal_check_1, R.id.goal_check_2, R.id.goal_check_3)
    private val checkIcons = intArrayOf(R.id.goal_check_icon_0, R.id.goal_check_icon_1, R.id.goal_check_icon_2, R.id.goal_check_icon_3)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val data = try {
            widgetData.getString("goals_widget_json", null)?.let { JSONObject(it) }
        } catch (_: Exception) {
            null
        }
        val stale = data == null || data.optString("day") != todayKey()

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_goals)
            val openGoals = HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, Uri.parse("mo7sba://goals")
            )
            views.setOnClickPendingIntent(R.id.w_root, openGoals)

            if (data == null || stale) {
                views.setTextViewText(R.id.goals_count, "")
                views.setTextViewText(
                    R.id.goals_empty,
                    if (data == null) "ضيف أهدافك من التطبيق" else "افتح التطبيق عشان تحدّث أهداف النهارده"
                )
                views.setViewVisibility(R.id.goals_empty, View.VISIBLE)
                for (i in rows.indices) views.setViewVisibility(rows[i], View.GONE)
                appWidgetManager.updateAppWidget(appWidgetId, views)
                continue
            }

            val items = data.optJSONArray("items")
            val count = items?.length() ?: 0
            views.setTextViewText(R.id.goals_count, data.optString("header"))
            views.setViewVisibility(R.id.goals_empty, if (count == 0) View.VISIBLE else View.GONE)

            for (i in rows.indices) {
                if (items == null || i >= count) {
                    views.setViewVisibility(rows[i], View.GONE)
                    continue
                }
                val item = items.getJSONObject(i)
                val id = item.optString("id")
                val done = item.optBoolean("done")
                val auto = item.optBoolean("auto")
                val streak = item.optInt("streak")
                val status = item.optString("status")

                views.setViewVisibility(rows[i], View.VISIBLE)
                views.setTextViewText(emojis[i], item.optString("emoji", "🎯"))
                views.setTextViewText(titles[i], item.optString("title"))
                val sub = if (auto && status.isNotEmpty()) {
                    status
                } else if (streak > 0) {
                    "🔥 $streak"
                } else {
                    ""
                }
                views.setTextViewText(subs[i], sub)
                views.setViewVisibility(subs[i], if (sub.isEmpty()) View.GONE else View.VISIBLE)
                views.setTextColor(
                    subs[i],
                    context.getColor(
                        if (auto && item.optString("state") == "broken") R.color.w_late
                        else R.color.w_text_secondary
                    )
                )
                views.setOnClickPendingIntent(
                    opens[i],
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("mo7sba://goal?id=" + Uri.encode(id))
                    )
                )

                if (auto) {
                    views.setViewVisibility(checks[i], View.GONE)
                } else {
                    views.setViewVisibility(checks[i], View.VISIBLE)
                    // Done goals keep a filled, non-interactive check.
                    views.setInt(
                        checkIcons[i],
                        "setImageAlpha",
                        if (done) 255 else 110
                    )
                    if (!done) {
                        views.setOnClickPendingIntent(
                            checks[i],
                            HomeWidgetBackgroundIntent.getBroadcast(
                                context,
                                Uri.parse("mo7sba://goal_done?id=" + Uri.encode(id))
                            )
                        )
                    } else {
                        views.setOnClickPendingIntent(checks[i], openGoals)
                    }
                }
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun todayKey(): String {
        val c = Calendar.getInstance()
        return String.format(
            "%04d-%02d-%02d",
            c.get(Calendar.YEAR),
            c.get(Calendar.MONTH) + 1,
            c.get(Calendar.DAY_OF_MONTH)
        )
    }
}
