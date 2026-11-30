package com.procsctools.vyavahaar.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.procsctools.vyavahaar.MainActivity
import com.procsctools.vyavahaar.VyavahaarNotificationHelper
import java.text.NumberFormat
import java.util.Locale

data class WidgetSnapshot(
    val milaPaise: Long,
    val diyaPaise: Long,
    val entryCount: Int,
    val peopleCount: Int,
    val pendingReminders: Int,
    val nextEventId: String?,
    val nextEventTitle: String?,
    val nextEventDate: String?,
    val nextEventVenue: String?,
    val nextEventDaysLeft: Int,
    val langCode: String
)

object VyavahaarWidgetData {
    private const val PREFS_NAME = "vyavahaar_widget_state"

    private const val KEY_MILA_PAISE = "mila_paise"
    private const val KEY_DIYA_PAISE = "diya_paise"
    private const val KEY_ENTRY_COUNT = "entry_count"
    private const val KEY_PEOPLE_COUNT = "people_count"
    private const val KEY_PENDING_REMINDERS = "pending_reminders"
    private const val KEY_NEXT_EVENT_ID = "next_event_id"
    private const val KEY_NEXT_EVENT_TITLE = "next_event_title"
    private const val KEY_NEXT_EVENT_DATE = "next_event_date"
    private const val KEY_NEXT_EVENT_VENUE = "next_event_venue"
    private const val KEY_NEXT_EVENT_DAYS = "next_event_days"
    private const val KEY_LANG_CODE = "lang_code"

    const val ACTION_QUICK_ROUTE = "com.procsctools.vyavahaar.ACTION_QUICK_ROUTE"
    const val EXTRA_QUICK_ISOLATED = "vyavahaar_quick_isolated"

    fun saveAndRefresh(
        context: Context,
        milaPaise: Long,
        diyaPaise: Long,
        entryCount: Int,
        peopleCount: Int,
        pendingReminders: Int,
        nextEventId: String?,
        nextEventTitle: String?,
        nextEventDate: String?,
        nextEventVenue: String?,
        nextEventDaysLeft: Int,
        langCode: String
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putLong(KEY_MILA_PAISE, milaPaise)
            .putLong(KEY_DIYA_PAISE, diyaPaise)
            .putInt(KEY_ENTRY_COUNT, entryCount)
            .putInt(KEY_PEOPLE_COUNT, peopleCount)
            .putInt(KEY_PENDING_REMINDERS, pendingReminders)
            .putString(KEY_NEXT_EVENT_ID, nextEventId)
            .putString(KEY_NEXT_EVENT_TITLE, nextEventTitle)
            .putString(KEY_NEXT_EVENT_DATE, nextEventDate)
            .putString(KEY_NEXT_EVENT_VENUE, nextEventVenue)
            .putInt(KEY_NEXT_EVENT_DAYS, nextEventDaysLeft)
            .putString(KEY_LANG_CODE, langCode)
            .apply()

        updateAllWidgets(context)
    }

    fun read(context: Context): WidgetSnapshot {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return WidgetSnapshot(
            milaPaise = prefs.getLong(KEY_MILA_PAISE, 0L),
            diyaPaise = prefs.getLong(KEY_DIYA_PAISE, 0L),
            entryCount = prefs.getInt(KEY_ENTRY_COUNT, 0),
            peopleCount = prefs.getInt(KEY_PEOPLE_COUNT, 0),
            pendingReminders = prefs.getInt(KEY_PENDING_REMINDERS, 0),
            nextEventId = prefs.getString(KEY_NEXT_EVENT_ID, null),
            nextEventTitle = prefs.getString(KEY_NEXT_EVENT_TITLE, null),
            nextEventDate = prefs.getString(KEY_NEXT_EVENT_DATE, null),
            nextEventVenue = prefs.getString(KEY_NEXT_EVENT_VENUE, null),
            nextEventDaysLeft = prefs.getInt(KEY_NEXT_EVENT_DAYS, -1),
            langCode = prefs.getString(KEY_LANG_CODE, "hi") ?: "hi"
        )
    }

    fun updateAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)

        val quickIds = manager.getAppWidgetIds(
            ComponentName(context, QuickActionsWidgetProvider::class.java)
        )
        if (quickIds.isNotEmpty()) {
            QuickActionsWidgetProvider().onUpdate(context, manager, quickIds)
        }

        val bahiIds = manager.getAppWidgetIds(
            ComponentName(context, BahiSummaryWidgetProvider::class.java)
        )
        if (bahiIds.isNotEmpty()) {
            BahiSummaryWidgetProvider().onUpdate(context, manager, bahiIds)
        }

        val eventIds = manager.getAppWidgetIds(
            ComponentName(context, UpcomingEventWidgetProvider::class.java)
        )
        if (eventIds.isNotEmpty()) {
            UpcomingEventWidgetProvider().onUpdate(context, manager, eventIds)
        }
    }

    fun routePendingIntent(
        context: Context,
        route: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_QUICK_ROUTE
            data = Uri.parse("vyavahaar://widget/$requestCode?route=${Uri.encode(route)}")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(VyavahaarNotificationHelper.EXTRA_ROUTE, route)
            putExtra(EXTRA_QUICK_ISOLATED, route != "/")
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, requestCode, intent, flags)
    }

    fun formatInr(paise: Long): String {
        val rupees = paise / 100L
        val fmt = NumberFormat.getNumberInstance(Locale("en", "IN"))
        return "\u20B9${fmt.format(rupees)}"
    }
}
