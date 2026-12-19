package com.example.monivo

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * The today post's receiver (outside: P7). Not exported: only Monivo's
 * alarms and its own broadcasts reach it.
 * - [MorningScheduler.ACTION_ALARM]: a morning or evening is due; it is
 *   posted under 1300 directly (natively the morning *is* the today post).
 * - [MorningScheduler.ACTION_UNDO_END]: Undo's ten minutes are over; Dart
 *   re-posts the post quietly without it.
 * - `APPWIDGET_UPDATE`: Dart stored a post or a schedule
 *   (`AndroidTodayBridge`) and asked home_widget's `updateWidget` to
 *   broadcast here, which works from every engine.
 *
 * Everything runs on the widget thread, after the taps queued before it.
 */
class MorningReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        when (intent.action) {
            MorningScheduler.ACTION_ALARM -> {
                val index = intent.data?.lastPathSegment?.toIntOrNull() ?: return
                val at = intent.getLongExtra(MorningScheduler.EXTRA_AT, 0)
                HomeScreenWidgetProvider.onWorker(this) {
                    MorningScheduler.entryFor(app, index, at)?.optJSONObject("spec")?.let {
                        TodayNotification.postScheduled(app, it)
                    }
                }
            }
            MorningScheduler.ACTION_UNDO_END -> {
                TodayNotification.ensureFlutter(app)
                HomeScreenWidgetProvider.onWorker(this) { TodayNotification.refreshIfShowing(app) }
            }
            AppWidgetManager.ACTION_APPWIDGET_UPDATE ->
                HomeScreenWidgetProvider.onWorker(this) { TodayNotification.applyCommands(app) }
        }
    }
}
