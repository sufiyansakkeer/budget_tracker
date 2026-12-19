package com.example.monivo

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.RemoteInput
import androidx.work.WorkInfo
import androidx.work.WorkManager
import io.flutter.FlutterInjector
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

/**
 * The today notification as Monivo draws it on Android (outside: P7,
 * IMPLEMENT.md §3.2.2): notification B's three Record again rows inside the
 * system frame, the system actions under them, the lock screen's public
 * version and, from font scale 1.3, the plain template.
 *
 * Every word comes from Dart (`android_today.dart`) as a spec; this only
 * places them. One id, 1300: a morning, an evening summary and every
 * re-post replace one another.
 *
 * Taps reach [RecordAgainReceiver] (its receiver and its WorkManager queue,
 * shared with the widget) and come here on the widget thread:
 * - a row re-posts at once from its precomputed after spec (the figure
 *   after the save, the row reading "Lunch again", Undo first), then queues
 *   `monivo://today?action=ra<slot>&payload=…` for the Dart side, which
 *   saves through the one outside path and re-posts what came of it;
 * - Undo, the typed New and a new word's categories queue the same way; the
 *   typed reply's spinner stays until Dart re-posts;
 * - a queued action that fails before Dart runs puts the post back with
 *   "Couldn’t record it. Try again.".
 *
 * All state lives in the `monivo_today` preferences and is only touched on
 * the widget thread ([HomeScreenWidgetProvider.worker]).
 */
object TodayNotification {
    private const val TAG = "MonivoToday"

    /** `NotificationService.todayNotificationId`. */
    const val ID = 1300

    /** The plugin's morning id, shown by older builds; replaced by 1300. */
    private const val LEGACY_MORNING_ID = 1001

    /** The plugin's channel (`NotificationService.channelId`). */
    private const val CHANNEL_ID = "budget_reminders"
    private const val CHANNEL_NAME = "Budget Reminders"
    private const val CHANNEL_DESCRIPTION = "Daily Today's Safe Spending reminder and evening summary"
    private const val COLOR = 0xFF0D2477.toInt()

    /** home_widget keys Dart writes (`AndroidTodayBridge`). */
    const val POST_KEY = "monivo_today.post"
    const val SCHEDULE_KEY = "monivo_today.schedule"

    /** The action rows and actions send ([RecordAgainReceiver]). */
    const val ACTION = "com.example.monivo.today.ACTION"
    private const val EXTRA_ACTION = "com.example.monivo.today.ACTION_ID"
    private const val EXTRA_PAYLOAD = "com.example.monivo.today.PAYLOAD"
    private const val KEY_INPUT = "monivo_today_input"

    /**
     * The plugin's tap intent (flutter_local_notifications 19.5.0,
     * `FlutterLocalNotificationsPlugin.java`): MainActivity routes it to
     * `NotificationService.handleNotificationResponse`, cold or warm.
     */
    private const val SELECT_NOTIFICATION = "SELECT_NOTIFICATION"
    private const val PLUGIN_ID = "notificationId"
    private const val PLUGIN_PAYLOAD = "payload"
    private const val PLUGIN_ACTION_ID = "actionId"

    /** How long a tap's re-post waits for Dart before a quiet re-post may replace it. */
    private const val PENDING_MS = 8_000L

    /** How often a queued action is looked at until it has run. */
    private const val QUEUE_CHECK_MS = 2_000L

    /** From this font scale the rows don't fit: the plain template. */
    private const val LARGE_TEXT = 1.3f

    private const val STATE = "monivo_today"
    private const val CURRENT = "current"
    private const val PENDING_UNTIL = "pendingUntil"
    private const val SHOWN_KIND = "shownKind"
    private const val SHOWN_DAY = "shownDay"
    private const val POSTED = "posted"
    private const val POST_SEQ = "postSeq"
    private const val SCHEDULE_SEQ = "scheduleSeq"

    const val KIND_EVENING = "evening"

    /** The typed reply's action id (`TodayIds.typed`). */
    private const val TYPED = "new"

    private val ROWS = intArrayOf(R.id.today_row0, R.id.today_row1, R.id.today_row2)
    private val NAMES = intArrayOf(R.id.today_row0_name, R.id.today_row1_name, R.id.today_row2_name)
    private val AMOUNTS = intArrayOf(R.id.today_row0_amount, R.id.today_row1_amount, R.id.today_row2_amount)

    internal fun state(context: Context): SharedPreferences =
        context.getSharedPreferences(STATE, Context.MODE_PRIVATE)

    /**
     * The Flutter loader, on the main thread, before anything queues work
     * for home_widget's worker (as [RecordAgainReceiver] does).
     */
    fun ensureFlutter(context: Context) {
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
        } catch (e: Exception) {
            Log.e(TAG, "Flutter didn't load", e)
        }
    }

    // ── Commands from Dart ──────────────────────────────────────────────

    /**
     * Applies what Dart stored since the last time: a post, a new schedule.
     * Each command is applied once (its `seq`). Runs on the widget thread.
     */
    fun applyCommands(context: Context) {
        val stored = HomeScreenWidgetProvider.prefs(context)
        val state = state(context)
        readJson(stored.getString(POST_KEY, null))?.let { command ->
            val seq = command.optLong("seq")
            if (seq > state.getLong(POST_SEQ, 0)) {
                state.edit().putLong(POST_SEQ, seq).commit()
                val spec = command.optJSONObject("spec")
                if (spec != null) applyPost(context, spec, command.optBoolean("force"))
            }
        }
        readJson(stored.getString(SCHEDULE_KEY, null))?.let { command ->
            val seq = command.optLong("seq")
            if (seq > state.getLong(SCHEDULE_SEQ, 0)) {
                state.edit().putLong(SCHEDULE_SEQ, seq).commit()
                MorningScheduler.arm(context)
            }
        }
    }

    private fun applyPost(context: Context, spec: JSONObject, force: Boolean) {
        val state = state(context)
        if (!force) {
            // A quiet re-post (a refresh) never replaces a tap's re-post that
            // waits for its save, an evening summary, or a post swiped away.
            val now = System.currentTimeMillis()
            if (state.getLong(PENDING_UNTIL, 0) > now) return
            if (!isShowing(context)) return
            if (state.getString(SHOWN_KIND, null) == KIND_EVENING &&
                state.getString(SHOWN_DAY, null) == WidgetPayload.today()
            ) return
        }
        state.edit().remove(PENDING_UNTIL).commit()
        post(context, spec)
    }

    // ── Posting ─────────────────────────────────────────────────────────

    /**
     * Posts [spec] under [ID]. A spec for another day is never posted.
     * [alert]: a morning or evening, which sounds; every re-post is silent.
     * Returns true when posted.
     */
    fun post(context: Context, spec: JSONObject, alert: Boolean = spec.optBoolean("alert")): Boolean {
        val day = spec.optString("day")
        if (day != WidgetPayload.today()) {
            Log.d(TAG, "Spec for $day not posted")
            return false
        }
        val manager = NotificationManagerCompat.from(context)
        // Notifications off, or POST_NOTIFICATIONS not granted (Android 13+).
        if (!manager.areNotificationsEnabled()) return false
        ensureChannel(context)
        val notification = try {
            build(context, spec, alert)
        } catch (e: Exception) {
            Log.e(TAG, "Couldn't build the today post", e)
            return false
        }
        try {
            // So a morning or evening sounds even when it replaces a post.
            if (alert) manager.cancel(ID)
            manager.cancel(LEGACY_MORNING_ID)
            manager.notify(ID, notification)
        } catch (e: SecurityException) {
            Log.w(TAG, "Not allowed to post", e)
            return false
        }
        val state = state(context)
        state.edit()
            .putString(CURRENT, spec.toString())
            .putString(SHOWN_KIND, spec.optString("kind"))
            .putString(SHOWN_DAY, day)
            .putLong(POSTED, state.getLong(POSTED, 0) + 1)
            .commit()
        // The end of Undo (about ten minutes): a quiet refresh re-posts the
        // post without it.
        val now = System.currentTimeMillis()
        val undoEnd = when {
            spec.has("undoEnd") -> spec.optLong("undoEnd")
            spec.has("undoFor") -> now + spec.optLong("undoFor")
            else -> 0L
        }
        if (undoEnd > now) MorningScheduler.armUndoEnd(context, undoEnd)
        return true
    }

    private fun build(context: Context, spec: JSONObject, alert: Boolean): android.app.Notification {
        val title = spec.optString("title")
        val body = spec.optString("body")
        val payload = spec.optString("payload")
        val rows = spec.optJSONArray("rows") ?: JSONArray()
        // From font scale 1.3 three rows don't fit: B's plain template.
        val large = context.resources.configuration.fontScale >= LARGE_TEXT
        val useRows = !large && rows.length() > 0
        val now = System.currentTimeMillis()

        val publicVersion = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(COLOR)
            .setContentTitle(spec.optString("publicTitle", title))
            .build()

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(COLOR)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(open(context, spec.optString("tap", payload), null, 0))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setSilent(!alert)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setShowWhen(true)
            // The lock screen gets the figure only: no rows, no names.
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(publicVersion)
        val until = spec.optLong("until")
        if (until > now) builder.setTimeoutAfter(until - now)

        if (useRows) {
            builder.setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setCustomContentView(content(context, spec, rows, expanded = false))
                .setCustomBigContentView(content(context, spec, rows, expanded = true))
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(body))
        }
        val actions = spec.optJSONArray(if (useRows) "actions" else "plain") ?: JSONArray()
        for (i in 0 until actions.length()) {
            val spec = actions.optJSONObject(i) ?: continue
            builder.addAction(action(context, spec, payload, i))
        }
        return builder.build()
    }

    /** The title, the text and (expanded) the rows. */
    private fun content(context: Context, spec: JSONObject, rows: JSONArray, expanded: Boolean): RemoteViews =
        RemoteViews(context.packageName, R.layout.notification_rows).apply {
            setTextViewText(R.id.today_title, spec.optString("title"))
            setTextViewText(R.id.today_text, spec.optString("body"))
            if (!expanded) {
                setInt(R.id.today_text, "setMaxLines", 1)
                setViewVisibility(R.id.today_rows, android.view.View.GONE)
                return@apply
            }
            val payload = spec.optString("payload")
            for (i in ROWS.indices) {
                val row = rows.optJSONObject(i)
                if (row == null) {
                    setViewVisibility(ROWS[i], android.view.View.GONE)
                    continue
                }
                setViewVisibility(ROWS[i], android.view.View.VISIBLE)
                setTextViewText(NAMES[i], row.optString("name"))
                setTextViewText(AMOUNTS[i], row.optString("amount"))
                setContentDescription(ROWS[i], row.optString("spoken"))
                setOnClickPendingIntent(
                    ROWS[i],
                    background(context, row.optString("action"), payload, mutable = false),
                )
            }
        }

    private fun action(context: Context, a: JSONObject, payload: String, index: Int): NotificationCompat.Action {
        val id = a.optString("id")
        val title = a.optString("title")
        return when (a.optString("kind")) {
            "input" -> {
                val input = RemoteInput.Builder(KEY_INPUT)
                    .setLabel(a.optString("hint", title))
                    .build()
                NotificationCompat.Action.Builder(0, title, background(context, id, payload, mutable = true))
                    .addRemoteInput(input)
                    .setAllowGeneratedReplies(false)
                    .setSemanticAction(NotificationCompat.Action.SEMANTIC_ACTION_REPLY)
                    .setShowsUserInterface(false)
                    .build()
            }
            "foreground" -> NotificationCompat.Action.Builder(0, title, open(context, payload, id, index + 1))
                // App lock on: the phone's unlock first (API 31+), then
                // Monivo's own lock in the outside window.
                .setAuthenticationRequired(a.optBoolean("auth"))
                .setShowsUserInterface(true)
                .build()
            else -> NotificationCompat.Action.Builder(0, title, background(context, id, payload, mutable = false))
                .setShowsUserInterface(false)
                .build()
        }
    }

    /** A row or background action: to [RecordAgainReceiver], then here. */
    private fun background(context: Context, actionId: String, payload: String, mutable: Boolean): PendingIntent {
        val intent = Intent(context, RecordAgainReceiver::class.java)
            .setAction(ACTION)
            // One PendingIntent per action id (extras don't tell them apart).
            .setData(Uri.parse("monivo-today://action/$actionId"))
            .putExtra(EXTRA_ACTION, actionId)
            .putExtra(EXTRA_PAYLOAD, payload)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        flags = flags or if (mutable && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // RemoteInput fills the reply into the intent.
            PendingIntent.FLAG_MUTABLE
        } else if (mutable) {
            0
        } else {
            PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getBroadcast(context, ID, intent, flags)
    }

    /**
     * Opens Monivo. A tap ([actionId] null) or Other / Check / Convert goes
     * through the plugin's tap intent to MainActivity; Add expense while
     * locked opens Quick add in the outside window, behind Monivo's lock.
     */
    private fun open(context: Context, payload: String, actionId: String?, index: Int): PendingIntent {
        if (actionId == "lockadd") {
            val intent = OutsideActivity.intent(
                context,
                mode = OutsideActivity.MODE_QUICK_ADD,
                source = "notification",
            )
            return PendingIntent.getActivity(
                context,
                ID + 50,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val intent = (context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java))
            .setAction(SELECT_NOTIFICATION)
            .putExtra(PLUGIN_ID, ID)
            .putExtra(PLUGIN_PAYLOAD, payload)
        if (actionId != null) intent.putExtra(PLUGIN_ACTION_ID, actionId)
        return PendingIntent.getActivity(
            context,
            ID + index,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        // The app's own channel, as NotificationService creates it.
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, CHANNEL_NAME, NotificationManager.IMPORTANCE_HIGH)
                .apply { description = CHANNEL_DESCRIPTION },
        )
    }

    fun isShowing(context: Context): Boolean = try {
        context.getSystemService(NotificationManager::class.java)
            ?.activeNotifications?.any { it.id == ID } == true
    } catch (e: Exception) {
        false
    }

    // ── Taps ────────────────────────────────────────────────────────────

    /**
     * A row or action on the today post. Runs on the widget thread, called
     * by [RecordAgainReceiver].
     */
    fun onAction(context: Context, intent: Intent) {
        val actionId = intent.getStringExtra(EXTRA_ACTION)?.takeIf { it.isNotEmpty() } ?: return
        val payload = intent.getStringExtra(EXTRA_PAYLOAD) ?: return
        val state = state(context)
        val current = readJson(state.getString(CURRENT, null))
        val typed = RemoteInput.getResultsFromIntent(intent)
            ?.getCharSequence(KEY_INPUT)?.toString()?.trim()

        if (actionId == TYPED && typed.isNullOrEmpty()) {
            // An empty reply: put the post back (the spinner goes).
            current?.let { post(context, it, alert = false) }
            return
        }

        // A row: the figures change now, from the after spec of the post
        // that was tapped (only when it is the one showing).
        val revert: JSONObject? = current
        var failed = current?.optString("failed")
        if (actionId.startsWith("ra") && current != null && current.optString("payload") == payload) {
            val after = rowOf(current, actionId)?.optJSONObject("after")
            if (after != null && post(context, after, alert = false)) {
                state.edit()
                    .putLong(PENDING_UNTIL, System.currentTimeMillis() + PENDING_MS)
                    .commit()
                failed = after.optString("failed")
            }
        }

        val uri = Uri.parse("monivo://today").buildUpon()
            .appendQueryParameter("action", actionId)
            .appendQueryParameter("payload", payload)
            .apply { if (!typed.isNullOrEmpty()) appendQueryParameter("input", typed) }
            .build()
            .toString()
        val work = RecordAgainReceiver.enqueue(context, uri)
        val posted = state.getLong(POSTED, 0)
        if (work == null) {
            fail(context, revert, failed, posted)
        } else {
            HomeScreenWidgetProvider.worker.postDelayed(
                { watch(context, work, revert, failed, posted) },
                QUEUE_CHECK_MS,
            )
        }
    }

    private fun rowOf(spec: JSONObject, actionId: String): JSONObject? {
        val rows = spec.optJSONArray("rows") ?: return null
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            if (row.optString("action") == actionId) return row
        }
        return null
    }

    /**
     * A queued action that failed or was cancelled before Dart ran stores
     * no result: put back the post as it was before the tap, saying so.
     * Looked at until it has run or something newer was posted.
     */
    private fun watch(context: Context, id: UUID, revert: JSONObject?, failed: String?, posted: Long) {
        val work = try {
            WorkManager.getInstance(context).getWorkInfoById(id).get()?.state
        } catch (e: Exception) {
            null
        }
        // Nothing posted since the tap (Dart hasn't answered).
        val untouched = state(context).getLong(POSTED, 0) <= posted
        when {
            !untouched -> return
            work == WorkInfo.State.FAILED || work == WorkInfo.State.CANCELLED -> {
                Log.e(TAG, "Queued action $work")
                fail(context, revert, failed, posted)
            }
            work == null || !work.isFinished -> HomeScreenWidgetProvider.worker.postDelayed(
                { watch(context, id, revert, failed, posted) },
                QUEUE_CHECK_MS,
            )
        }
    }

    private fun fail(context: Context, revert: JSONObject?, failed: String?, posted: Long) {
        if (revert == null) return
        if (state(context).getLong(POSTED, 0) > posted) return
        val back = JSONObject(revert.toString())
        if (!failed.isNullOrEmpty()) back.put("body", failed)
        // Undo leaves with the save that never happened.
        back.remove("undoEnd")
        back.remove("undoFor")
        state(context).edit().remove(PENDING_UNTIL).commit()
        post(context, back, alert = false)
    }

    // ── Alarms ──────────────────────────────────────────────────────────

    /** A scheduled morning or evening is due: post it, sounding. */
    fun postScheduled(context: Context, spec: JSONObject) {
        state(context).edit().remove(PENDING_UNTIL).commit()
        post(context, spec, alert = true)
    }

    /**
     * The end of Undo: when the post still shows, Dart re-posts it from
     * today's figures, quietly, without the result.
     */
    fun refreshIfShowing(context: Context) {
        if (!isShowing(context)) return
        if (RecordAgainReceiver.enqueue(context, "monivo://today?op=refresh") == null) {
            Log.w(TAG, "Couldn't queue the refresh")
        }
    }

    internal fun readJson(text: String?): JSONObject? = try {
        text?.let { JSONObject(it) }
    } catch (e: Exception) {
        null
    }
}
