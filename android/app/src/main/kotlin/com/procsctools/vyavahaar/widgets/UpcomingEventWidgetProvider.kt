package com.procsctools.vyavahaar.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.procsctools.vyavahaar.R

class UpcomingEventWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = VyavahaarWidgetData.read(context)
        val isEn = data.langCode == "en"

        val hasEvent = !data.nextEventId.isNullOrBlank() && !data.nextEventTitle.isNullOrBlank()
        val eventTitle = if (hasEvent) {
            data.nextEventTitle!!
        } else if (isEn) {
            "No Upcoming Event"
        } else {
            "कोई आगामी आयोजन नहीं"
        }

        val subtitleParts = buildList {
            if (!data.nextEventDate.isNullOrBlank()) add(data.nextEventDate)
            if (!data.nextEventVenue.isNullOrBlank()) add(data.nextEventVenue)
        }
        val subtitle = if (hasEvent && subtitleParts.isNotEmpty()) {
            subtitleParts.joinToString(" • ")
        } else if (isEn) {
            "Tap + Event to add"
        } else {
            "जोड़ने के लिए + आयोजन दबाएं"
        }

        val daysBadge = when {
            !hasEvent -> if (isEn) "Events" else "आयोजन"
            data.nextEventDaysLeft <= 0 -> if (isEn) "Today" else "आज"
            data.nextEventDaysLeft == 1 -> if (isEn) "1 day" else "1 दिन"
            else -> if (isEn) "${data.nextEventDaysLeft}d" else "${data.nextEventDaysLeft} दिन"
        }

        val eventRoute = if (hasEvent) "/event/${data.nextEventId}" else "/events"
        val counterRoute = if (hasEvent) "/counter?eventId=${data.nextEventId}" else "/counter"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vya_widget_upcoming_event)

            views.setTextViewText(R.id.we_event_title, eventTitle)
            views.setTextViewText(R.id.we_event_subtitle, subtitle)
            views.setTextViewText(R.id.we_days_badge, daysBadge)
            views.setTextViewText(R.id.we_btn_add_event, if (isEn) "+ Event" else "+ आयोजन")
            views.setTextViewText(R.id.we_btn_counter, if (isEn) "Counter" else "काउंटर")
            views.setTextViewText(
                R.id.we_btn_reminders,
                if (isEn) "Reminders (${data.pendingReminders})" else "यादें (${data.pendingReminders})"
            )

            views.setOnClickPendingIntent(
                R.id.we_event_card,
                VyavahaarWidgetData.routePendingIntent(context, eventRoute, 2301)
            )
            views.setOnClickPendingIntent(
                R.id.we_btn_add_event,
                VyavahaarWidgetData.routePendingIntent(context, "/event/new", 2302)
            )
            views.setOnClickPendingIntent(
                R.id.we_btn_counter,
                VyavahaarWidgetData.routePendingIntent(context, counterRoute, 2303)
            )
            views.setOnClickPendingIntent(
                R.id.we_btn_reminders,
                VyavahaarWidgetData.routePendingIntent(context, "/reminders", 2304)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
