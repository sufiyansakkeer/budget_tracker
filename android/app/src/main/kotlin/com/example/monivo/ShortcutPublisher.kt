package com.example.monivo

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.util.Log
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.roundToInt

/**
 * Shortcuts A, "Your usuals, one tap" (IMPLEMENT.md §3.4): the app icon's
 * long-press menu holds Record again (up to three usuals, in
 * `RepeatPurchase.pick`'s order) and then New expense, never more than four.
 *
 * Dart decides everything and words every label (`shortcut_items.dart`);
 * this only places it with [ShortcutManagerCompat]:
 * - the menu: `setDynamicShortcuts`, only when what it shows changed, and
 *   never while rate limiting is on (the spec waits and the app's next
 *   resume publishes it, [flushPending]);
 * - pinned usuals (`getShortcuts(FLAG_MATCH_PINNED)`): kept in step with
 *   `updateShortcuts`; while App lock is on renamed "Locked", given the lock
 *   glyph and turned off with `disableShortcuts`; turned off as "Not in
 *   Monivo any more" when no purchase with that description is left.
 *
 * Every usual opens [OutsideActivity] (`mode=card`), which records it and
 * grows its card from the tapped row (`Intent.getSourceBounds()`); New
 * expense opens it in `mode=quickAdd`.
 *
 * Driven from `monivo/outside` ([attach]: `pinnedShortcuts`, `setShortcuts`)
 * in the app's engine and in the outside window's, and from the widget's
 * midnight alarm ([publishForToday]), which reads the `monivo_outside`
 * payload's `shortcuts` block (the same item shape).
 */
object ShortcutPublisher {
    const val CHANNEL = "monivo/outside"

    /** The shortcut a launch came from, for `reportShortcutUsed`. */
    const val EXTRA_SHORTCUT_ID = "shortcutId"

    const val USUAL_PREFIX = "usual:"
    const val NEW_EXPENSE_ID = "new"

    private const val TAG = "MonivoShortcuts"
    private const val PREFS = "monivo_shortcuts"
    private const val KEY_SIGNATURE = "signature"
    private const val KEY_PENDING = "pending"
    private const val FONT = "flutter_assets/fonts/MaterialIcons-Regular.otf"

    // The design's shortcut icons (screens/shortcuts.css .sc-si): the glyph
    // in ink on porcelain with a small tangerine +; New expense is the + on
    // tangerine.
    private const val GROUND = 0xFFF4F5F9.toInt()
    private const val INK = 0xFF0E1530.toInt()
    private const val TANGERINE = 0xFFF5501A.toInt()

    /**
     * Answers `monivo/outside` on [messenger]. Methods it doesn't know (the
     * iOS ones) answer "not implemented", which Dart reads as "nothing".
     */
    fun attach(context: Context, messenger: BinaryMessenger): MethodChannel {
        val app = context.applicationContext
        return MethodChannel(messenger, CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "pinnedShortcuts" -> result.success(pinnedIds(app))
                    "setShortcuts" -> {
                        val spec = (call.arguments as? Map<*, *>)?.let { JSONObject(it) }
                        result.success(spec != null && publish(app, spec))
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    /** Pinned usuals' ids; empty when the phone's user is still locked. */
    fun pinnedIds(context: Context): List<String> = try {
        ShortcutManagerCompat.getShortcuts(context, ShortcutManagerCompat.FLAG_MATCH_PINNED)
            .map { it.id }
            .filter { it.startsWith(USUAL_PREFIX) }
    } catch (e: Exception) {
        Log.w(TAG, "Couldn't read pinned shortcuts", e)
        emptyList()
    }

    /** Tells the launcher a shortcut was used ([EXTRA_SHORTCUT_ID]). */
    fun reportUsed(context: Context, intent: Intent?) {
        val id = intent?.getStringExtra(EXTRA_SHORTCUT_ID) ?: return
        try {
            ShortcutManagerCompat.reportShortcutUsed(context, id)
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't report shortcut $id", e)
        }
    }

    /**
     * Midnight: today's counts start again, so the menu shows the payload's
     * `tomorrow` list (written yesterday) before the app runs. A payload
     * already written today publishes its own list; an older one nothing.
     */
    fun publishForToday(context: Context) {
        try {
            val raw = HomeScreenWidgetProvider.prefs(context).all[OutsidePayload.KEY] as? String
                ?: return
            val json = JSONObject(NewCurrencySigns.forSystemFonts(raw))
            if (json.optInt("v") != 1) return
            val block = json.optJSONObject("shortcuts") ?: return
            val today = WidgetPayload.today()
            val yesterday = WidgetPayload.today(
                Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }.time,
            )
            val items = when (json.optString("asOf")) {
                today -> block.optJSONArray("items")
                yesterday -> block.optJSONArray("tomorrow")
                else -> return
            } ?: JSONArray()
            // Pinned usuals keep what the app last gave them: the card
            // records a shortcut for the day it is tapped.
            val spec = JSONObject(block.toString()).apply {
                remove("tomorrow")
                put("items", items)
                put("locked", json.optBoolean("locked", true))
            }
            publish(context.applicationContext, spec)
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't publish the shortcuts at midnight", e)
        }
    }

    /** The app is in front again: a spec held back by rate limiting goes out. */
    fun flushPending(context: Context) {
        val app = context.applicationContext
        val raw = prefs(app).getString(KEY_PENDING, null) ?: return
        try {
            publish(app, JSONObject(raw))
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't publish the held shortcuts", e)
            prefs(app).edit().remove(KEY_PENDING).apply()
        }
    }

    /**
     * Brings the menu and the pinned usuals in line with [spec]:
     * `{locked, items, pinned, gone, newExpense, lockedPin, lockedPinMessage,
     * pinnedGone, addGlyph, lockGlyph}`. Each item is `{id, rank, short,
     * long, glyph, uri, placeholder}`. True once it is all published (or
     * there was nothing new).
     */
    @Synchronized
    fun publish(context: Context, spec: JSONObject): Boolean = try {
        val pinned = ShortcutManagerCompat.getShortcuts(
            context,
            ShortcutManagerCompat.FLAG_MATCH_PINNED,
        ).filter { it.id.startsWith(USUAL_PREFIX) }
        val signature = spec.toString() + "|" + pinned.map { it.id }.sorted().joinToString(",")
        val store = prefs(context)
        val menuThere = ShortcutManagerCompat.getDynamicShortcuts(context).isNotEmpty()
        if (menuThere && store.getString(KEY_SIGNATURE, null) == signature) {
            true
        } else {
            val done = if (spec.optBoolean("locked", true)) {
                publishLocked(context, spec, pinned)
            } else {
                publishOpen(context, spec, pinned)
            }
            store.edit().apply {
                if (done) {
                    putString(KEY_SIGNATURE, signature)
                    remove(KEY_PENDING)
                } else {
                    // Rate limited: hold it for the app's next resume.
                    remove(KEY_SIGNATURE)
                    putString(KEY_PENDING, spec.toString())
                }
            }.apply()
            done
        }
    } catch (e: Exception) {
        // IllegalStateException while the phone's user is locked; a bad spec.
        Log.w(TAG, "Couldn't publish the shortcuts", e)
        false
    }

    /**
     * App lock on: New expense only (it opens Monivo's lock, then Quick add),
     * and every pinned usual renamed "Locked", given the lock glyph and
     * turned off with the lock's message.
     */
    private fun publishLocked(
        context: Context,
        spec: JSONObject,
        pinned: List<ShortcutInfoCompat>,
    ): Boolean {
        val menu = setMenu(context, listOf(newExpense(context, spec)))
        if (pinned.isEmpty()) return menu
        val ids = pinned.map { it.id }
        // Turned back on first: a pin turned off as "gone" still carries its
        // name, and the lock hides every name.
        val off = pinned.filter { !it.isEnabled }
        if (off.isNotEmpty()) ShortcutManagerCompat.enableShortcuts(context, off)
        val label = spec.optString("lockedPin", "Locked")
        val glyph = spec.optInt("lockGlyph")
        val updated = ShortcutManagerCompat.updateShortcuts(
            context,
            ids.map { id ->
                ShortcutInfoCompat.Builder(context, id)
                    .setShortLabel(label)
                    .setLongLabel(label)
                    .setIcon(icon(context, glyph, plus = false, onBrand = false))
                    .setIntent(quickAddIntent(context, id))
                    .build()
            },
        )
        ShortcutManagerCompat.disableShortcuts(
            context,
            ids,
            spec.optString("lockedPinMessage").ifEmpty { null },
        )
        return menu && updated
    }

    /**
     * App lock off: pins turned off by the lock come back on, the menu shows
     * the usuals then New expense, pinned usuals that left the menu take
     * their newest purchase, and pins with nothing left turn off.
     */
    private fun publishOpen(
        context: Context,
        spec: JSONObject,
        pinned: List<ShortcutInfoCompat>,
    ): Boolean {
        val gone = spec.optJSONArray("gone").strings().toSet()
        val items = spec.optJSONArray("items").objects()
        val pinnedUpdates = spec.optJSONArray("pinned").objects()
        val pinnedIds = pinned.map { it.id }.toSet()

        // Back on: pins this spec gives a purchase (turned off by the lock, or
        // gone and now bought again). Any other pin keeps its state.
        val given = (items + pinnedUpdates).map { it.optString("id") }.toSet()
        val revive = pinned.filter { !it.isEnabled && it.id in given && it.id !in gone }
        if (revive.isNotEmpty()) ShortcutManagerCompat.enableShortcuts(context, revive)

        val max = ShortcutManagerCompat.getMaxShortcutCountPerActivity(context).coerceAtLeast(1)
        val usuals = items.take((max - 1).coerceIn(0, 3)).map { usual(context, it) }
        // setDynamicShortcuts also updates pinned shortcuts with the same id.
        val menu = setMenu(context, usuals + newExpense(context, spec))

        val inMenu = usuals.map { it.id }.toSet()
        val outside = pinnedUpdates
            .filter { it.optString("id") in pinnedIds && it.optString("id") !in inMenu }
            .map { usual(context, it) }
        val updated = outside.isEmpty() || ShortcutManagerCompat.updateShortcuts(context, outside)

        val offNow = pinned.filter { it.id in gone && it.isEnabled }.map { it.id }
        if (offNow.isNotEmpty()) {
            ShortcutManagerCompat.disableShortcuts(
                context,
                offNow,
                spec.optString("pinnedGone").ifEmpty { null },
            )
        }
        return menu && updated
    }

    /** Publishes the menu unless rate limiting is on; false when held back. */
    private fun setMenu(context: Context, list: List<ShortcutInfoCompat>): Boolean {
        if (ShortcutManagerCompat.isRateLimitingActive(context)) return false
        return ShortcutManagerCompat.setDynamicShortcuts(context, list)
    }

    private fun usual(context: Context, item: JSONObject): ShortcutInfoCompat {
        val id = item.getString("id")
        val short = item.optString("short")
        return ShortcutInfoCompat.Builder(context, id)
            .setShortLabel(short)
            .setLongLabel(item.optString("long").ifEmpty { short })
            .setRank(item.optInt("rank"))
            .setIcon(icon(context, item.optInt("glyph"), plus = true, onBrand = false, key = item.optString("icon").ifEmpty { null }))
            .setIntent(
                OutsideActivity.intent(
                    context,
                    mode = OutsideActivity.MODE_CARD,
                    request = item.optString("uri").ifEmpty { null },
                    source = "shortcut",
                    placeholder = item.optString("placeholder").ifEmpty { null },
                ).putExtra(EXTRA_SHORTCUT_ID, id),
            )
            .build()
    }

    private fun newExpense(context: Context, spec: JSONObject): ShortcutInfoCompat {
        val label = spec.optString("newExpense", "New expense")
        return ShortcutInfoCompat.Builder(context, NEW_EXPENSE_ID)
            .setShortLabel(label)
            .setLongLabel(label)
            // Always last: after the usuals' ranks 0–2.
            .setRank(3)
            .setIcon(icon(context, spec.optInt("addGlyph"), plus = false, onBrand = true))
            .setIntent(quickAddIntent(context, NEW_EXPENSE_ID))
            .build()
    }

    private fun quickAddIntent(context: Context, id: String): Intent =
        OutsideActivity.intent(
            context,
            mode = OutsideActivity.MODE_QUICK_ADD,
            source = "shortcut",
        ).putExtra(EXTRA_SHORTCUT_ID, id)

    // ── Icons ───────────────────────────────────────────────────────────────

    private var typeface: Typeface? = null
    private var noFont = false

    /**
     * An adaptive icon (108 dp, the launcher masks it to its shape): the
     * category's glyph from the app's own MaterialIcons font, in ink on
     * porcelain, with a small tangerine + so even "Lunch ₹120" reads as an
     * action; [onBrand]: ink on tangerine (New expense).
     */
    private fun icon(
        context: Context,
        glyph: Int,
        plus: Boolean,
        onBrand: Boolean,
        key: String? = null,
    ): IconCompat {
        val density = context.resources.displayMetrics.density
        val size = (108 * density).roundToInt().coerceAtLeast(1)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(if (onBrand) TANGERINE else GROUND)
        val centre = size / 2f
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = INK }
        // A category's own drawn icon, 40 dp in the middle, as the app draws
        // it; else the glyph from the icon font.
        val glyphPx = 40 * density
        val drawnIcon = CategoryGlyphPainter.draw(
            canvas, key, centre - glyphPx / 2, centre - glyphPx / 2, glyphPx, density, INK,
        )
        val face = if (drawnIcon) null else font(context)
        val text = if (glyph > 0) String(Character.toChars(glyph)) else null
        if (face != null && text != null) {
            paint.typeface = face
            paint.textSize = 40 * density
            if (paint.hasGlyph(text)) {
                val bounds = Rect()
                paint.getTextBounds(text, 0, text.length, bounds)
                canvas.drawText(text, centre - bounds.exactCenterX(), centre - bounds.exactCenterY(), paint)
            }
        }
        if (plus) {
            // Inside the 72 dp safe zone, so no launcher's mask cuts it.
            val cx = centre + 17 * density
            val cy = centre + 17 * density
            val r = 10 * density
            paint.style = Paint.Style.FILL
            paint.color = GROUND
            canvas.drawCircle(cx, cy, r + 2 * density, paint)
            paint.color = TANGERINE
            canvas.drawCircle(cx, cy, r, paint)
            paint.color = Color.WHITE
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 2.6f * density
            paint.strokeCap = Paint.Cap.ROUND
            val arm = 5 * density
            canvas.drawLine(cx - arm, cy, cx + arm, cy, paint)
            canvas.drawLine(cx, cy - arm, cx, cy + arm, paint)
        }
        return IconCompat.createWithAdaptiveBitmap(bitmap)
    }

    @Synchronized
    private fun font(context: Context): Typeface? {
        if (noFont) return null
        return typeface ?: try {
            Typeface.createFromAsset(context.assets, FONT).also { typeface = it }
        } catch (e: Exception) {
            Log.w(TAG, "No icon font; shortcuts show no glyph", e)
            noFont = true
            null
        }
    }

    // ── Helpers ─────────────────────────────────────────────────────────────

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun JSONArray?.objects(): List<JSONObject> = buildList {
        val array = this@objects ?: return@buildList
        for (i in 0 until array.length()) array.optJSONObject(i)?.let(::add)
    }

    private fun JSONArray?.strings(): List<String> = buildList {
        val array = this@strings ?: return@buildList
        for (i in 0 until array.length()) array.optString(i).takeIf { it.isNotEmpty() }?.let(::add)
    }
}
