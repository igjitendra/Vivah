package com.procsctools.vyavahaar.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.procsctools.vyavahaar.R

class QuickActionsWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = VyavahaarWidgetData.read(context)
        val isEn = data.langCode == "en"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vya_widget_quick_actions)

            views.setTextViewText(R.id.wqa_label_mila, if (isEn) "+ Mila" else "+ मिला")
            views.setTextViewText(R.id.wqa_label_diya, if (isEn) "+ Diya" else "+ दिया")
            views.setTextViewText(R.id.wqa_label_qr, "QR")
            views.setTextViewText(R.id.wqa_label_counter, if (isEn) "Counter" else "काउंटर")

            views.setOnClickPendingIntent(
                R.id.wqa_btn_mila,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/entry/new?direction=received",
                    2101
                )
            )
            views.setOnClickPendingIntent(
                R.id.wqa_btn_diya,
                VyavahaarWidgetData.routePendingIntent(
                    context,
                    "/entry/new?direction=given",
                    2102
                )
            )
            views.setOnClickPendingIntent(
                R.id.wqa_btn_qr,
                VyavahaarWidgetData.routePendingIntent(context, "/scan-event", 2103)
            )
            views.setOnClickPendingIntent(
                R.id.wqa_btn_counter,
                VyavahaarWidgetData.routePendingIntent(context, "/counter", 2104)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
