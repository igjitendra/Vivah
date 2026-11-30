package com.procsctools.vyavahaar.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.procsctools.vyavahaar.R

class BahiSummaryWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = VyavahaarWidgetData.read(context)
        val isEn = data.langCode == "en"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vya_widget_bahi_summary)

            views.setTextViewText(
                R.id.wb_header_title,
                if (isEn) "Vyavahaar Bahi" else "व्यवहार बही"
            )
            views.setTextViewText(R.id.wb_reminders_count, data.pendingReminders.toString())
            views.setTextViewText(R.id.wb_mila_label, if (isEn) "Mila" else "मिला")
            views.setTextViewText(R.id.wb_diya_label, if (isEn) "Diya" else "दिया")
            views.setTextViewText(R.id.wb_mila_amount, VyavahaarWidgetData.formatInr(data.milaPaise))
            views.setTextViewText(R.id.wb_diya_amount, VyavahaarWidgetData.formatInr(data.diyaPaise))
            views.setTextViewText(R.id.wb_pill_nauta, if (isEn) "Nauta" else "नौटा खोजें")
            views.setTextViewText(R.id.wb_pill_counter, if (isEn) "Counter" else "काउंटर")
            views.setTextViewText(R.id.wb_pill_people, if (isEn) "Relatives" else "रिश्तेदार")

            views.setOnClickPendingIntent(
                R.id.wb_header_title,
                VyavahaarWidgetData.routePendingIntent(context, "/bahi", 2201)
            )
            views.setOnClickPendingIntent(
                R.id.wb_btn_qr,
                VyavahaarWidgetData.routePendingIntent(context, "/scan-event", 2202)
            )
            views.setOnClickPendingIntent(
                R.id.wb_btn_reminders,
                VyavahaarWidgetData.routePendingIntent(context, "/reminders", 2203)
            )
            views.setOnClickPendingIntent(
                R.id.wb_card_mila,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/bahi?direction=received",
                    2204
                )
            )
            views.setOnClickPendingIntent(
                R.id.wb_btn_add_mila,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/entry/new?direction=received",
                    2205
                )
            )
            views.setOnClickPendingIntent(
                R.id.wb_card_diya,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/bahi?direction=given",
                    2206
                )
            )
            views.setOnClickPendingIntent(
                R.id.wb_btn_add_diya,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/entry/new?direction=given",
                    2207
                )
            )
            views.setOnClickPendingIntent(
                R.id.wb_pill_nauta,
                VyavahaarWidgetData.routePendingIntent(context, "/nauta", 2208)
            )
            views.setOnClickPendingIntent(
                R.id.wb_pill_counter,
                VyavahaarWidgetData.routePendingIntent(context, "/counter", 2209)
            )
            views.setOnClickPendingIntent(
                R.id.wb_pill_people,
                VyavahaarWidgetData.routePendingIntent(context, "/people", 2210)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
