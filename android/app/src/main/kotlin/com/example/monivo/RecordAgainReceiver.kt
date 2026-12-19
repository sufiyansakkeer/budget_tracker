package com.example.monivo

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import es.antonborri.home_widget.HomeWidgetBackgroundWorker
import io.flutter.FlutterInjector
import java.nio.ByteBuffer
import java.security.MessageDigest
import java.util.UUID
import java.util.concurrent.TimeUnit

/**
 * Record again on the home-screen widget (outside: P1, IMPLEMENT.md §3.1):
 * one tap records a usual purchase without opening Monivo.
 *
 * A button's tap arrives here (not exported; only the widget's own
 * PendingIntents reach it). On the widget thread, in order:
 * 1. a key is made for the tap, and from it the expense id the app will
 *    save under (uuid v5, as `RecordFromOutsideUseCase.expenseIdFor`), so
 *    Undo can carry the id at once;
 * 2. a pending overlay ([WidgetPending]) is written: the item's
 *    after-figures and its "added" row, for about 10 s;
 * 3. the save is queued for home_widget's background worker (WorkManager,
 *    one at a time, `APPEND_OR_REPLACE`, so one failed save never fails the
 *    taps after it); the Dart side saves through the app when it is open,
 *    else on its own, and stores a reply under the tap's key. A queued save
 *    that fails before Dart runs is marked failed here;
 * 4. every widget is redrawn from the overlay, so the figures change about
 *    as fast as the launcher's ripple ends;
 * 5. a redraw is set for when the overlay ends (an inexact alarm, which
 *    survives this process, and a delayed post, which is on time while the
 *    process lives).
 *
 * Undo works the same way: the figures go back at once and the undo is
 * queued behind the save. A failed save puts the widget back with "Couldn’t
 * record it. Try again." once its reply is stored (the Dart side asks the
 * widget to redraw after storing it).
 */
class RecordAgainReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "MonivoWidget"
        private const val ACTION_RECORD = "com.example.monivo.widget.RECORD_AGAIN"
        private const val ACTION_UNDO = "com.example.monivo.widget.UNDO"
        private const val ACTION_EXPIRE = "com.example.monivo.widget.UNDO_EXPIRED"

        /** Which button the tap came from (an extra; the URI is the item's own). */
        private const val SLOT = "com.example.monivo.widget.SLOT"

        /** How long Undo stays on the widget (the design's "about 10 s"). */
        private const val UNDO_MS = 10_000L

        /** How long an undo's overlay holds the old figures at most. */
        private const val UNDO_HOLD_MS = 10_000L

        /**
         * home_widget's own queue (HomeWidgetBackgroundWorker, 0.9.2+1): the
         * unique work name and the input key its worker reads. Shared, so
         * the widget's saves stay in order with every other background tap.
         */
        private const val WORK_NAME = "home_widget_background"
        private const val WORK_URI = "uri_data"

        /** How often a queued save is looked at until it has run. */
        private const val QUEUE_CHECK_MS = 2_000L

        /** How long a tap waits for its save to be stored before drawing. */
        private const val QUEUE_WAIT_MS = 1_000L

        /** The inexact alarm's window (it may come later on Android 12+). */
        private const val EXPIRY_WINDOW_MS = 5_000L

        /** Never change: `monivoOutsideNamespace` in record_from_outside_usecase.dart. */
        private val NAMESPACE: UUID = UUID.fromString("b6c1e7a2-4f3d-4c8e-9a51-2d7f0e3b9c64")

        /**
         * The expense id the app saves a tap under: uuid v5 (RFC 4122 §4.3,
         * SHA-1) of [key] in the outside namespace, as Dart's
         * `Uuid().v5(monivoOutsideNamespace, key)`.
         */
        fun expenseIdFor(key: String): String {
            val ns = ByteBuffer.allocate(16)
                .putLong(NAMESPACE.mostSignificantBits)
                .putLong(NAMESPACE.leastSignificantBits)
                .array()
            val sha1 = MessageDigest.getInstance("SHA-1")
            sha1.update(ns)
            sha1.update(key.toByteArray(Charsets.UTF_8))
            val hash = sha1.digest()
            hash[6] = ((hash[6].toInt() and 0x0f) or 0x50).toByte()
            hash[8] = ((hash[8].toInt() and 0x3f) or 0x80).toByte()
            val buffer = ByteBuffer.wrap(hash, 0, 16)
            return UUID(buffer.long, buffer.long).toString()
        }

        /** The PendingIntents the widget's buttons send here. */
        internal fun actions(context: Context): RecordAgainActions = object : RecordAgainActions {
            override fun record(item: RecordAgainItem): PendingIntent {
                // The item's URI exactly as the app wrote it (each purchase's
                // is distinct, so the PendingIntents don't replace one
                // another); the receiver appends the key to it.
                val intent = Intent(context, RecordAgainReceiver::class.java)
                    .setAction(ACTION_RECORD)
                    .setData(Uri.parse(item.uri))
                    .putExtra(SLOT, item.slot)
                return PendingIntent.getBroadcast(
                    context,
                    100 + item.slot.coerceIn(0, 9),
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            }

            override fun undo(expenseId: String): PendingIntent =
                broadcast(context, 200, ACTION_UNDO, undoUri(expenseId, token = null))
        }

        private fun broadcast(context: Context, requestCode: Int, action: String, uri: Uri?): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                requestCode,
                Intent(context, RecordAgainReceiver::class.java).setAction(action).setData(uri),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

        // outside: P7 ── the today notification's rows and actions come to
        // this receiver too, and queue in the same WorkManager queue.
        /**
         * Queues [uri] for home_widget's background worker, behind every
         * earlier tap (`APPEND_OR_REPLACE`, as [forward]). Null when it
         * couldn't be queued.
         */
        internal fun enqueue(context: Context, uri: String): UUID? = try {
            val request = OneTimeWorkRequestBuilder<HomeWidgetBackgroundWorker>()
                .setInputData(workDataOf(WORK_URI to uri))
                .build()
            WorkKeeper.ensure(context)
            WorkManager.getInstance(context)
                .enqueueUniqueWork(WORK_NAME, ExistingWorkPolicy.APPEND_OR_REPLACE, request)
            request.id
        } catch (e: Exception) {
            Log.e(TAG, "Couldn't queue $uri", e)
            null
        }
        // end outside: P7

        private fun undoUri(expenseId: String, token: String?): Uri =
            Uri.parse("monivo://undo").buildUpon()
                .appendQueryParameter("id", expenseId)
                .appendQueryParameter("src", "widget")
                .apply { if (token != null) appendQueryParameter("reply", token) }
                .build()
    }

    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        // outside: P7 ── a row or action on the today notification.
        if (intent.action == TodayNotification.ACTION) {
            TodayNotification.ensureFlutter(app)
            HomeScreenWidgetProvider.onWorker(this) { TodayNotification.onAction(app, intent) }
            return
        }
        // end outside: P7
        when (intent.action) {
            ACTION_RECORD, ACTION_UNDO -> {
                // The worker starts a Flutter engine, which needs the loader
                // ready; it must be started on the main thread, as
                // home_widget's own receiver does.
                try {
                    val loader = FlutterInjector.instance().flutterLoader()
                    loader.startInitialization(app)
                    loader.ensureInitializationComplete(app, null)
                } catch (e: Exception) {
                    Log.e(TAG, "Flutter didn't load", e)
                }
            }
        }
        when (intent.action) {
            ACTION_RECORD -> {
                // Felt at once, before any drawing (the launcher's ripple is
                // the visual answer).
                confirmHaptic(app)
                val slot = intent.getIntExtra(SLOT, -1)
                HomeScreenWidgetProvider.onWorker(this) { record(app, intent.data, slot) }
            }
            ACTION_UNDO -> HomeScreenWidgetProvider.onWorker(this) { undo(app, intent.data) }
            ACTION_EXPIRE -> HomeScreenWidgetProvider.onWorker(this) { expire(app) }
        }
    }

    /** One tap on a Record again button. Runs on the widget thread. */
    private fun record(context: Context, data: Uri?, slot: Int) {
        if (data == null) return
        val started = SystemClock.elapsedRealtime()
        val prefs = HomeScreenWidgetProvider.prefs(context)
        val now = System.currentTimeMillis()
        val today = WidgetPayload.today()
        // The stored URI as the app wrote it (Uri keeps the encoded form).
        val template = data.toString()

        // A second tap while the first is still showing (a double tap that
        // beat the redraw): once is enough. A failed one can be tried again.
        val active = WidgetPending.read(prefs)?.takeIf { it.isActive(now, today) }
        if (active != null && active.op == WidgetPending.RECORD &&
            WidgetReply.read(prefs, active.token)?.ok != false
        ) {
            Log.d(TAG, "Record again: already recording, tap ignored")
            HomeScreenWidgetProvider.draw(context)
            return
        }
        // Yesterday's buttons never record into today: just redraw (the
        // widget then shows the day has changed).
        if (data.getQueryParameter("day") != today) {
            HomeScreenWidgetProvider.draw(context)
            return
        }

        val outside = OutsidePayload.read(prefs)
        val item = outside?.items?.let { items ->
            items.firstOrNull { it.slot == slot && it.uri == template }
                ?: items.firstOrNull { it.uri == template }
        }
        val key = UUID.randomUUID().toString()
        val expenseId = expenseIdFor(key)
        val until = now + UNDO_MS
        val before = outside?.now
        if (outside != null && item != null && before != null) {
            WidgetPending(
                op = WidgetPending.RECORD,
                token = key,
                expenseId = expenseId,
                slot = item.slot,
                asOf = today,
                base = outside.updatedAt,
                until = until,
                figures = item.after,
                before = before,
                added = item.added,
                stays = item.after?.stays,
                undoSpoken = item.undoSpoken,
            ).write(prefs)
        } else {
            // What was tapped is no longer in the payload: record it all the
            // same (the tap carries the purchase), without the overlay.
            WidgetPending.clear(prefs)
        }
        WidgetReply.sweep(prefs)

        // The save first, so the background engine starts while we draw.
        forward(context, "$template&key=$key&src=widget&reply=$key", key)
        HomeScreenWidgetProvider.draw(context)
        expireAt(context, until)
        Log.d(TAG, "Record again: slot $slot drawn in ${SystemClock.elapsedRealtime() - started} ms")
    }

    /** Undo on the widget. Runs on the widget thread. */
    private fun undo(context: Context, data: Uri?) {
        val expenseId = data?.getQueryParameter("id")?.takeIf { it.isNotEmpty() } ?: return
        val prefs = HomeScreenWidgetProvider.prefs(context)
        val now = System.currentTimeMillis()
        val today = WidgetPayload.today()
        val token = "undo-$expenseId"
        val recorded = WidgetPending.read(prefs)
        val until = now + UNDO_HOLD_MS
        if (recorded != null && recorded.op == WidgetPending.RECORD && recorded.expenseId == expenseId) {
            // The figures go back at once; Record again returns.
            WidgetPending(
                op = WidgetPending.UNDO,
                token = token,
                expenseId = expenseId,
                slot = recorded.slot,
                asOf = today,
                base = OutsidePayload.read(prefs)?.updatedAt ?: "",
                until = until,
                figures = recorded.before,
                before = null,
                added = null,
                stays = null,
                undoSpoken = null,
            ).write(prefs)
        } else {
            WidgetPending.clear(prefs)
        }
        WidgetReply.sweep(prefs)
        // Queued behind the save (WorkManager APPEND), so it never runs first.
        forward(context, undoUri(expenseId, token).toString(), token)
        HomeScreenWidgetProvider.draw(context)
        expireAt(context, until)
    }

    /** The overlay's time is up: drop it and redraw. Runs on the widget thread. */
    private fun expire(context: Context) {
        val prefs = HomeScreenWidgetProvider.prefs(context)
        val pending = WidgetPending.read(prefs)
        if (pending != null && !pending.isActive(System.currentTimeMillis(), WidgetPayload.today())) {
            WidgetPending.clear(prefs)
            WidgetReply.sweep(prefs)
        }
        HomeScreenWidgetProvider.draw(context)
    }

    /**
     * Queues [uri] for home_widget's background worker, as its receiver
     * does, but with `APPEND_OR_REPLACE`: with home_widget's `APPEND`, one
     * save that failed would fail every save queued after it.
     */
    private fun forward(context: Context, uri: String, token: String) {
        try {
            val request = OneTimeWorkRequestBuilder<HomeWidgetBackgroundWorker>()
                .setInputData(workDataOf(WORK_URI to uri))
                .build()
            WorkKeeper.ensure(context)
            val queued = WorkManager.getInstance(context)
                .enqueueUniqueWork(WORK_NAME, ExistingWorkPolicy.APPEND_OR_REPLACE, request)
            // Stored before the (slow, killable) draw: if the process dies
            // mid-draw the save still runs. Bounded, on the widget thread.
            try {
                queued.result.get(QUEUE_WAIT_MS, TimeUnit.MILLISECONDS)
            } catch (e: Exception) {
                Log.w(TAG, "Queue not confirmed yet for $token", e)
            }
            HomeScreenWidgetProvider.worker.postDelayed(
                { watch(context, request.id, token) },
                QUEUE_CHECK_MS,
            )
        } catch (e: Exception) {
            Log.e(TAG, "Couldn't queue $uri", e)
            fail(context, token)
        }
    }

    /**
     * A queued save that failed or was cancelled before Dart ran (its engine
     * didn't start) stores no reply; mark it failed so the widget says so.
     * Looked at again until it has run or the overlay has ended.
     */
    private fun watch(context: Context, id: UUID, token: String) {
        val state = try {
            WorkManager.getInstance(context).getWorkInfoById(id).get()?.state
        } catch (e: Exception) {
            null
        }
        val pending = WidgetPending.read(HomeScreenWidgetProvider.prefs(context))
        val current = pending != null && pending.token == token &&
            pending.isActive(System.currentTimeMillis(), WidgetPayload.today())
        when {
            !current -> return
            state == WorkInfo.State.FAILED || state == WorkInfo.State.CANCELLED -> {
                Log.e(TAG, "Queued save $state")
                fail(context, token)
            }
            state == null || !state.isFinished ->
                HomeScreenWidgetProvider.worker.postDelayed({ watch(context, id, token) }, QUEUE_CHECK_MS)
        }
    }

    /**
     * Stores a failed reply for [token] (as the Dart side would) and
     * redraws: the widget goes back and says "Couldn’t record it. Try
     * again." until the overlay ends, when [expire] clears both.
     */
    private fun fail(context: Context, token: String) {
        HomeScreenWidgetProvider.prefs(context).edit()
            .putString("${WidgetReply.PREFIX}$token", """{"status":"failed","ok":false}""")
            .commit()
        HomeScreenWidgetProvider.draw(context)
    }

    /**
     * Redraws when the overlay ends. The alarm is inexact and needs no
     * exact-alarm permission (it may come late on Android 12+, which allows
     * itself to stretch short windows); the delayed post is on time while
     * this process lives, which it usually does while the save runs.
     */
    private fun expireAt(context: Context, until: Long) {
        HomeScreenWidgetProvider.worker.postDelayed(
            { expire(context) },
            (until - System.currentTimeMillis() + 150).coerceAtLeast(0),
        )
        try {
            context.getSystemService(AlarmManager::class.java)?.setWindow(
                AlarmManager.RTC,
                until + 150,
                EXPIRY_WINDOW_MS,
                broadcast(context, 300, ACTION_EXPIRE, null),
            )
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't set the Undo alarm", e)
        }
    }

    /**
     * A light confirm, as the app's `AppHaptics.confirm()` (off when the
     * app's Vibration setting is off). Android may drop vibration from an
     * app in the background; then the launcher's ripple is the feedback.
     */
    private fun confirmHaptic(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        try {
            val settings = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            if (!settings.getBoolean("flutter.haptics_enabled", true)) return
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                context.getSystemService(VibratorManager::class.java)?.defaultVibrator
            } else {
                context.getSystemService(Vibrator::class.java)
            } ?: return
            if (!vibrator.hasVibrator()) return
            vibrator.vibrate(VibrationEffect.createPredefined(VibrationEffect.EFFECT_CLICK))
        } catch (e: Exception) {
            Log.w(TAG, "No haptic", e)
        }
    }
}

/**
 * WorkManager turns its `RescheduleReceiver` on when its queue fills and off
 * when it empties. Each switch is a PACKAGE_CHANGED, and the launcher answers
 * it by rebuilding every Monivo widget, which flashes the widget's initial
 * layout (twice per Record again tap). One unique, far-off piece of work
 * keeps the queue from ever emptying, so the receiver stays on (Glance's
 * widget runtime does the same).
 */
internal object WorkKeeper {
    private const val NAME = "monivo_keep_work_enabled"
    private const val DAYS = 3650L

    fun ensure(context: Context) {
        try {
            WorkManager.getInstance(context).enqueueUniqueWork(
                NAME,
                ExistingWorkPolicy.KEEP,
                OneTimeWorkRequestBuilder<KeepWorker>()
                    .setInitialDelay(DAYS, TimeUnit.DAYS)
                    .build(),
            )
        } catch (e: Exception) {
            Log.w("MonivoWidget", "Couldn't keep WorkManager's receiver on", e)
        }
    }
}

/** Never meant to run; if it ever does, it does nothing (and is put back). */
class KeepWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        WorkKeeper.ensure(applicationContext)
        return Result.success()
    }
}
