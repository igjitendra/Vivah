package com.procsctools.vyavahaar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

class VyavahaarNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent == null) return
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED -> {
                VyavahaarNotificationHelper.restoreAllScheduledAlerts(context)
            }
            VyavahaarNotificationHelper.ACTION_DISMISS_LIVE -> {
                VyavahaarNotificationHelper.dismissLiveNotification(
                    context,
                    intent.getStringExtra("live_key")
                )
            }
            VyavahaarNotificationHelper.ACTION_SNOOZE_REMINDER -> {
                val raw = intent.getStringExtra("payload") ?: return
                VyavahaarNotificationHelper.snoozeReminderFromPayload(context, raw)
            }
            VyavahaarNotificationHelper.ACTION_START_LIVE_COUNTDOWN -> {
                val raw = intent.getStringExtra("live_payload") ?: return
                VyavahaarNotificationHelper.triggerLiveFromPayload(context, raw)
            }
            VyavahaarNotificationHelper.ACTION_SHOW_ALERT -> {
                val raw = intent.getStringExtra("payload") ?: return
                try {
                    val obj = JSONObject(raw)
                    val id = obj.optInt("id", 9200)
                    val title = obj.optString("title", "Vyavahaar")
                    val body = obj.optString("body", "")
                    val badge = obj.optString("badge", "").ifBlank { null }
                    val route = obj.optString("route", "").ifBlank { null }
                    val bannerPath = obj.optString("bannerImagePath", "").ifBlank { null }
                    val actionPrimary = obj.optString("actionPrimaryLabel", "").ifBlank { null }
                    val snoozeLabel = obj.optString("snoozeLabel", "").ifBlank { null }
                    val reminderId = obj.optString("reminderId", "").ifBlank { null }
                    val stepsArr = obj.optJSONArray("steps")
                    val steps = mutableListOf<String>()
                    if (stepsArr != null) {
                        for (i in 0 until stepsArr.length()) {
                            val s = stepsArr.optString(i, "")
                            if (s.isNotBlank()) steps.add(s)
                        }
                    }
                    VyavahaarNotificationHelper.showBigAlertNotification(
                        context = context,
                        id = id,
                        title = title,
                        body = body,
                        badge = badge,
                        steps = steps,
                        route = route,
                        bannerImagePath = bannerPath,
                        actionPrimaryLabel = actionPrimary,
                        snoozeLabel = snoozeLabel,
                        reminderId = reminderId
                    )
                    VyavahaarNotificationHelper.removeScheduledPayload(context, id)
                } catch (_: Throwable) {
                }
            }
        }
    }
}
