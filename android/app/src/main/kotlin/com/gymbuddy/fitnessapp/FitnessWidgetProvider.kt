package com.gymbuddy.fitnessapp

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen widget: today's workout (or rest day), a done tick and the
 * streak. The app writes the values with HomeWidget (see
 * lib/services/home_widget_sync.dart). Tapping opens the app on Today.
 */
class FitnessWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val savedFor = widgetData.getString("today_date", null)
        // Yesterday's "Done today" must not show this morning.
        val fresh = savedFor == today

        val status = if (fresh) widgetData.getString("today_status", null) else null
        val title = if (fresh) widgetData.getString("today_title", null) else null
        val detail = if (fresh) widgetData.getString("today_detail", null) else null
        val done = fresh && widgetData.getBoolean("today_done", false)
        val streak = (widgetData.all["streak"] as? Number)?.toInt() ?: 0

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                setTextViewText(R.id.widget_status, status ?: "Today")
                setTextColor(
                    R.id.widget_status,
                    if (done) 0xFF4ADE80.toInt() else 0xFF93B4F8.toInt()
                )
                setTextViewText(R.id.widget_title, title ?: "Open Gym Buddy")
                setTextViewText(R.id.widget_detail, detail ?: "Tap to see today's workout")
                setTextViewText(R.id.widget_streak, "\uD83D\uDD25 $streak")

                val open = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("gymbuddy://widget/today")
                )
                setOnClickPendingIntent(R.id.widget_root, open)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
