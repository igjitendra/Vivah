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
    const val CHANNEL_LIVE_ID = "vyavahaar_live_event_v2"
    const val CHANNEL_ALERTS_ID = "vyavahaar_alerts"
    const val LIVE_NOTIFICATION_ID = 9001
    private const val LIVE_START_ALARM_ID = 9099

    const val ACTION_SHOW_ALERT = "com.procsctools.vyavahaar.ACTION_SHOW_ALERT"
    const val ACTION_DISMISS_LIVE = "com.procsctools.vyavahaar.ACTION_DISMISS_LIVE"
    const val ACTION_START_LIVE_COUNTDOWN = "com.procsctools.vyavahaar.ACTION_START_LIVE_COUNTDOWN"
    const val ACTION_SNOOZE_REMINDER = "com.procsctools.vyavahaar.ACTION_SNOOZE_REMINDER"
    const val EXTRA_ROUTE = "vyavahaar_route"

    private const val PREFS_NAME = "vyavahaar_scheduled_alerts"
    private const val PREFS_KEY_MAP = "alerts_json"
    private const val PREFS_KEY_LIVE_PAYLOAD = "live_start_payload"
    private const val PREFS_KEY_DISMISSED_KEY = "dismissed_live_key"
    private const val PREFS_KEY_SNOOZES = "pending_snoozes_json"
    private const val TWELVE_HOURS_MS = 12L * 60L * 60L * 1000L

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val liveChannel = NotificationChannel(
            CHANNEL_LIVE_ID,
            "Live Event & Counter Timer",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Live 12-hour countdown timer card for upcoming events"
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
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
            action = "com.procsctools.vyavahaar.NOTIFICATION_TAP_$reqCode"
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
        actionCloseLabel: String,
        eventKey: String? = null,
        forceShow: Boolean = false
    ) {
        ensureChannels(context)

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val liveKey = eventKey ?: "${openRoute}_$targetEpochMillis"
        if (forceShow) {
            prefs.edit().remove(PREFS_KEY_DISMISSED_KEY).apply()
        } else if (prefs.getString(PREFS_KEY_DISMISSED_KEY, null) == liveKey) {
            return
        }

        val now = System.currentTimeMillis()
        val rawRemaining = (targetEpochMillis - now).coerceAtLeast(0L)
        val dayMs = 24L * 60L * 60L * 1000L
        val clockRemainingMs = if (rawRemaining > dayMs) rawRemaining % dayMs else rawRemaining
        val baseElapsed = SystemClock.elapsedRealtime() + clockRemainingMs

        val progress = when {
            rawRemaining <= 0L -> 100
            rawRemaining >= TWELVE_HOURS_MS -> 6
            else -> (((TWELVE_HOURS_MS - rawRemaining) * 100L) / TWELVE_HOURS_MS)
                .toInt()
                .coerceIn(6, 100)
        }

        val compact = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_compact)
        compact.setTextViewText(R.id.vya_notify_title, title)
        compact.setTextViewText(R.id.vya_notify_sub, subtitle)
        compact.setViewVisibility(R.id.vya_notify_clock, View.VISIBLE)
        compact.setViewVisibility(R.id.vya_compact_progress, View.VISIBLE)
        compact.setProgressBar(R.id.vya_compact_progress, 100, progress, false)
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
            compact.setImageViewBitmap(R.id.vya_notify_icon, bannerBmp)
        } else {
            big.setImageViewResource(R.id.vya_big_banner, R.mipmap.ic_launcher_round)
            compact.setImageViewResource(R.id.vya_notify_icon, R.mipmap.ic_launcher_round)
        }
        big.setViewVisibility(R.id.vya_big_banner, View.VISIBLE)
        big.setViewVisibility(R.id.vya_big_clock, View.VISIBLE)
        big.setViewVisibility(R.id.vya_big_progress, View.VISIBLE)
        big.setProgressBar(R.id.vya_big_progress, 100, progress, false)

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

        bindSteps(big, steps.take(2))

        val dismissIntent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_DISMISS_LIVE
            putExtra("live_key", liveKey)
        }
        val dismissPending = PendingIntent.getBroadcast(context, 9103, dismissIntent, pendingFlags())

        val builder = NotificationCompat.Builder(context, CHANNEL_LIVE_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(NotificationCompat.CATEGORY_EVENT)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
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

    fun dismissLiveNotification(context: Context, liveKey: String?) {
        if (!liveKey.isNullOrBlank()) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(PREFS_KEY_DISMISSED_KEY, liveKey)
                .apply()
        }
        cancelLiveNotification(context)
    }

    fun cancelLiveNotification(context: Context) {
        NotificationManagerCompat.from(context).cancel(LIVE_NOTIFICATION_ID)
    }

    fun scheduleLiveCountdownStart(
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
        actionCloseLabel: String,
        eventKey: String?
    ) {
        val triggerAt = targetEpochMillis - TWELVE_HOURS_MS
        if (triggerAt <= System.currentTimeMillis()) return
        ensureChannels(context)

        val payload = JSONObject().apply {
            put("title", title)
            put("subtitle", subtitle)
            put("daysBadge", daysBadge ?: "")
            put("targetEpochMillis", targetEpochMillis)
            put("steps", JSONArray(steps))
            put("bannerImagePath", bannerImagePath ?: "")
            put("openRoute", openRoute)
            put("counterRoute", counterRoute)
            put("actionOpenLabel", actionOpenLabel)
            put("actionCounterLabel", actionCounterLabel)
            put("actionCloseLabel", actionCloseLabel)
            put("eventKey", eventKey ?: "${openRoute}_$targetEpochMillis")
            put("triggerAt", triggerAt)
        }

        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(PREFS_KEY_LIVE_PAYLOAD, payload.toString())
            .apply()

        scheduleLiveStartAlarm(context, payload, triggerAt)
    }

    fun cancelScheduledLiveCountdownStart(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_START_LIVE_COUNTDOWN
        }
        val pi = PendingIntent.getBroadcast(context, LIVE_START_ALARM_ID, intent, pendingFlags())
        am.cancel(pi)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(PREFS_KEY_LIVE_PAYLOAD)
            .apply()
    }

    private fun scheduleExactOrIdle(
        am: AlarmManager,
        triggerAtEpochMillis: Long,
        pi: PendingIntent
    ) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && am.canScheduleExactAlarms()) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtEpochMillis, pi)
            }
        }
    }

    private fun scheduleLiveStartAlarm(
        context: Context,
        payload: JSONObject,
        triggerAtEpochMillis: Long
    ) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_START_LIVE_COUNTDOWN
            putExtra("live_payload", payload.toString())
        }
        val pi = PendingIntent.getBroadcast(context, LIVE_START_ALARM_ID, intent, pendingFlags())
        scheduleExactOrIdle(am, triggerAtEpochMillis, pi)
    }

    fun triggerLiveFromPayload(context: Context, rawPayload: String) {
        try {
            val obj = JSONObject(rawPayload)
            val targetEpochMillis = obj.optLong("targetEpochMillis", 0L)
            if (targetEpochMillis <= System.currentTimeMillis()) return
            val stepsArr = obj.optJSONArray("steps")
            val steps = mutableListOf<String>()
            if (stepsArr != null) {
                for (i in 0 until stepsArr.length()) {
                    val s = stepsArr.optString(i, "")
                    if (s.isNotBlank()) steps.add(s)
                }
            }
            showLiveCountdownNotification(
                context = context,
                title = obj.optString("title", "Vyavahaar"),
                subtitle = obj.optString("subtitle", ""),
                daysBadge = obj.optString("daysBadge", "").ifBlank { null },
                targetEpochMillis = targetEpochMillis,
                steps = steps,
                bannerImagePath = obj.optString("bannerImagePath", "").ifBlank { null },
                openRoute = obj.optString("openRoute", "/events"),
                counterRoute = obj.optString("counterRoute", "/counter"),
                actionOpenLabel = obj.optString("actionOpenLabel", "Event"),
                actionCounterLabel = obj.optString("actionCounterLabel", "Counter"),
                actionCloseLabel = obj.optString("actionCloseLabel", "Hide"),
                eventKey = obj.optString("eventKey", "").ifBlank { null },
                forceShow = false
            )
        } catch (_: Throwable) {
        }
    }

    fun showBigAlertNotification(
        context: Context,
        id: Int,
        title: String,
        body: String,
        badge: String?,
        steps: List<String>,
        route: String?,
        bannerImagePath: String? = null,
        actionPrimaryLabel: String? = null,
        snoozeLabel: String? = null,
        reminderId: String? = null
    ) {
        ensureChannels(context)

        val bannerBmp = decodeScaledBanner(bannerImagePath)
        val compact = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_compact)
        if (bannerBmp != null) {
            compact.setImageViewBitmap(R.id.vya_notify_icon, bannerBmp)
        } else {
            compact.setImageViewResource(R.id.vya_notify_icon, R.mipmap.ic_launcher_round)
        }
        compact.setTextViewText(R.id.vya_notify_title, title)
        compact.setTextViewText(R.id.vya_notify_sub, body)
        compact.setViewVisibility(R.id.vya_notify_clock, View.GONE)
        compact.setViewVisibility(R.id.vya_compact_progress, View.GONE)
        if (!badge.isNullOrBlank()) {
            compact.setTextViewText(R.id.vya_notify_days_pill, badge)
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.VISIBLE)
        } else {
            compact.setViewVisibility(R.id.vya_notify_days_pill, View.GONE)
        }

        val big = RemoteViews(context.packageName, R.layout.vyavahaar_notify_live_big)
        if (bannerBmp != null) {
            big.setImageViewBitmap(R.id.vya_big_banner, bannerBmp)
        } else {
            big.setImageViewResource(R.id.vya_big_banner, R.mipmap.ic_launcher_round)
        }
        big.setViewVisibility(R.id.vya_big_banner, View.VISIBLE)
        big.setViewVisibility(R.id.vya_big_clock, View.GONE)
        big.setViewVisibility(R.id.vya_big_progress, View.GONE)
        if (!badge.isNullOrBlank()) {
            big.setTextViewText(R.id.vya_big_badge, badge)
            big.setViewVisibility(R.id.vya_big_badge, View.VISIBLE)
        } else {
            big.setViewVisibility(R.id.vya_big_badge, View.GONE)
        }
        big.setTextViewText(R.id.vya_big_title, title)
        big.setTextViewText(R.id.vya_big_sub, body)
        bindSteps(big, steps)

        val resolvedRoute = route?.takeIf { it.isNotBlank() } ?: "/reminders"
        val builder = NotificationCompat.Builder(context, CHANNEL_ALERTS_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setAutoCancel(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(
                if (!reminderId.isNullOrBlank()) NotificationCompat.CATEGORY_REMINDER
                else NotificationCompat.CATEGORY_EVENT
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(compact)
            .setCustomBigContentView(big)
            .setContentIntent(launchIntent(context, resolvedRoute, id))

        if (!actionPrimaryLabel.isNullOrBlank() || !route.isNullOrBlank()) {
            builder.addAction(
                0,
                actionPrimaryLabel?.takeIf { it.isNotBlank() } ?: "Open",
                launchIntent(context, resolvedRoute, id + 200000)
            )
        }

        if (!reminderId.isNullOrBlank()) {
            val snoozePayload = JSONObject().apply {
                put("id", id)
                put("title", title)
                put("body", body)
                put("badge", badge ?: "")
                put("steps", JSONArray(steps))
                put("route", resolvedRoute)
                put("bannerImagePath", bannerImagePath ?: "")
                put("actionPrimaryLabel", actionPrimaryLabel ?: "")
                put("snoozeLabel", snoozeLabel ?: "")
                put("reminderId", reminderId)
            }
            val snoozeIntent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
                action = ACTION_SNOOZE_REMINDER
                putExtra("payload", snoozePayload.toString())
            }
            val snoozePending = PendingIntent.getBroadcast(
                context,
                id + 300000,
                snoozeIntent,
                pendingFlags()
            )
            builder.addAction(
                0,
                snoozeLabel?.takeIf { it.isNotBlank() } ?: "Tomorrow",
                snoozePending
            )
        }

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
        route: String?,
        bannerImagePath: String? = null,
        actionPrimaryLabel: String? = null,
        snoozeLabel: String? = null,
        reminderId: String? = null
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
            put("bannerImagePath", bannerImagePath ?: "")
            put("actionPrimaryLabel", actionPrimaryLabel ?: "")
            put("snoozeLabel", snoozeLabel ?: "")
            put("reminderId", reminderId ?: "")
        }

        saveScheduledPayload(context, id, payload)
        scheduleAlarmOnly(context, id, payload, triggerAtEpochMillis)
    }

    fun cancelScheduledAlert(context: Context, id: Int, cancelVisible: Boolean = true) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, VyavahaarNotificationReceiver::class.java).apply {
            action = ACTION_SHOW_ALERT
        }
        val pi = PendingIntent.getBroadcast(context, id, intent, pendingFlags())
        am.cancel(pi)
        if (cancelVisible) {
            NotificationManagerCompat.from(context).cancel(id)
        }
        removeScheduledPayload(context, id)
    }

    fun reconcileScheduledAlertIds(context: Context, activeIds: Set<Int>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY_MAP, null) ?: return
        try {
            val map = JSONObject(raw)
            val staleIds = mutableListOf<Int>()
            val keys = map.keys()
            while (keys.hasNext()) {
                val id = keys.next().toIntOrNull() ?: continue
                if (!activeIds.contains(id)) {
                    staleIds.add(id)
                }
            }
            for (staleId in staleIds) {
                cancelScheduledAlert(context, staleId, cancelVisible = false)
            }
        } catch (_: Throwable) {
        }
    }

    fun snoozeReminderFromPayload(context: Context, rawPayload: String) {
        try {
            val obj = JSONObject(rawPayload)
            val id = obj.optInt("id", 9200)
            val remId = obj.optString("reminderId", "")
            val newTrigger = System.currentTimeMillis() + 24L * 60L * 60L * 1000L
            NotificationManagerCompat.from(context).cancel(id)

            obj.put("triggerAt", newTrigger)
            saveScheduledPayload(context, id, obj)
            scheduleAlarmOnly(context, id, obj, newTrigger)

            if (remId.isNotBlank()) {
                val newDate = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US)
                    .format(java.util.Date(newTrigger))
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val snoozes = try {
                    JSONObject(prefs.getString(PREFS_KEY_SNOOZES, "{}") ?: "{}")
                } catch (_: Throwable) {
                    JSONObject()
                }
                snoozes.put(remId, newDate)
                prefs.edit().putString(PREFS_KEY_SNOOZES, snoozes.toString()).apply()
            }
        } catch (_: Throwable) {
        }
    }

    fun consumePendingSnoozes(context: Context): Map<String, String> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY_SNOOZES, null) ?: return emptyMap()
        prefs.edit().remove(PREFS_KEY_SNOOZES).apply()
        val result = mutableMapOf<String, String>()
        try {
            val obj = JSONObject(raw)
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = obj.optString(k, "")
                if (k.isNotBlank() && v.isNotBlank()) {
                    result[k] = v
                }
            }
        } catch (_: Throwable) {
        }
        return result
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
        scheduleExactOrIdle(am, triggerAtEpochMillis, pi)
    }

    fun restoreAllScheduledAlerts(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val liveRaw = prefs.getString(PREFS_KEY_LIVE_PAYLOAD, null)
        if (!liveRaw.isNullOrBlank()) {
            try {
                val obj = JSONObject(liveRaw)
                val triggerAt = obj.optLong("triggerAt", 0L)
                val targetAt = obj.optLong("targetEpochMillis", 0L)
                val now = System.currentTimeMillis()
                if (now >= triggerAt && now < targetAt) {
                    triggerLiveFromPayload(context, liveRaw)
                    prefs.edit().remove(PREFS_KEY_LIVE_PAYLOAD).apply()
                } else if (triggerAt > now) {
                    scheduleLiveStartAlarm(context, obj, triggerAt)
                } else {
                    prefs.edit().remove(PREFS_KEY_LIVE_PAYLOAD).apply()
                }
            } catch (_: Throwable) {
            }
        }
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
