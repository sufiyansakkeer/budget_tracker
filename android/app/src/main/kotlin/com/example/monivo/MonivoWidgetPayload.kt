package com.example.monivo

import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Paint
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.RelativeSizeSpan
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * What the app wrote for the home-screen widget: one JSON string built by
 * `HomeWidgetPayload` (lib/features/widgets/home_widget_payload.dart).
 *
 * Every figure and sentence in it is already worked out and formatted by the
 * app, so the widget never formats money or recomputes a budget; it only
 * decides which layout fits and paints it.
 */
internal class WidgetPayload private constructor(
    /** The day the figures are for, `yyyy-MM-dd` in local time. */
    val asOf: String,
    val light: WidgetColors?,
    val dark: WidgetColors?,
    /** Shown once the day has turned since [asOf]. */
    val stale: WidgetMessage,
    val figures: WidgetFigures?,
    val message: WidgetMessage?,
) {
    /** What to show today: the figures or message for today, or the stale message. */
    fun contentFor(today: String): WidgetContent? = when {
        asOf != today -> stale
        figures != null -> figures
        else -> message
    }

    companion object {
        const val KEY = "home_widget_payload"
        private const val VERSION = 3

        /** The stored payload, or null when there is none or it can't be read. */
        fun read(prefs: SharedPreferences): WidgetPayload? = try {
            (prefs.all[KEY] as? String)?.let(::parse)
        } catch (e: Exception) {
            null
        }

        fun parse(raw: String): WidgetPayload? {
            val json = JSONObject(NewCurrencySigns.forSystemFonts(raw))
            // A format this version doesn't know: show "open the app" instead.
            if (json.optInt("v") != VERSION) return null
            val colors = json.optJSONObject("colors")
            return WidgetPayload(
                asOf = json.getString("asOf"),
                light = WidgetColors.parse(colors?.optJSONObject("light")),
                dark = WidgetColors.parse(colors?.optJSONObject("dark")),
                stale = WidgetMessage.parse(json.getJSONObject("stale")),
                figures = if (json.optString("state") == "ready") {
                    WidgetFigures.parse(json)
                } else {
                    null
                },
                message = json.optJSONObject("message")?.let(WidgetMessage::parse),
            )
        }

        /** Today in the device's time zone, in the payload's format. */
        fun today(now: Date = Date()): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
    }
}

/**
 * U+20C4 OMANI RIAL SIGN (Central Bank of Oman, 2025) and U+20C3 UAE DIRHAM
 * SIGN (Central Bank of the UAE, 2025). The app formats OMR and AED with them
 * and draws them from bundled fonts, but a launcher draws widgets with system
 * fonts only (it inflates them in a restricted context that cannot load app
 * fonts). Until the system font has a sign, the widget shows the currency
 * code (as notifications do); once it does, the sign appears with no change
 * here. Not the Arabic abbreviation (ر.ع.): in an English line it reads
 * backwards and its dot runs into the digits ("ع.ر.6.756").
 */
internal object NewCurrencySigns {
    /** Each sign and the currency code that stands in for it. */
    private val FALLBACKS = mapOf(
        "\u20C4" to "OMR\u00A0",
        "\u20C3" to "AED\u00A0",
    )

    private val systemDraws: Map<String, Boolean> by lazy {
        val paint = Paint()
        FALLBACKS.keys.associateWith { paint.hasGlyph(it) }
    }

    /** Whether [text] starts with a sign, which stands at the figures' height. */
    fun startsWithSign(text: String): Boolean = FALLBACKS.keys.any { text.startsWith(it) }

    /** [text] with each sign (and its space) replaced when the system can't draw it. */
    fun forSystemFonts(text: String): String =
        FALLBACKS.entries.fold(text) { out, (sign, fallback) ->
            if (systemDraws[sign] == true || sign !in out) out
            else out.replace("$sign\u00A0", fallback).replace(sign, fallback)
        }
}

internal sealed interface WidgetContent

/**
 * A sentence to act on: a budget that starts later or has ended, no budget,
 * an error, out of date, or not set up. [short] stands in for [title] in the
 * smallest sizes. [action], when set ("Start December"), takes the Add
 * button's place and opens the app, where that action lives.
 */
internal data class WidgetMessage(
    val title: String,
    val body: String,
    val short: String = title,
    val action: String? = null,
) : WidgetContent {
    companion object {
        fun parse(json: JSONObject): WidgetMessage {
            val title = json.getString("title")
            return WidgetMessage(
                title = title,
                body = json.optString("body"),
                short = json.optString("short", title),
                action = json.optJSONObject("action")
                    ?.optString("label")
                    ?.takeIf { it.isNotEmpty() },
            )
        }
    }
}

/** The active budget's figures for today, as the app's Home shows them. */
internal data class WidgetFigures(
    val label: String,
    val shortLabel: String,
    val safe: WidgetMoney,
    val statusLabel: String,
    val statusTone: String,
    val todayProgress: Float,
    val spentLabel: String,
    val spent: String,
    val restLabel: String,
    val rest: String,
    val budgetName: String,
    val daysLeft: String,
    val budgetLeft: String,
    val budgetProgress: Float,
    val budgetTone: String,
    /** Everything above as one sentence, for screen readers. */
    val summary: String,
) : WidgetContent {
    companion object {
        fun parse(json: JSONObject): WidgetFigures {
            val status = json.getJSONObject("status")
            val today = json.getJSONObject("today")
            val budget = json.getJSONObject("budget")
            return WidgetFigures(
                label = json.getString("label"),
                shortLabel = json.getString("shortLabel"),
                safe = WidgetMoney.parse(json.getJSONObject("safe")),
                statusLabel = status.getString("label"),
                statusTone = status.getString("tone"),
                todayProgress = today.getDouble("progress").toFloat(),
                spentLabel = today.getString("spentLabel"),
                spent = today.getString("spent"),
                restLabel = today.getString("restLabel"),
                rest = today.getString("rest"),
                budgetName = budget.getString("name"),
                daysLeft = budget.getString("daysLeft"),
                budgetLeft = budget.getString("left"),
                budgetProgress = budget.getDouble("progress").toFloat(),
                budgetTone = budget.getString("tone"),
                summary = json.getString("summary"),
            )
        }
    }
}

/** A formatted amount in the pieces the app's hero figure sizes differently. */
internal data class WidgetMoney(
    val text: String,
    val sign: String,
    val prefix: String,
    val whole: String,
    val fraction: String,
    val suffix: String,
) {
    /**
     * The hero figure the app's way: the currency symbol and the minor units
     * at half size, so the whole units carry the meaning at a glance.
     *
     * Without [fraction] it is the whole units only, for the smallest sizes:
     * the figure is a floored safe amount, so dropping its minor units
     * rounds it down further and never promises more.
     */
    fun styled(fraction: Boolean = true): CharSequence {
        val out = SpannableStringBuilder()
        fun add(part: String, small: Boolean) {
            if (part.isEmpty()) return
            val start = out.length
            out.append(part)
            if (small) {
                out.setSpan(RelativeSizeSpan(0.5f), start, out.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
        }
        add(sign, small = false)
        // The rial and dirham signs stand at the height of the figures, as
        // the rial's guidelines require; other symbols are set at half size.
        add(prefix, small = !NewCurrencySigns.startsWithSign(prefix))
        add(whole, small = false)
        if (fraction) add(this.fraction, small = true)
        add(suffix, small = true)
        return out
    }

    companion object {
        fun parse(json: JSONObject) = WidgetMoney(
            text = json.getString("text"),
            sign = json.optString("sign"),
            prefix = json.optString("prefix"),
            whole = json.optString("whole"),
            fraction = json.optString("fraction"),
            suffix = json.optString("suffix"),
        )
    }
}

/** The app's palette colours for one brightness. */
internal data class WidgetColors(
    val surface: Int,
    val ink: Int,
    val muted: Int,
    val track: Int,
    val accent: Int,
    val onAccent: Int,
    val divider: Int,
    val positive: Int,
    val caution: Int,
    val critical: Int,
    val neutral: Int,
) {
    fun tone(name: String?): Int = when (name) {
        "positive" -> positive
        "caution" -> caution
        "critical" -> critical
        else -> neutral
    }

    companion object {
        fun parse(json: JSONObject?): WidgetColors? {
            if (json == null) return null
            return try {
                fun c(key: String) = Color.parseColor(json.getString(key))
                WidgetColors(
                    surface = c("surface"),
                    ink = c("ink"),
                    muted = c("muted"),
                    track = c("track"),
                    accent = c("accent"),
                    onAccent = c("onAccent"),
                    divider = c("divider"),
                    positive = c("positive"),
                    caution = c("caution"),
                    critical = c("critical"),
                    neutral = c("neutral"),
                )
            } catch (e: Exception) {
                null
            }
        }

        /** Monivo's Default palette from resources, for before the app has written its own. */
        fun defaults(context: Context, night: Boolean): WidgetColors {
            val config = Configuration(context.resources.configuration).apply {
                uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
                    (if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO)
            }
            val res = context.createConfigurationContext(config)
            return WidgetColors(
                surface = res.getColor(R.color.widget_surface),
                ink = res.getColor(R.color.widget_ink),
                muted = res.getColor(R.color.widget_muted),
                track = res.getColor(R.color.widget_track),
                accent = res.getColor(R.color.widget_accent),
                onAccent = res.getColor(R.color.widget_on_accent),
                divider = res.getColor(R.color.widget_divider),
                positive = res.getColor(R.color.widget_positive),
                caution = res.getColor(R.color.widget_caution),
                critical = res.getColor(R.color.widget_critical),
                neutral = res.getColor(R.color.widget_neutral),
            )
        }
    }
}

// ── outside: P1 ─────────────────────────────────────────────────────────────
// Record again on the widget (IMPLEMENT.md §3.1). The app writes a second
// payload, `monivo_outside` (lib/features/outside/data/outside_payload.dart),
// beside the widget's v3 one; RecordAgainReceiver adds a pending overlay at
// the tap, and the background engine leaves each tap's reply under
// `monivo_outside_reply.<token>` (OutsideReplies in outside_background.dart).

/** A string field, or null when it is missing, JSON null or empty. */
internal fun JSONObject.text(key: String): String? =
    if (!has(key) || isNull(key)) null else optString(key).takeIf { it.isNotEmpty() }

/** The words and fill for left today: now, or after a Record again item. */
internal data class OutsideFigures(
    val over: Boolean,
    /** "₹448.18", or how far over: "₹51.82". */
    val figure: String,
    /** "left today" | "over today". */
    val words: String,
    /** How much of today's amount is used, 0–1. */
    val progress: Float,
    /** "Over today’s amount", when over. */
    val title: String?,
    /** "Today’s amount stays ₹868.18", when over. */
    val stays: String?,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("over", over)
        .put("figure", figure)
        .put("words", words)
        .put("progress", progress.toDouble())
        .apply {
            title?.let { put("title", it) }
            stays?.let { put("stays", it) }
        }

    companion object {
        fun parse(json: JSONObject?): OutsideFigures? {
            if (json == null) return null
            val figure = json.text("figure") ?: return null
            return OutsideFigures(
                over = json.optBoolean("over"),
                figure = figure,
                words = json.text("words") ?: "",
                progress = json.optDouble("progress", 0.0).toFloat()
                    .takeIf { it.isFinite() }?.coerceIn(0f, 1f) ?: 0f,
                title = json.text("title"),
                stays = json.text("stays"),
            )
        }
    }
}

/** One Record again button, worded by the app. */
internal data class RecordAgainItem(
    val slot: Int,
    /** `monivo://record?…` without a key; the receiver adds one at the tap. */
    val uri: String,
    val amount: String,
    /** The description, or its category while App lock is on. */
    val name: String,
    /** The category's stored icon key, drawn from [CategoryGlyphPaths]. */
    val icon: String?,
    /** The category icon's MaterialIcons code point (the fallback); 0 when there is none. */
    val glyph: Int,
    val spoken: String,
    val undoSpoken: String?,
    /** "Lunch ₹120 added, on Ravi’s canteen tab". */
    val added: String,
    val after: OutsideFigures?,
) {
    companion object {
        fun parse(json: JSONObject): RecordAgainItem? {
            val uri = json.text("uri") ?: return null
            val amount = json.text("amount") ?: return null
            return RecordAgainItem(
                slot = json.optInt("slot", -1),
                uri = uri,
                amount = amount,
                name = json.text("name") ?: "",
                icon = json.text("icon"),
                glyph = json.optInt("glyph", 0),
                spoken = json.text("spoken") ?: amount,
                undoSpoken = json.text("undoSpoken"),
                added = json.text("added") ?: amount,
                after = OutsideFigures.parse(json.optJSONObject("after")),
            )
        }
    }
}

/** The line's colours for one brightness (Home's: spent, what is left, over). */
internal data class LineColors(val spent: Int, val rest: Int, val over: Int, val track: Int) {
    companion object {
        fun parse(json: JSONObject?): LineColors? {
            if (json == null) return null
            return try {
                fun c(key: String) = Color.parseColor(json.getString(key))
                LineColors(spent = c("spent"), rest = c("rest"), over = c("over"), track = c("track"))
            } catch (e: Exception) {
                null
            }
        }
    }
}

/** What the app wrote for the surfaces outside it (the widget reads Record again). */
internal class OutsidePayload private constructor(
    val asOf: String,
    /** Changes with every refresh: tells the overlay the payload has caught up. */
    val updatedAt: String,
    val state: String,
    val locked: Boolean,
    /** The app's text is large: the widget offers its one-button layout. */
    val large: Boolean,
    /** Today's figures as they stand (ready only). */
    val now: OutsideFigures?,
    val title: String,
    val failed: String,
    val undo: String,
    /** "names hidden", while App lock is on. */
    val namesHidden: String?,
    /** Nothing to offer yet: "What you buy on two days or more shows here." */
    val empty: String?,
    val items: List<RecordAgainItem>,
    val lineLight: LineColors?,
    val lineDark: LineColors?,
) {
    /** Whether the widget can offer Record again today. */
    fun readyFor(today: String): Boolean = asOf == today && state == "ready" && now != null

    companion object {
        const val KEY = "monivo_outside"
        private const val VERSION = 1

        fun read(prefs: SharedPreferences): OutsidePayload? = try {
            (prefs.all[KEY] as? String)?.let(::parse)
        } catch (e: Exception) {
            null
        }

        fun parse(raw: String): OutsidePayload? {
            val json = JSONObject(NewCurrencySigns.forSystemFonts(raw))
            // A format this version doesn't know: no Record again.
            if (json.optInt("v") != VERSION) return null
            val ra = json.optJSONObject("recordAgain") ?: return null
            val list = ra.optJSONArray("items")
            val items = buildList {
                if (list != null) {
                    for (i in 0 until list.length()) {
                        list.optJSONObject(i)?.let(RecordAgainItem::parse)?.let(::add)
                    }
                }
            }
            val lines = json.optJSONObject("lineColors")
            return OutsidePayload(
                asOf = json.optString("asOf"),
                updatedAt = json.optString("updatedAt"),
                state = json.optString("state"),
                locked = json.optBoolean("locked", true),
                large = json.optString("layout") == "large",
                now = OutsideFigures.parse(json.optJSONObject("now")),
                title = ra.text("title") ?: "",
                failed = ra.text("failed") ?: "",
                undo = ra.text("undo") ?: "",
                namesHidden = ra.text("namesHidden"),
                empty = ra.text("empty"),
                // At most three buttons, as the app offers.
                items = items.take(3),
                lineLight = LineColors.parse(lines?.optJSONObject("light")),
                lineDark = LineColors.parse(lines?.optJSONObject("dark")),
            )
        }
    }
}

/**
 * What the widget shows between a tap and the app catching up: written by
 * [RecordAgainReceiver] at the tap, read by every redraw, ignored once
 * [until] has passed or the day has turned.
 *
 * - `record`: the tapped item's after-figures and its "added" row with Undo,
 *   until the reply says it was saved and the payload has been rewritten
 *   (then the payload's own figures, still with Undo, until [until]).
 * - `undo`: the figures from before the tap and Record again, until the
 *   reply says it was undone and the payload has been rewritten.
 */
internal data class WidgetPending(
    val op: String,
    /** The reply token the tap asked for (the tap key, or "undo-<id>"). */
    val token: String,
    val expenseId: String,
    val slot: Int,
    val asOf: String,
    /** [OutsidePayload.updatedAt] when this was written. */
    val base: String,
    /** Epoch ms when the overlay ends (about 10 s on). */
    val until: Long,
    /** What to show until the payload catches up. */
    val figures: OutsideFigures?,
    /** Record only: today's figures at the tap, which an Undo goes back to. */
    val before: OutsideFigures?,
    val added: String?,
    val stays: String?,
    val undoSpoken: String?,
) {
    fun isActive(nowMs: Long, today: String): Boolean = asOf == today && nowMs < until

    fun write(prefs: SharedPreferences) {
        val json = JSONObject()
            .put("op", op)
            .put("token", token)
            .put("expenseId", expenseId)
            .put("slot", slot)
            .put("asOf", asOf)
            .put("base", base)
            .put("until", until)
            .apply {
                figures?.let { put("figures", it.toJson()) }
                before?.let { put("before", it.toJson()) }
                added?.let { put("added", it) }
                stays?.let { put("stays", it) }
                undoSpoken?.let { put("undoSpoken", it) }
            }
        prefs.edit().putString(KEY, json.toString()).commit()
    }

    companion object {
        const val KEY = "monivo_widget_pending"
        const val RECORD = "record"
        const val UNDO = "undo"

        fun read(prefs: SharedPreferences): WidgetPending? = try {
            (prefs.all[KEY] as? String)?.let { raw ->
                val json = JSONObject(raw)
                WidgetPending(
                    op = json.getString("op"),
                    token = json.getString("token"),
                    expenseId = json.getString("expenseId"),
                    slot = json.optInt("slot", -1),
                    asOf = json.getString("asOf"),
                    base = json.optString("base"),
                    until = json.getLong("until"),
                    figures = OutsideFigures.parse(json.optJSONObject("figures")),
                    before = OutsideFigures.parse(json.optJSONObject("before")),
                    added = json.text("added"),
                    stays = json.text("stays"),
                    undoSpoken = json.text("undoSpoken"),
                )
            }
        } catch (e: Exception) {
            null
        }

        fun clear(prefs: SharedPreferences) {
            prefs.edit().remove(KEY).commit()
        }
    }
}

/** What came of a tap, as the background engine stored it (OutsideReplies). */
internal data class WidgetReply(val ok: Boolean, val status: String) {
    companion object {
        /** OutsideReplies.keyPrefix in outside_background.dart. */
        const val PREFIX = "monivo_outside_reply."

        fun read(prefs: SharedPreferences, token: String): WidgetReply? = try {
            (prefs.all["$PREFIX$token"] as? String)?.let { raw ->
                val json = JSONObject(raw)
                WidgetReply(ok = json.optBoolean("ok"), status = json.optString("status"))
            }
        } catch (e: Exception) {
            null
        }

        /** Removes every stored reply but [keep]'s (Android's are all the widget's). */
        fun sweep(prefs: SharedPreferences, keep: String? = null) {
            val stale = prefs.all.keys.filter { it.startsWith(PREFIX) && it != "$PREFIX$keep" }
            if (stale.isEmpty()) return
            val edit = prefs.edit()
            for (key in stale) edit.remove(key)
            edit.commit()
        }
    }
}

/** What the Record again layouts draw: figures, status and the row under them. */
internal data class RecordAgainView(
    val title: String,
    val namesHidden: String?,
    val large: Boolean,
    val figures: OutsideFigures,
    val row: RecordAgainRow,
    val lineLight: LineColors?,
    val lineDark: LineColors?,
) {
    companion object {
        /**
         * The view for [outside] with [pending] applied, or null when the
         * widget can't offer Record again today.
         */
        fun of(
            outside: OutsidePayload?,
            pending: WidgetPending?,
            reply: WidgetReply?,
            nowMs: Long,
            today: String,
        ): RecordAgainView? {
            if (outside == null || !outside.readyFor(today)) return null
            val base = outside.now ?: return null
            val buttons: RecordAgainRow = if (outside.items.isEmpty()) {
                RecordAgainRow.Empty(outside.empty ?: "")
            } else {
                RecordAgainRow.Buttons(outside.items)
            }
            val active = pending?.takeIf { it.isActive(nowMs, today) }
            // The payload was rewritten after the tap: it holds the result.
            val caughtUp = active != null && reply != null && outside.updatedAt != active.base
            val (figures, row) = when {
                active == null -> base to buttons
                reply?.ok == false -> base to RecordAgainRow.Failed(outside.failed)
                active.op == WidgetPending.RECORD -> {
                    val shown = if (caughtUp) base else active.figures ?: base
                    shown to RecordAgainRow.Added(
                        text = active.added ?: "",
                        stays = if (shown.over) shown.stays ?: active.stays else null,
                        undo = outside.undo,
                        undoSpoken = active.undoSpoken ?: outside.undo,
                        expenseId = active.expenseId,
                    )
                }
                else -> (if (caughtUp) base else active.figures ?: base) to buttons
            }
            return RecordAgainView(
                title = outside.title,
                namesHidden = outside.namesHidden,
                large = outside.large,
                figures = figures,
                row = row,
                lineLight = outside.lineLight,
                lineDark = outside.lineDark,
            )
        }
    }
}

internal sealed interface RecordAgainRow {
    data class Buttons(val items: List<RecordAgainItem>) : RecordAgainRow
    data class Empty(val text: String) : RecordAgainRow
    data class Added(
        val text: String,
        val stays: String?,
        val undo: String,
        val undoSpoken: String,
        val expenseId: String,
    ) : RecordAgainRow
    data class Failed(val text: String) : RecordAgainRow
}
// ── end outside: P1 ─────────────────────────────────────────────────────────
