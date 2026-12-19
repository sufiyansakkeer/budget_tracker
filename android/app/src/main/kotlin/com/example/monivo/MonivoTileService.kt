package com.example.monivo

import android.app.PendingIntent
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * outside: P5 — Monivo's Quick Settings tile, "The figure, then Quick add"
 * (IMPLEMENT.md §3.5).
 *
 * The tile reads `₹568.18 left · Tap to add` and a tap opens Quick add in
 * Monivo's outside window over the app you were in. It is a normal tile,
 * not an ACTIVE_TILE: Android binds it each time the shade opens, so
 * [onStartListening] always draws the payload as it stands, after midnight
 * too.
 *
 * Every word comes from Dart (`monivo_outside.tile`, `OutsidePayload._tile`);
 * this class only chooses which set to draw:
 * - phone locked, "Add from the lock screen" on and App lock off:
 *   `lockedOpen` ("Add expense · Tap to add"); a tap opens Quick add over
 *   the lock screen in its locked view;
 * - phone locked otherwise: `locked` ("Add expense · Unlock to add"); a tap
 *   asks for the unlock first ([unlockAndRun]);
 * - the payload is from another day: `staleWords` ("Add expense · Tap to
 *   add"), never yesterday's figure;
 * - otherwise the figure ("₹568.18 left · Tap to add", over, no budget, not
 *   started, ended); a tap opens what `opens` says: Quick add, or Today.
 * With App lock on, the unlock is the only way in, then Monivo's own lock.
 * At large text (font scale 1.5 or more) the short words keep money whole.
 */
class MonivoTileService : TileService() {
	companion object {
		/** The opt-in, written by Settings (lib/features/outside/data/lock_screen_add.dart). */
		const val LOCK_SCREEN_ADD_KEY = "monivo_lock_screen_add"

		/** From this font scale Android cuts tile words: the short ones. */
		private const val LARGE_FONT = 1.5f

		private const val REQUEST_QUICK_ADD = 5301
		private const val REQUEST_LOCK_SCREEN = 5302
		private const val REQUEST_TODAY = 5303
	}

	override fun onTileAdded() {
		super.onTileAdded()
		draw()
	}

	override fun onStartListening() {
		super.onStartListening()
		draw()
	}

	override fun onClick() {
		super.onClick()
		val state = TileState.read(prefs())
		val opens = if (state?.opensQuickAdd == true) Opens.QUICK_ADD else Opens.TODAY
		when {
			// The opt-in, App lock off: Quick add over the lock screen.
			isLocked && opens == Opens.QUICK_ADD && state?.lockScreenAdd == true ->
				open(opens, lockScreen = true)
			// Never past a lock the person set: the unlock first.
			isLocked -> unlockAndRun { open(opens, lockScreen = false) }
			else -> open(opens, lockScreen = false)
		}
	}

	private fun draw() {
		val tile = qsTile ?: return
		val state = TileState.read(prefs())
		val words = state?.wordsFor(
			phoneLocked = isLocked,
			today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date()),
		)
		val large = resources.configuration.fontScale >= LARGE_FONT
		if (words == null) {
			// The app hasn't written the payload yet (never opened): the
			// manifest's label, and a tap opens Monivo.
			tile.label = applicationInfo.loadLabel(packageManager)
			if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) tile.subtitle = null
			tile.contentDescription = tile.label
		} else {
			val label = if (large) words.bigLabel else words.label
			val subtitle = if (large) words.bigSubtitle else words.subtitle
			if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
				tile.label = label
				tile.subtitle = subtitle
			} else {
				// Android 7–9 have no subtitle: the label alone.
				tile.label = label
			}
			tile.contentDescription = words.spoken
			if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
				tile.stateDescription = subtitle
			}
		}
		tile.state = Tile.STATE_ACTIVE
		tile.updateTile()
	}

	private enum class Opens { QUICK_ADD, TODAY }

	/** Collapses the shade and opens Quick add or Today. */
	private fun open(opens: Opens, lockScreen: Boolean) {
		val intent = when (opens) {
			Opens.QUICK_ADD -> OutsideActivity.intent(
				this,
				mode = OutsideActivity.MODE_QUICK_ADD,
				source = "tile",
				lockScreen = lockScreen,
			)
			Opens.TODAY -> Intent(Intent.ACTION_VIEW, Uri.parse("monivo:///app/home"))
				.setClass(this, MainActivity::class.java)
				.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
		}
		try {
			if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
				// The Intent overload throws from Android 14 on.
				val request = when {
					opens == Opens.TODAY -> REQUEST_TODAY
					lockScreen -> REQUEST_LOCK_SCREEN
					else -> REQUEST_QUICK_ADD
				}
				startActivityAndCollapse(
					PendingIntent.getActivity(
						this,
						request,
						intent,
						PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
					),
				)
			} else {
				@Suppress("DEPRECATION")
				startActivityAndCollapse(intent)
			}
		} catch (e: Exception) {
			android.util.Log.w("MonivoTile", "Couldn't open from the tile", e)
		}
	}

	private fun prefs(): SharedPreferences = HomeScreenWidgetProvider.prefs(this)
}

/** One set of words the tile draws, all Dart's. */
internal data class TileWords(
	val label: String,
	val subtitle: String?,
	val bigLabel: String,
	val bigSubtitle: String?,
	val spoken: String,
) {
	companion object {
		fun parse(json: JSONObject?): TileWords? {
			json ?: return null
			val label = json.optString("label").takeIf { it.isNotEmpty() } ?: return null
			val subtitle = json.optString("subtitle").takeIf { it.isNotEmpty() }
			return TileWords(
				label = label,
				subtitle = subtitle,
				bigLabel = json.optString("bigLabel").takeIf { it.isNotEmpty() } ?: label,
				bigSubtitle = json.optString("bigSubtitle").takeIf { it.isNotEmpty() } ?: subtitle,
				spoken = json.optString("spoken").takeIf { it.isNotEmpty() } ?: label,
			)
		}
	}
}

/** `monivo_outside.tile`, the opt-in and the App lock flag, read together. */
internal class TileState(
	private val asOf: String,
	private val figure: TileWords,
	private val locked: TileWords?,
	private val lockedOpen: TileWords?,
	private val stale: TileWords?,
	/** "quickAdd" while a budget runs today, else "today". */
	val opensQuickAdd: Boolean,
	/** "Add from the lock screen" is on and App lock is off. */
	val lockScreenAdd: Boolean,
) {
	/** The words for now; never the figure on a locked phone or another day. */
	fun wordsFor(phoneLocked: Boolean, today: String): TileWords = when {
		phoneLocked && lockScreenAdd -> lockedOpen ?: locked ?: figure
		phoneLocked -> locked ?: figure
		asOf != today -> stale ?: figure
		else -> figure
	}

	companion object {
		private const val VERSION = 1

		fun read(prefs: SharedPreferences): TileState? = try {
			val raw = prefs.all[OutsidePayload.KEY] as? String
			raw?.let { parse(it, optIn = prefs.getBoolean(MonivoTileService.LOCK_SCREEN_ADD_KEY, false)) }
		} catch (e: Exception) {
			null
		}

		fun parse(raw: String, optIn: Boolean): TileState? {
			// Tile words are drawn in the system font: the same currency-sign
			// swap the widget makes.
			val json = JSONObject(NewCurrencySigns.forSystemFonts(raw))
			if (json.optInt("v") != VERSION) return null
			val tile = json.optJSONObject("tile") ?: return null
			val figure = TileWords.parse(tile) ?: return null
			// Unreadable counts as on: show less.
			val appLock = json.optBoolean("locked", true)
			return TileState(
				asOf = json.optString("asOf"),
				figure = figure,
				locked = TileWords.parse(tile.optJSONObject("locked")),
				lockedOpen = TileWords.parse(tile.optJSONObject("lockedOpen")),
				stale = TileWords.parse(tile.optJSONObject("staleWords")),
				opensQuickAdd = tile.optString("opens") == "quickAdd",
				lockScreenAdd = optIn && !appLock,
			)
		}
	}
}
