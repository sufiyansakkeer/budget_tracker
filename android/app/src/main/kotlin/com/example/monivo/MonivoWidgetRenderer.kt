package com.example.monivo

import android.app.PendingIntent
import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.SpannableStringBuilder
import android.util.Log
import android.util.SizeF
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.RemoteViews
import android.widget.TextView
import androidx.annotation.LayoutRes
import androidx.annotation.RequiresApi
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * The widget's layouts, **richest first**. For a given widget size the first
 * one that fits is used ([WidgetRenderer.choose]); what fits depends on the
 * space the launcher gives the widget and on how much room each layout's
 * content needs at the current font and display size
 * ([WidgetRenderer.sizedLayouts]).
 *
 * Content priority, highest first: the amount; what it is (label) and its
 * status; today's spending against it; the budget behind it; Add expense.
 * Each step down drops from the end of that list. [mustFit] names the text
 * that must show in full for a layout to count as fitting; anything else
 * (the budget's name) may be shortened with an ellipsis by design.
 */
internal enum class WidgetLayout(
    @LayoutRes val res: Int,
    val forFigures: Boolean,
    val minWidthDp: Float,
    val mustFit: IntArray,
    /** outside: P1 — offered only when the app wrote Record again for today. */
    val recordAgain: Boolean = false,
) {
    // ── outside: P1 ── Record again, one tap (IMPLEMENT.md §3.1). First, so
    // any widget with room for it records on the home screen.

    /**
     * Today's Safe Spending with its status, left today beside +, the line,
     * and up to three Record again buttons (or the added row with Undo).
     * Names may be shortened; amounts and figures may not.
     */
    RECORD_AGAIN(
        R.layout.widget_record_again, true, 220f,
        intArrayOf(
            R.id.widget_amount, R.id.widget_status, R.id.widget_rest,
            R.id.widget_rest_label, R.id.widget_ra_amount_0,
            R.id.widget_ra_amount_1, R.id.widget_ra_amount_2,
        ),
        recordAgain = true,
    ),

    /**
     * Large text: left today first, Today's Safe Spending smaller under it,
     * one button (the top item) beside +. Also the fallback when the
     * three-button layout doesn't fit.
     */
    RECORD_AGAIN_LARGE(
        R.layout.widget_record_again_large, true, 150f,
        intArrayOf(R.id.widget_rest, R.id.widget_ra_amount_0),
        recordAgain = true,
    ),

    /**
     * The same, short (a 4×2 at 200 %): no Today's Safe Spending line under
     * the figure, and the button on one line, amount first, name cut at the
     * end. Left today's label must show in full here...
     */
    RECORD_AGAIN_LARGE_TIGHT(
        R.layout.widget_record_again_large, true, 150f,
        intArrayOf(R.id.widget_rest, R.id.widget_rest_label, R.id.widget_ra_amount_0),
        recordAgain = true,
    ),

    /** ...or it goes: the figure, the button and + only. */
    RECORD_AGAIN_LARGE_FIGURE(
        R.layout.widget_record_again_large, true, 150f,
        intArrayOf(R.id.widget_rest, R.id.widget_ra_amount_0),
        recordAgain = true,
    ),
    // ── end outside: P1 ──

    /**
     * Large: budget, amount, status, today's ring beside what was spent,
     * budget left and its track, Add expense. The ring's centre text sizes
     * itself to fit, so it isn't measured.
     */
    EXPANDED(
        R.layout.widget_expanded, true, 220f,
        intArrayOf(
            R.id.widget_label, R.id.widget_amount, R.id.widget_status,
            R.id.widget_spent_label, R.id.widget_spent,
            R.id.widget_budget_left, R.id.widget_add_label,
        ),
    ),

    /** Medium: amount, status and budget, today's track, spent and left today. */
    STANDARD(
        R.layout.widget_standard, true, 200f,
        intArrayOf(
            R.id.widget_label, R.id.widget_amount, R.id.widget_status,
            R.id.widget_spent_label, R.id.widget_spent,
            R.id.widget_rest_label, R.id.widget_rest,
        ),
    ),

    /** Narrow and tall: amount, status, today's ring with left today, Add. */
    COMPACT_TALL(
        R.layout.widget_compact_tall, true, 96f,
        intArrayOf(
            R.id.widget_label, R.id.widget_amount, R.id.widget_status,
            R.id.widget_add_label,
        ),
    ),

    /** Wide and short: amount and status, left today, Add. */
    ROW_WIDE(
        R.layout.widget_row, true, 280f,
        intArrayOf(
            R.id.widget_label, R.id.widget_amount, R.id.widget_status,
            R.id.widget_rest_label, R.id.widget_rest,
        ),
    ),
    ROW(
        R.layout.widget_row, true, 200f,
        intArrayOf(R.id.widget_label, R.id.widget_amount, R.id.widget_status),
    ),

    /** Small: amount, label and status. */
    COMPACT(
        R.layout.widget_compact, true, 96f,
        intArrayOf(R.id.widget_label, R.id.widget_amount, R.id.widget_status),
    ),

    /** Wide and very short: amount and label beside Add; status as a dot. */
    ROW_SLIM(
        R.layout.widget_row, true, 200f,
        intArrayOf(R.id.widget_label, R.id.widget_amount),
    ),

    /** Small and short: amount and label; status as a dot. */
    COMPACT_SLIM(
        R.layout.widget_compact, true, 96f,
        intArrayOf(R.id.widget_label, R.id.widget_amount),
    ),

    /** Label above an amount that fills what is left (never below its floor). */
    GLANCE_LABELLED(
        R.layout.widget_glance, true, 96f,
        intArrayOf(R.id.widget_label, R.id.widget_amount),
    ),

    /** The amount alone, filling the space (never below its floor). */
    GLANCE(R.layout.widget_glance, true, 48f, intArrayOf(R.id.widget_amount)),

    /** Last resort: the amount in whole units, sized to fit. */
    GLANCE_WHOLE(R.layout.widget_glance, true, 0f, intArrayOf()),

    MESSAGE_FULL(
        R.layout.widget_message, false, 160f,
        intArrayOf(R.id.widget_title, R.id.widget_body, R.id.widget_add_label),
    ),
    MESSAGE(R.layout.widget_message, false, 96f, intArrayOf(R.id.widget_title, R.id.widget_body)),
    MESSAGE_TITLE(R.layout.widget_message, false, 96f, intArrayOf(R.id.widget_title)),

    /** Last resort for messages: the title, sized to fit. */
    MESSAGE_GLANCE(R.layout.widget_message_glance, false, 0f, intArrayOf()),
    ;

    /** outside: P1 — one Record again button beside + (large text, or short). */
    val oneButton: Boolean
        get() = this == RECORD_AGAIN_LARGE || this == RECORD_AGAIN_LARGE_TIGHT ||
            this == RECORD_AGAIN_LARGE_FIGURE
}

/** A layout, filled in, and the smallest size (dp) that shows its content. */
internal data class SizedLayout(val layout: WidgetLayout, val size: SizeF, val views: RemoteViews)

/**
 * Builds the widget's [RemoteViews] for each [WidgetLayout] and measures how
 * much room each needs.
 *
 * Colours: Android 12+ gets the palette's light and dark colours and switches
 * with the system theme by itself. Older versions get the colours for the
 * theme in force when the widget is drawn; their progress bars keep the
 * neutral colours from resources (tinting them needs Android 12).
 */
internal class WidgetRenderer(
    private val context: Context,
    private val light: WidgetColors,
    private val dark: WidgetColors,
    private val openApp: PendingIntent,
    private val addExpense: PendingIntent,
    // outside: P1 — Record again, when the app offers it today.
    private val recordAgain: RecordAgainView? = null,
    private val actions: RecordAgainActions? = null,
) {
    private val current: WidgetColors =
        if ((context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES
        ) dark else light
    private val density = context.resources.displayMetrics.density

    /**
     * Every layout that can show [content] at this font and display size,
     * richest first, with the smallest size (dp) at which its must-fit text
     * shows in full.
     */
    fun sizedLayouts(content: WidgetContent): List<SizedLayout> =
        WidgetLayout.values()
            .filter { it.forFigures == (content is WidgetFigures) }
            .filter { offers(it) }
            .mapNotNull { layout ->
                val views = build(layout, content)
                requiredSize(layout, views)?.let { SizedLayout(layout, it, views) }
            }

    fun build(layout: WidgetLayout, content: WidgetContent): RemoteViews {
        val views = RemoteViews(context.packageName, layout.res)
        image(views, R.id.widget_surface) { it.surface }
        views.setOnClickPendingIntent(android.R.id.background, openApp)
        val ra = recordAgain
        when {
            layout.recordAgain && content is WidgetFigures && ra != null ->
                recordAgain(views, layout, content, ra)
            content is WidgetFigures -> figures(views, layout, content)
            content is WidgetMessage -> message(views, layout, content)
        }
        return views
    }

    // ── outside: P1 ── Record again ─────────────────────────────────────────

    /**
     * Whether [layout] is offered: the Record again layouts only when the app
     * offers it today, and the three-button one not when the app's text is
     * large (the one-button layout takes its place, IMPLEMENT.md §3.1).
     */
    private fun offers(layout: WidgetLayout): Boolean {
        if (!layout.recordAgain) return true
        val ra = recordAgain ?: return false
        if (actions == null) return false
        return !(layout == WidgetLayout.RECORD_AGAIN && ra.large)
    }

    private fun recordAgain(
        views: RemoteViews,
        layout: WidgetLayout,
        f: WidgetFigures,
        ra: RecordAgainView,
    ) {
        val actions = actions ?: return
        views.setContentDescription(android.R.id.background, f.summary)
        val figures = ra.figures
        val lineLight = ra.lineLight
        val lineDark = ra.lineDark
        fun overColor(c: WidgetColors) =
            (if (c === light) lineLight else lineDark)?.over ?: c.critical

        text(views, R.id.widget_label, f.label) { it.muted }
        // The hero's half-size symbol and minor units only where it is the
        // hero; in the large layout it is a small line under left today.
        val amount = if (layout == WidgetLayout.RECORD_AGAIN) f.safe.styled() else f.safe.text
        text(views, R.id.widget_amount, amount) { it.ink }

        // Status: the app's words, or "Over today’s amount" with its mark.
        val added = ra.row as? RecordAgainRow.Added
        if (layout.oneButton && added != null) {
            // The large layout has no row for the result: the status line
            // carries it, and Undo takes the button's place.
            views.setImageViewResource(R.id.widget_status_dot, R.drawable.ic_widget_tick_mark)
            image(views, R.id.widget_status_dot) { it.ink }
            text(views, R.id.widget_status, added.text) { it.ink }
        } else if (figures.over) {
            views.setImageViewResource(R.id.widget_status_dot, R.drawable.widget_status_over)
            image(views, R.id.widget_status_dot) { overColor(it) }
            text(views, R.id.widget_status, figures.title ?: f.statusLabel) { overColor(it) }
        } else {
            image(views, R.id.widget_status_dot) { it.tone(f.statusTone) }
            text(views, R.id.widget_status, f.statusLabel) { it.ink }
        }

        // Left today (or how far over), and the line.
        if (figures.over) {
            text(views, R.id.widget_rest, figures.figure) { overColor(it) }
            text(views, R.id.widget_rest_label, figures.words) { overColor(it) }
        } else {
            text(views, R.id.widget_rest, figures.figure) { it.ink }
            text(views, R.id.widget_rest_label, figures.words) { it.muted }
        }
        line(views, figures, lineLight, lineDark)
        addButton(views, short = false)

        // The row: buttons, nothing yet, the result with Undo, or the failure.
        text(views, R.id.widget_ra_title, ra.title) { it.muted }
        // Every view this row hides is shown again explicitly: the launcher
        // reapplies a new RemoteViews onto the views it already has when the
        // layout is the same, so a GONE from the last state would stick.
        val hidden = ra.namesHidden
        show(views, R.id.widget_ra_hidden_group, hidden != null)
        if (hidden != null) {
            text(views, R.id.widget_ra_hidden, hidden) { it.muted }
            image(views, R.id.widget_ra_lock) { it.muted }
        }
        val row = ra.row
        val slots = if (layout.oneButton) 1 else SLOTS.size
        val items = (row as? RecordAgainRow.Buttons)?.items.orEmpty().take(slots)
        for ((i, slot) in SLOTS.withIndex()) {
            val item = items.getOrNull(i)
            if (item == null) {
                views.setViewVisibility(slot.button, View.GONE)
            } else {
                recordButton(views, slot, item, actions)
            }
        }
        show(views, R.id.widget_ra_buttons, row is RecordAgainRow.Buttons)
        show(views, R.id.widget_ra_empty, row is RecordAgainRow.Empty)
        show(views, R.id.widget_ra_failed, row is RecordAgainRow.Failed)
        show(views, R.id.widget_ra_done, row is RecordAgainRow.Added)
        show(views, R.id.widget_undo, row is RecordAgainRow.Added)
        when (row) {
            is RecordAgainRow.Empty -> text(views, R.id.widget_ra_empty, row.text) { it.muted }
            is RecordAgainRow.Failed -> text(views, R.id.widget_ra_failed, row.text) { it.ink }
            is RecordAgainRow.Added -> {
                text(views, R.id.widget_done_text, row.text) { it.ink }
                image(views, R.id.widget_done_bg) { it.ink }
                image(views, R.id.widget_done_tick) { it.surface }
                val stays = row.stays
                show(views, R.id.widget_done_meta, stays != null)
                if (stays != null) {
                    text(views, R.id.widget_done_meta, stays) { it.muted }
                }
                views.setOnClickPendingIntent(R.id.widget_undo, actions.undo(row.expenseId))
                views.setContentDescription(R.id.widget_undo, row.undoSpoken)
                image(views, R.id.widget_undo_bg) { it.ink }
                text(views, R.id.widget_undo_label, row.undo) { it.ink }
            }
            is RecordAgainRow.Buttons -> Unit
        }
        // The large layout's head row only shows while there is something to
        // record (its buttons have no room for it otherwise).
        if (layout.oneButton) {
            views.setViewVisibility(R.id.widget_ra_head, View.GONE)
            shorten(views, layout, items.firstOrNull())
        }
    }

    /**
     * The one-button layouts share one layout file, so each sets every view
     * it drops both ways (the launcher reapplies onto the views it has).
     * Short: Today's Safe Spending's line goes and the button's name moves
     * onto the amount's line; shortest: left today's label goes too.
     */
    private fun shorten(views: RemoteViews, layout: WidgetLayout, item: RecordAgainItem?) {
        val short = layout != WidgetLayout.RECORD_AGAIN_LARGE
        show(views, R.id.widget_ra_secondary, !short)
        show(views, R.id.widget_rest_label, layout != WidgetLayout.RECORD_AGAIN_LARGE_FIGURE)
        show(views, R.id.widget_ra_name_0, !short)
        show(views, R.id.widget_ra_name_inline_0, short && item != null)
        if (item != null) text(views, R.id.widget_ra_name_inline_0, item.name) { it.muted }
    }

    private fun recordButton(
        views: RemoteViews,
        slot: RecordSlot,
        item: RecordAgainItem,
        actions: RecordAgainActions,
    ) {
        show(views, slot.button, true)
        views.setOnClickPendingIntent(slot.button, actions.record(item))
        views.setContentDescription(slot.button, item.spoken)
        image(views, slot.background) { it.divider }
        text(views, slot.amount, item.amount) { it.ink }
        text(views, slot.name, item.name) { it.muted }
        val glyph = CategoryGlyphs.bitmap(context, item.icon, item.glyph)
        show(views, slot.icon, glyph != null)
        if (glyph != null) {
            views.setImageViewBitmap(slot.icon, glyph)
            image(views, slot.icon) { it.ink }
        }
    }

    /**
     * Home's line: navy for what is spent, the brand colour for what is left,
     * a stop at today's amount, and the overrun past it in crimson.
     */
    private fun line(
        views: RemoteViews,
        figures: OutsideFigures,
        lineLight: LineColors?,
        lineDark: LineColors?,
    ) {
        val value = if (figures.over) 1f else figures.progress
        views.setProgressBar(
            R.id.widget_line_bar, PROGRESS_MAX, (value.coerceIn(0f, 1f) * PROGRESS_MAX).roundToInt(), false,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val spentDay = lineLight?.spent ?: light.ink
            val spentNight = lineDark?.spent ?: dark.ink
            val restDay = lineLight?.rest ?: light.accent
            val restNight = lineDark?.rest ?: dark.accent
            setDayNight(views, R.id.widget_line_bar, "setProgressTintList", spentDay, spentNight, list = true)
            setDayNight(views, R.id.widget_line_bar, "setProgressBackgroundTintList", restDay, restNight, list = true)
        }
        image(views, R.id.widget_line_stop) { it.ink }
        show(views, R.id.widget_line_over, figures.over)
        if (figures.over) {
            image(views, R.id.widget_line_over) { c ->
                (if (c === light) lineLight else lineDark)?.over ?: c.critical
            }
        }
    }

    private fun show(views: RemoteViews, id: Int, visible: Boolean) {
        views.setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)
    }

    // ── end outside: P1 ─────────────────────────────────────────────────────

    private fun figures(views: RemoteViews, layout: WidgetLayout, f: WidgetFigures) {
        views.setContentDescription(android.R.id.background, f.summary)
        // The full label where it has a line to itself; "Safe today" where it
        // shares the space with the amount or the Add button.
        val roomy = layout == WidgetLayout.EXPANDED || layout == WidgetLayout.STANDARD
        text(views, R.id.widget_label, if (roomy) f.label else f.shortLabel) { it.muted }
        text(views, R.id.widget_amount, f.safe.styled()) { it.ink }
        image(views, R.id.widget_status_dot) { it.tone(f.statusTone) }
        text(views, R.id.widget_status, f.statusLabel) { it.ink }
        if (layout == WidgetLayout.COMPACT_SLIM || layout == WidgetLayout.ROW_SLIM) {
            views.setViewVisibility(R.id.widget_status, View.GONE)
        }
        if (layout == WidgetLayout.GLANCE || layout == WidgetLayout.GLANCE_WHOLE) {
            views.setViewVisibility(R.id.widget_label_row, View.GONE)
        }
        if (layout == WidgetLayout.GLANCE_WHOLE) {
            text(views, R.id.widget_amount, f.safe.styled(fraction = false)) { it.ink }
        }

        if (layout == WidgetLayout.EXPANDED) {
            text(views, R.id.widget_budget, f.budgetName) { it.ink }
        } else {
            text(views, R.id.widget_budget, "· ${f.budgetName}") { it.muted }
        }
        text(views, R.id.widget_days_left, f.daysLeft) { it.muted }

        progress(views, R.id.widget_today_progress, f.todayProgress) { it.tone(f.statusTone) }
        text(views, R.id.widget_spent_label, f.spentLabel) { it.muted }
        text(views, R.id.widget_spent, f.spent) { it.ink }
        text(views, R.id.widget_rest_label, f.restLabel) { it.muted }
        text(views, R.id.widget_rest, f.rest) { it.ink }
        if (layout == WidgetLayout.ROW || layout == WidgetLayout.ROW_SLIM) {
            views.setViewVisibility(R.id.widget_metrics, View.GONE)
        }

        image(views, R.id.widget_divider) { it.divider }
        text(views, R.id.widget_budget_left, f.budgetLeft) { it.ink }
        progress(views, R.id.widget_budget_progress, f.budgetProgress) { it.tone(f.budgetTone) }

        addButton(views, short = layout == WidgetLayout.COMPACT_TALL)
    }

    private fun message(views: RemoteViews, layout: WidgetLayout, m: WidgetMessage) {
        views.setContentDescription(
            android.R.id.background,
            if (m.body.isEmpty()) m.title else "${m.title}. ${m.body}",
        )
        text(views, R.id.widget_title, if (layout == WidgetLayout.MESSAGE_GLANCE) m.short else m.title) { it.ink }
        text(views, R.id.widget_body, m.body) { it.muted }
        if (layout == WidgetLayout.MESSAGE_TITLE || m.body.isEmpty()) {
            views.setViewVisibility(R.id.widget_body, View.GONE)
        }
        if (layout != WidgetLayout.MESSAGE_FULL) {
            views.setViewVisibility(R.id.widget_add, View.GONE)
        }
        val action = m.action
        if (action == null) {
            addButton(views, short = false)
        } else {
            actionButton(views, action)
        }
    }

    /** The message's own action ("Start December") in the button: it opens the app. */
    private fun actionButton(views: RemoteViews, label: String) {
        views.setOnClickPendingIntent(R.id.widget_add, openApp)
        views.setContentDescription(R.id.widget_add, label)
        image(views, R.id.widget_add_bg) { it.accent }
        views.setViewVisibility(R.id.widget_add_icon, View.GONE)
        text(views, R.id.widget_add_label, label) { it.onAccent }
    }

    private fun addButton(views: RemoteViews, short: Boolean) {
        views.setOnClickPendingIntent(R.id.widget_add, addExpense)
        image(views, R.id.widget_add_bg) { it.accent }
        image(views, R.id.widget_add_icon) { it.onAccent }
        val label = context.getString(
            if (short) R.string.widget_add_short else R.string.widget_add_expense,
        )
        text(views, R.id.widget_add_label, label) { it.onAccent }
    }

    // ── Colours ──────────────────────────────────────────────────────────────

    private inline fun text(
        views: RemoteViews,
        id: Int,
        value: CharSequence,
        color: (WidgetColors) -> Int,
    ) {
        views.setTextViewText(id, ltr(value))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            setDayNight(views, id, "setTextColor", color(light), color(dark))
        } else {
            views.setTextColor(id, color(current))
        }
    }

    private inline fun image(views: RemoteViews, id: Int, color: (WidgetColors) -> Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            setDayNight(views, id, "setColorFilter", color(light), color(dark))
        } else {
            views.setInt(id, "setColorFilter", color(current))
        }
    }

    private inline fun progress(
        views: RemoteViews,
        id: Int,
        value: Float,
        fill: (WidgetColors) -> Int,
    ) {
        views.setProgressBar(id, PROGRESS_MAX, (value.coerceIn(0f, 1f) * PROGRESS_MAX).roundToInt(), false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            setDayNight(views, id, "setProgressTintList", fill(light), fill(dark), list = true)
            setDayNight(views, id, "setProgressBackgroundTintList", light.track, dark.track, list = true)
        }
    }

    /**
     * [text] set left to right, like the app. A figure that starts with an
     * Arabic-script currency symbol (ر.ع.) would otherwise make a host that
     * guesses the direction from the first letter draw the line right to
     * left, with the symbol after the digits. The layouts also declare
     * `textDirection="ltr"`; this holds even where that is not applied.
     */
    private fun ltr(text: CharSequence): CharSequence =
        SpannableStringBuilder(LRM).append(text)

    @RequiresApi(Build.VERSION_CODES.S)
    private fun setDayNight(
        views: RemoteViews,
        id: Int,
        method: String,
        day: Int,
        night: Int,
        list: Boolean = false,
    ) {
        if (list) {
            views.setColorStateList(id, method, ColorStateList.valueOf(day), ColorStateList.valueOf(night))
        } else {
            views.setColorInt(id, method, day, night)
        }
    }

    // ── Measuring ────────────────────────────────────────────────────────────

    /**
     * The smallest size (dp) at which [layout] shows its must-fit text in
     * full, measured with the real layout at this font and display size, or
     * null when no reasonable width is enough (a very long amount at a very
     * large font size); then a smaller layout takes over.
     */
    private fun requiredSize(layout: WidgetLayout, views: RemoteViews): SizeF? {
        if (layout.mustFit.isEmpty()) return FALLBACK_SIZE
        val view = try {
            views.apply(context, FrameLayout(context))
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't measure ${layout.name}", e)
            return null
        }
        fixTextSizes(view)
        var widthDp = layout.minWidthDp
        repeat(MAX_ATTEMPTS) {
            view.measure(
                View.MeasureSpec.makeMeasureSpec((widthDp * density).roundToInt(), View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
            )
            val shortBy = layout.mustFit.maxOf { id -> shortfallPx(view.findViewById(id), view) }
            if (shortBy <= 0f) {
                return SizeF(widthDp, ceil(view.measuredHeight / density) + HEIGHT_SLACK_DP)
            }
            widthDp += max(WIDTH_STEP_DP, ceil(shortBy / density))
            if (widthDp > MAX_WIDTH_DP) return null
        }
        return null
    }

    /**
     * The smallest layouts auto-size their amount to fill the space; it is
     * measured at its floor size (its declared size), so auto-sizing must
     * not shrink it while it is being measured.
     */
    private fun fixTextSizes(view: View) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (view is TextView) view.setAutoSizeTextTypeWithDefaults(TextView.AUTO_SIZE_TEXT_TYPE_NONE)
        if (view is ViewGroup) for (i in 0 until view.childCount) fixTextSizes(view.getChildAt(i))
    }

    /**
     * How much wider (px) [text] needs to be to show without an ellipsis: 0
     * when it fits or is hidden. One-line text reports its exact shortfall;
     * wrapping text reports a token amount, so the width grows by a step.
     */
    private fun shortfallPx(text: TextView?, root: View): Float {
        if (text == null || !isShownIn(text, root)) return 0f
        val layout = text.layout ?: return 0f
        val ellipsized = (0 until layout.lineCount).any { layout.getEllipsisCount(it) > 0 }
        if (!ellipsized) return 0f
        if (text.maxLines != 1) return 1f
        val needed = Layout.getDesiredWidth(text.text, text.paint)
        return max(1f, needed - layout.width + 1f)
    }

    private fun isShownIn(view: View, root: View): Boolean {
        var v: View? = view
        while (v != null) {
            if (v.visibility != View.VISIBLE) return false
            if (v === root) return true
            v = v.parent as? ViewGroup
        }
        return true
    }

    companion object {
        private const val TAG = "MonivoWidget"
        private const val LRM = "\u200E"
        private const val PROGRESS_MAX = 1000
        private const val MAX_ATTEMPTS = 16
        private const val WIDTH_STEP_DP = 8f
        private const val MAX_WIDTH_DP = 720f

        /** Room for rounding between this process and the launcher's. */
        private const val HEIGHT_SLACK_DP = 2f

        /**
         * The last-resort layouts claim the smallest size, so they are used
         * only when nothing else fits.
         */
        private val FALLBACK_SIZE = SizeF(1f, 1f)

        /**
         * The layout for a widget of [size] (dp): the richest of [layouts]
         * that fits, else the smallest. "Fits" allows the same 1 dp of
         * rounding as Android's own choice (RemoteViews.fitsIn).
         */
        fun choose(layouts: List<SizedLayout>, size: SizeF): SizedLayout =
            layouts.firstOrNull { fits(it.size, size) }
                ?: layouts.minBy { it.size.width * it.size.height }

        fun fits(layout: SizeF, widget: SizeF): Boolean =
            ceil(widget.width) + 1 > layout.width && ceil(widget.height) + 1 > layout.height
    }
}

// ── outside: P1 ─────────────────────────────────────────────────────────────

/** Where a Record again tap and its Undo go (RecordAgainReceiver). */
internal interface RecordAgainActions {
    fun record(item: RecordAgainItem): PendingIntent
    fun undo(expenseId: String): PendingIntent
}

/** The views of one Record again button. */
internal data class RecordSlot(
    val button: Int,
    val background: Int,
    val icon: Int,
    val amount: Int,
    val name: Int,
)

/** The three buttons, in Record again's order. */
internal val SLOTS = listOf(
    RecordSlot(
        R.id.widget_ra_0, R.id.widget_ra_bg_0, R.id.widget_ra_icon_0,
        R.id.widget_ra_amount_0, R.id.widget_ra_name_0,
    ),
    RecordSlot(
        R.id.widget_ra_1, R.id.widget_ra_bg_1, R.id.widget_ra_icon_1,
        R.id.widget_ra_amount_1, R.id.widget_ra_name_1,
    ),
    RecordSlot(
        R.id.widget_ra_2, R.id.widget_ra_bg_2, R.id.widget_ra_icon_2,
        R.id.widget_ra_amount_2, R.id.widget_ra_name_2,
    ),
)

/**
 * The category icons, as the app draws them: the app's own drawn line set
 * ([CategoryGlyphPaths]), drawn white into small bitmaps and tinted like
 * the text. A key the set lacks falls back to its glyph from the app's
 * MaterialIcons font (shipped in its Flutter assets): a launcher can't load
 * an app's font, so the widget draws them itself. One bitmap per icon, so
 * every layout and size shares it in the update.
 */
internal object CategoryGlyphs {
    private const val TAG = "MonivoWidget"
    private const val FONT = "flutter_assets/fonts/MaterialIcons-Regular.otf"
    private const val SIZE_DP = 16f

    private val cache = HashMap<Int, Bitmap>()
    private val drawn = HashMap<String, Bitmap>()
    private var typeface: Typeface? = null
    private var failed = false

    /** [icon]'s drawn outline, else [glyph] from the icon font. */
    @Synchronized
    fun bitmap(context: Context, icon: String?, glyph: Int): Bitmap? {
        if (CategoryGlyphPainter.has(icon)) {
            drawn[icon!!]?.let { return it }
            val density = context.resources.displayMetrics.density
            val size = ceil(SIZE_DP * density).toInt().coerceAtLeast(1)
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            CategoryGlyphPainter.draw(Canvas(bitmap), icon, 0f, 0f, size.toFloat(), density, Color.WHITE)
            drawn[icon] = bitmap
            return bitmap
        }
        return bitmap(context, glyph)
    }

    @Synchronized
    fun bitmap(context: Context, glyph: Int): Bitmap? {
        if (glyph <= 0 || failed) return null
        cache[glyph]?.let { return it }
        val face = typeface ?: try {
            Typeface.createFromAsset(context.assets, FONT).also { typeface = it }
        } catch (e: Exception) {
            Log.w(TAG, "No icon font; buttons show no icon", e)
            failed = true
            return null
        }
        val size = ceil(SIZE_DP * context.resources.displayMetrics.density).toInt().coerceAtLeast(1)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.typeface = face
            color = Color.WHITE
            textSize = size.toFloat()
        }
        val text = String(Character.toChars(glyph))
        if (!paint.hasGlyph(text)) return null
        val bounds = Rect()
        paint.getTextBounds(text, 0, text.length, bounds)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        Canvas(bitmap).drawText(
            text,
            size / 2f - bounds.exactCenterX(),
            size / 2f - bounds.exactCenterY(),
            paint,
        )
        cache[glyph] = bitmap
        return bitmap
    }
}
// ── end outside: P1 ─────────────────────────────────────────────────────────
