package com.tech.mo7sba

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** 4×1 widget: each button opens the app on one add screen (see handleAppLink). */
class QuickActionsWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val links = mapOf(
            R.id.btn_w_pay to "mo7sba://quick_add_pay",
            R.id.btn_w_gain to "mo7sba://add_gain",
            R.id.btn_w_transfer to "mo7sba://add_transfer",
            R.id.btn_w_voice to "mo7sba://quick_add_voice",
        )
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_quick_actions)
            for ((viewId, link) in links) {
                views.setOnClickPendingIntent(
                    viewId,
                    HomeWidgetLaunchIntent.getActivity(
                        context, MainActivity::class.java, Uri.parse(link)
                    )
                )
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
