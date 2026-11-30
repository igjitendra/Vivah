package com.procsctools.vyavahaar

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Native Streak-style Rich & Live Chronometer Notification Engine for Vyavahaar.
 * Renders compact + large expandable custom notifications with live ticking
 * countdown timers, checklist steps, optional event cover banner, and quick actions.
 */
object VyavahaarNotificationHelper {
    const val CHANNEL_LIVE_ID = "vyavahaar_live_event"
    const val CHANNEL_ALERTS_ID = "vyavahaar_alerts"
    const val LIVE_NOTIFICATION_ID = 9001

    const val ACTION_SHOW_ALERT = "com.procsctools.vyavahaar.ACTION_SHOW_ALERT"
    const val ACTION_DISMISS_LIVE = "com.procsctools.vyavahaar.ACTION_DISMISS_LIVE"
    const val EXTRA_ROUTE = "vyavahaar_route"

    private const val PREFS_NAME = "vyavahaar_scheduled_alerts"
    private const val PREFS_KEY_MAP = "alerts_json"

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val liveChannel = NotificationChannel(
            CHANNEL_LIVE_ID,
            "Live Event & Counter Timer",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Live countdown timer for upcoming events and Shagun desk counter"
            setShowBadge(false)
        }

        val alertsChannel = NotificationChannel(
            CHANNEL_ALERTS_ID,
            "Event, Payment & Backup Alerts",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Important reminders for ceremonies, vendor dues and encrypted backups"
            enableVibration(true)
        }

        nm.createNotificationChannel(liveChannel)
        nm.createNotificationChannel(alertsChannel)
    }

    private fun pendingFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    private fun launchIntent(context: Context, route: String?, reqCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (!route.isNullOrBlank()) {
                putExtra(EXTRA_ROUTE, route)
            }
        }
        return PendingIntent.getActivity(context, reqCode, intent, pendingFlags())
    }

    private fun decodeScaledBanner(path: String?): Bitmap? {
        if (path.isNullOrBlank()) return null
        val file = File(path)
        if (!file.exists()) return null
        return try {
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, opts)
            var sample = 1
            while (opts.outWidth / sample > 900 || opts.outHeight / sample > 400) {
                sample *= 2
            }
            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sample }
            BitmapFactory.decodeFile(path, decodeOpts)
        } catch (_: Throwable) {
            null
        }
    }

    /**
     * Displays a Streak-style big notification with a live ticking countdown
     * chronometer, days pill, checklist/highlights (up to 4 items), optional banner photo,
     * and deep-link quick actions.
     */
    fun showLiveCountdownNotification(
        context: Context,
        title: String,
        subtitle: String,
        daysBadge: String?,
        targetEpochMillis: Long,
        steps: List<String>,
        bannerImagePath: String?,
        openRoute: String,
        counterRoute: String,
        actionOpenLabel: String,
        actionCounterLabel: String,
        actionCloseLabel: String
    ) {
        ensureChannels(context)

        val now = System.currentTimeMillis()
        val rawRemaining = (targetEpochMillis - now).coerceAtLeast(0L)
        // Keep the live ticking Chronometer within 24h cycle so Android formats HH:MM:SS cleanly
        // while `daysBadge` clearly displays total remaining days (e.g. "5 दिन शेष").
        val dayMs = 24L * 60L * 60L * 1000L
        val clockRemainingMs = if (rawRemaining > dayMs) rawRemaining % dayMs else rawRemaining
        val baseElapsed = SystemClock.elapsedRealtime() + clockRemainingMs

        val compact = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_compact)
        compact.setTextViewText(R.id.vya_notify_title, title)
        compact.setTextViewText(R.id.vya_notify_sub, subtitle)
        if (!daysBadge.isNullOrBlank()) {
            compact.setTextViewText(R.id.vya_notify_days_pill, daysBadge)
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.VISIBLE)
        } else {
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.GONE)
        }
        compact.setChronometer(R.id.vya_notify_clock, baseElapsed, null, rawRemaining > 0L)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            compact.setChronometerCountDown(R.id.vya_notify_clock, true)
        }

        val big = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_big)
        val bannerBmp = decodeScaledBanner(bannerImagePath)
        if (bannerBmp != null) {
            big.setImageViewBitmap(R.id.vya_big_banner, bannerBmp)
            big.setViewVisibility(R.id.vya_big_banner, View.VISIBLE)
        } else {
            big.setViewVisibility(R.id.vya_big_banner, View.GONE)
        }
        if (!daysBadge.isNullOrBlank()) {
            big.setTextViewText(R.id.vya_big_badge, daysBadge)
            big.setViewVisibility(R.id.vya_big_badge, View.VISIBLE)
        } else {
            big.setViewVisibility(R.id.vya_big_badge, View.GONE)
        }
        big.setTextViewText(R.id.vya_big_title, title)
        big.setTextViewText(R.id.vya_big_sub, subtitle)
        big.setChronometer(R.id.vya_big_clock, baseElapsed, null, rawRemaining > 0L)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            big.setChronometerCountDown(R.id.vya_big_clock, true)
        }

        bindSteps(big, steps)

        val dismissIntent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_DISMISS_LIVE
        }
        val dismissPending = PendingIntent.getBroadcast(context, 9103, dismissIntent, pendingFlags())

        val builder = NotificationCompat.Builder(context, CHANNEL_LIVE_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(compact)
            .setCustomBigContentView(big)
            .setContentIntent(launchIntent(context, openRoute, 9100))
            .addAction(0, actionCounterLabel, launchIntent(context, counterRoute, 9101))
            .addAction(0, actionOpenLabel, launchIntent(context, openRoute, 9102))
            .addAction(0, actionCloseLabel, dismissPending)

        try {
            NotificationManagerCompat.from(context).notify(LIVE_NOTIFICATION_ID, builder.build())
        } catch (_: SecurityException) {
            // Permission not granted yet on Android 13+
        }
    }

    fun cancelLiveNotification(context: Context) {
        NotificationManagerCompat.from(context).cancel(LIVE_NOTIFICATION_ID)
    }

    fun showBigAlertNotification(
        context: Context,
        id: Int,
        title: String,
        body: String,
        badge: String?,
        steps: List<String>,
        route: String?
    ) {
        ensureChannels(context)

        val compact = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_compact)
        compact.setTextViewText(R.id.vya_notify_title, title)
        compact.setTextViewText(R.id.vya_notify_sub, body)
        compact.setViewVisibility(R.id.vya_notify_clock, View.GONE)
        if (!badge.isNullOrBlank()) {
            compact.setTextViewText(R.id.vya_notify_days_pill, badge)
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.VISIBLE)
        } else {
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.GONE)
        }

        val big = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_big)
        big.setViewVisibility(R.id.vya_big_banner, View.GONE)
        big.setViewVisibility(R.id.vya_big_clock, View.GONE)
        if (!badge.isNullOrBlank()) {
            big.setTextViewText(R.id.vya_big_badge, badge)
            big.setViewVisibility(R.id.vya_big_badge, View.VISIBLE)
        } else {
            big.setViewVisibility(R.id.vya_big_badge, View.GONE)
        }
        big.setTextViewText(R.id.vya_big_title, title)
        big.setTextViewText(R.id.vya_big_sub, body)
        bindSteps(big, steps)

        val builder = NotificationCompat.Builder(context, CHANNEL_ALERTS_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setAutoCancel(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(compact)
            .setCustomBigContentView(big)
            .setContentIntent(launchIntent(context, route, id))

        try {
            NotificationManagerCompat.from(context).notify(id, builder.build())
        } catch (_: SecurityException) {
        }
    }

    private fun bindSteps(big: RemoteViews, steps: List<String>) {
        val clean = steps.map { it.trim() }.filter { it.isNotEmpty() }.take(4)
        if (clean.isEmpty()) {
            big.setViewVisibility(R.id.vya_big_steps_container, View.GONE)
            return
        }
        big.setViewVisibility(R.id.vya_big_steps_container, View.VISIBLE)
        val rowIds = listOf(R.id.vya_step_1, R.id.vya_step_2, R.id.vya_step_3, R.id.vya_step_4)
        val textIds = listOf(
            R.id.vya_step_1_text,
            R.id.vya_step_2_text,
            R.id.vya_step_3_text,
            R.id.vya_step_4_text
        )
        for (i in rowIds.indices) {
            if (i < clean.size) {
                big.setViewVisibility(rowIds[i], View.VISIBLE)
                big.setTextViewText(textIds[i], clean[i])
            } else {
                big.setViewVisibility(rowIds[i], View.GONE)
            }
        }
    }

    fun scheduleAlert(
        context: Context,
        id: Int,
        title: String,
        body: String,
        badge: String?,
        steps: List<String>,
        triggerAtEpochMillis: Long,
        route: String?
    ) {
        if (triggerAtEpochMillis <= System.currentTimeMillis()) return
        ensureChannels(context)

        val payload = JSONObject().apply {
            put("id", id)
            put("title", title)
            put("body", body)
            put("badge", badge ?: "")
            put("steps", JSONArray(steps))
            put("triggerAt", triggerAtEpochMillis)
            put("route", route ?: "")
        }

        saveScheduledPayload(context, id, payload)
        scheduleAlarmOnly(context, id, payload, triggerAtEpochMillis)
    }

    fun cancelScheduledAlert(context: Context, id: Int) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_SHOW_ALERT
        }
        val pi = PendingIntent.getBroadcast(context, id, intent, pendingFlags())
        am.cancel(pi)
        NotificationManagerCompat.from(context).cancel(id)
        removeScheduledPayload(context, id)
    }

    private fun scheduleAlarmOnly(
        context: Context,
        id: Int,
        payload: JSONObject,
        triggerAtEpochMillis: Long
    ) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_SHOW_ALERT
            putExtra("payload", payload.toString())
        }
        val pi = PendingIntent.getBroadcast(context, id, intent, pendingFlags())
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
        } else {
            am.set(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
        }
    }

    fun restoreAllScheduledAlerts(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY_MAP, null) ?: return
        val now = System.currentTimeMillis()
        try {
            val map = JSONObject(raw)
            val kept = JSONObject()
            val keys = map.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val obj = map.optJSONObject(k) ?: continue
                val triggerAt = obj.optLong("triggerAt", 0L)
                val id = obj.optInt("id", k.toIntOrNull() ?: continue)
                if (triggerAt > now) {
                    kept.put(k, obj)
                    scheduleAlarmOnly(context, id, obj, triggerAt)
                }
            }
            prefs.edit().putString(PREFS_KEY_MAP, kept.toString()).apply()
        } catch (_: Throwable) {
        }
    }

    private fun saveScheduledPayload(context: Context, id: Int, payload: JSONObject) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val map = try {
            JSONObject(prefs.getString(PREFS_KEY_MAP, "{}") ?: "{}")
        } catch (_: Throwable) {
            JSONObject()
        }
        map.put(id.toString(), payload)
        prefs.edit().putString(PREFS_KEY_MAP, map.toString()).apply()
    }

    fun removeScheduledPayload(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val map = try {
            JSONObject(prefs.getString(PREFS_KEY_MAP, "{}") ?: "{}")
        } catch (_: Throwable) {
            JSONObject()
        }
        map.remove(id.toString())
        prefs.edit().putString(PREFS_KEY_MAP, map.toString()).apply()
    }
}
