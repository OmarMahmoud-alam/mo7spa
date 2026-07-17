package com.tech.mo7sba

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

class Mo7sbaWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_KEYPAD = "com.tech.mo7sba.ACTION_KEYPAD"
        const val ACTION_CATEGORY = "com.tech.mo7sba.ACTION_CATEGORY"
        const val EXTRA_KEY = "key"
        const val EXTRA_CATEGORY_ID = "category_id"
        const val EXTRA_CATEGORY_NAME = "category_name"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences("Mo7sbaDraft", Context.MODE_PRIVATE)
        var shouldUpdate = false

        when (intent.action) {
            ACTION_KEYPAD -> {
                val key = intent.getStringExtra(EXTRA_KEY) ?: return
                var draftAmount = prefs.getString("draft_amount", "0") ?: "0"

                if (key == "C") {
                    draftAmount = "0"
                } else {
                    if (draftAmount == "0") {
                        draftAmount = key
                    } else if (draftAmount.length < 8) {
                        draftAmount += key
                    }
                }

                prefs.edit().putString("draft_amount", draftAmount).apply()
                shouldUpdate = true
            }
            ACTION_CATEGORY -> {
                val catId = intent.getStringExtra(EXTRA_CATEGORY_ID) ?: return
                val catName = intent.getStringExtra(EXTRA_CATEGORY_NAME) ?: return
                prefs.edit()
                    .putString("draft_category_id", catId)
                    .putString("draft_category_name", catName)
                    .apply()
                shouldUpdate = true
            }
            "com.tech.mo7sba.ACTION_SAVE" -> {
                val amount = intent.getStringExtra("amount") ?: "0"
                val catId = intent.getStringExtra("category")
                
                // Only save if amount is > 0
                if (amount != "0") {
                    val uriStr = if (catId != null) {
                        "mo7sba://quick_add_custom?amount=$amount&category=$catId"
                    } else {
                        "mo7sba://quick_add_custom?amount=$amount"
                    }
                    
                    // Forward to Flutter's HomeWidgetBackgroundReceiver
                    val flutterIntent = Intent(context, es.antonborri.home_widget.HomeWidgetBackgroundReceiver::class.java).apply {
                        action = "es.antonborri.home_widget.action.BACKGROUND"
                        data = Uri.parse(uriStr)
                    }
                    context.sendBroadcast(flutterIntent)
                }

                // Clear draft
                prefs.edit()
                    .putString("draft_amount", "0")
                    .remove("draft_category_id")
                    .putString("draft_category_name", "بدون تصنيف")
                    .apply()
                shouldUpdate = true
            }
        }

        if (shouldUpdate) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(
                ComponentName(context, Mo7sbaWidgetProvider::class.java)
            )
            // Retrieve widgetData from HomeWidget to pass to onUpdate
            val widgetData = context.getSharedPreferences("es.antonborri.home_widget.preferences", Context.MODE_PRIVATE) 
            // NOTE: Usually HomeWidgetProvider gives access to data. We'll just call onUpdate directly.
            onUpdate(context, appWidgetManager, appWidgetIds, widgetData)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val draftPrefs = context.getSharedPreferences("Mo7sbaDraft", Context.MODE_PRIVATE)
        val draftAmount = draftPrefs.getString("draft_amount", "0") ?: "0"
        val draftCategoryId = draftPrefs.getString("draft_category_id", null)
        val draftCategoryName = draftPrefs.getString("draft_category_name", "بدون تصنيف") ?: "بدون تصنيف"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout)
            
            // Update balance display
            val balance = widgetData.getString("total_balance", "0.00")
            views.setTextViewText(R.id.tv_balance, balance)

            // Update Draft display
            views.setTextViewText(R.id.tv_draft_amount, draftAmount)
            views.setTextViewText(R.id.tv_draft_category, draftCategoryName)

            // Categories logic
            val catIds = arrayOf(
                R.id.btn_cat_0, R.id.btn_cat_1, R.id.btn_cat_2, R.id.btn_cat_3
            )
            val catTvIds = arrayOf(
                R.id.tv_cat_0, R.id.tv_cat_1, R.id.tv_cat_2, R.id.tv_cat_3
            )

            for (i in 0..3) {
                val cId = widgetData.getString("category_id_$i", null)
                val cName = widgetData.getString("category_name_$i", null)
                val btnId = catIds[i]
                val tvId = catTvIds[i]

                if (cId != null && cName != null) {
                    views.setViewVisibility(btnId, View.VISIBLE)
                    views.setTextViewText(tvId, cName)
                    
                    // Highlight if selected
                    if (cId == draftCategoryId) {
                        views.setInt(btnId, "setBackgroundResource", R.drawable.btn_cat_sel_bg)
                    } else {
                        views.setInt(btnId, "setBackgroundResource", R.drawable.btn_cat_bg)
                    }

                    // Intent to select category
                    val catIntent = Intent(context, Mo7sbaWidgetProvider::class.java).apply {
                        action = ACTION_CATEGORY
                        putExtra(EXTRA_CATEGORY_ID, cId)
                        putExtra(EXTRA_CATEGORY_NAME, cName)
                    }
                    val catPendingIntent = PendingIntent.getBroadcast(
                        context, i /* unique request code */, catIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    views.setOnClickPendingIntent(btnId, catPendingIntent)
                } else {
                    views.setViewVisibility(btnId, View.GONE)
                }
            }

            // Keypad Number Buttons
            val numMap = mapOf(
                R.id.btn_num_0 to "0", R.id.btn_num_1 to "1", R.id.btn_num_2 to "2",
                R.id.btn_num_3 to "3", R.id.btn_num_4 to "4", R.id.btn_num_5 to "5",
                R.id.btn_num_6 to "6", R.id.btn_num_7 to "7", R.id.btn_num_8 to "8",
                R.id.btn_num_9 to "9", R.id.btn_num_clear to "C"
            )

            for ((viewId, keyVal) in numMap) {
                val numIntent = Intent(context, Mo7sbaWidgetProvider::class.java).apply {
                    action = ACTION_KEYPAD
                    putExtra(EXTRA_KEY, keyVal)
                }
                val numPendingIntent = PendingIntent.getBroadcast(
                    context, viewId, numIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(viewId, numPendingIntent)
            }

            // Save Button
            val saveUriStr = if (draftCategoryId != null) {
                "mo7sba://quick_add_custom?amount=$draftAmount&category=$draftCategoryId"
            } else {
                "mo7sba://quick_add_custom?amount=$draftAmount"
            }
            
            val saveIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse(saveUriStr)
            )
            // Before save triggers, we should probably clear the draft.
            // But since HomeWidgetBackgroundIntent is a standard receiver intent, we can't easily intercept it here.
            // That's fine, we will clear draft when the keypad is used again after a save, 
            // OR we can make a custom broadcast that clears it THEN fires the flutter callback.
            // For simplicity, we just use the flutter background intent directly.
            // Actually, let's wrap it!
            
            val customSaveIntent = Intent(context, Mo7sbaWidgetProvider::class.java).apply {
                action = "com.tech.mo7sba.ACTION_SAVE"
                putExtra("amount", draftAmount)
                putExtra("category", draftCategoryId)
            }
            val customSavePendingIntent = PendingIntent.getBroadcast(
                context, 999, customSaveIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.btn_save, customSavePendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
