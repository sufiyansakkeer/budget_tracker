package com.example.monivo

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import org.json.JSONObject

/**
 * The today post's alarms (outside: P7, IMPLEMENT.md §3.2.2–3.2.3).
 *
 * Dart writes the next seven mornings and evenings (each one's whole spec,
 * worked out for its own day) at every reschedule; [arm] replaces the armed
 * set with one inexact alarm per entry. Inexact on purpose
 * (`setAndAllowWhileIdle`): it needs neither `SCHEDULE_EXACT_ALARM` nor
 * `USE_EXACT_ALARM`, it is delivered in Doze, and it never comes early.
 * Android 12+ may deliver it up to an hour late; a post for a day that has
 * passed is never shown (TodayNotification.post checks the day).
 *
 * Alarms don't survive a reboot or an app update: [MorningBootReceiver]
 * calls [arm] again from the stored schedule.
 */
object MorningScheduler {
    private const val TAG = "MonivoToday"

    /** Seven mornings + seven evenings. */
    private const val MOST = 14

    private const val ARMED = "armed"

    /** Past the result's ten minutes, so the refresh finds it over. */
    private const val UNDO_MARGIN_MS = 1_000L

    const val ACTION_ALARM = "com.example.monivo.today.ALARM"
    const val ACTION_UNDO_END = "com.example.monivo.today.UNDO_END"
    const val EXTRA_AT = "com.example.monivo.today.AT"

    /** The stored schedule's entries; empty when none. */
    fun entries(context: Context): List<JSONObject> {
        val command = TodayNotification.readJson(
            HomeScreenWidgetProvider.prefs(context).getString(TodayNotification.SCHEDULE_KEY, null),
        ) ?: return emptyList()
        val list = command.optJSONArray("entries") ?: return emptyList()
        return (0 until minOf(list.length(), MOST)).mapNotNull { list.optJSONObject(it) }
    }

    /** Replaces the armed alarms with the stored schedule's future entries. */
    fun arm(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val state = TodayNotification.state(context)
        for (i in 0 until maxOf(state.getInt(ARMED, 0), MOST)) {
            alarms.cancel(alarmIntent(context, i, 0))
        }
        val now = System.currentTimeMillis()
        var armed = 0
        entries(context).forEachIndexed { i, entry ->
            val at = entry.optLong("at")
            if (at <= now) return@forEachIndexed
            try {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarmIntent(context, i, at))
                armed = i + 1
            } catch (e: Exception) {
                Log.w(TAG, "Couldn't arm entry $i", e)
            }
        }
        state.edit().putInt(ARMED, armed).commit()
        Log.d(TAG, "Armed $armed today alarms")
    }

    /**
     * The entry alarm [index] fired for: the stored one at that place, when
     * it is still the one armed (its time matches).
     */
    fun entryFor(context: Context, index: Int, at: Long): JSONObject? =
        entries(context).getOrNull(index)?.takeIf { it.optLong("at") == at }

    /**
     * The end of the Undo window: an inexact alarm (no wake-up) that
     * refreshes the post. One at a time; a newer result moves it.
     */
    fun armUndoEnd(context: Context, at: Long) {
        try {
            context.getSystemService(AlarmManager::class.java)?.setAndAllowWhileIdle(
                AlarmManager.RTC,
                at + UNDO_MARGIN_MS,
                PendingIntent.getBroadcast(
                    context,
                    TodayNotification.ID,
                    Intent(context, MorningReceiver::class.java).setAction(ACTION_UNDO_END),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't arm the end of Undo", e)
        }
    }

    private fun alarmIntent(context: Context, index: Int, at: Long): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            TodayNotification.ID,
            Intent(context, MorningReceiver::class.java)
                .setAction(ACTION_ALARM)
                .setData(Uri.parse("monivo-today://alarm/$index"))
                .putExtra(EXTRA_AT, at),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}
