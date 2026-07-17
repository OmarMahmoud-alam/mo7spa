package com.tech.mo7sba

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetLaunchIntent

class Mo7sbaWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            // Get the layout
            val views = RemoteViews(context.packageName, R.layout.widget_layout)
            
            // Get data from flutter via SharedPreferences (handled by home_widget)
            val balance = widgetData.getString("total_balance", "0.00")
            
            views.setTextViewText(R.id.tv_balance, balance)
            
            // Set up pending intent for the "Add Transaction" button
            val pendingIntentWithData = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("mo7sba://add_transaction")
            )
            views.setOnClickPendingIntent(R.id.btn_add, pendingIntentWithData)

            // Update the widget
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
