package com.example.monivo

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityManager
import android.widget.FrameLayout
import android.widget.TextView
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/**
 * Monivo's outside window (IMPLEMENT.md §3.3): a see-through window over the
 * launcher or the app you were in. The shortcuts' result card, Quick add from
 * the tile and the widget's +, and the lock paths draw in it.
 *
 * - A [FlutterFragmentActivity], because local_auth's prompt needs a
 *   FragmentActivity (Monivo's lock shows first when App lock is on).
 * - Its own engine, kept in [FlutterEngineCache] under [ENGINE_ID] and
 *   started at `outsideMain` (lib/main.dart). The engine outlives the window,
 *   so the second and later opens are warm. It is never the app's engine:
 *   that one carries the whole app's Navigator.
 * - Saves go through `recordFromOutside` (handed to the app when it is
 *   alive), never straight from here.
 *
 * Start it with [intent]. The extras (all optional but [EXTRA_MODE]):
 * - [EXTRA_MODE]: [MODE_CARD] records [EXTRA_REQUEST] at once and shows the
 *   result card; [MODE_QUICK_ADD] opens Quick add.
 * - [EXTRA_REQUEST]: the purchase, as the `monivo://record?…` template the
 *   `monivo_outside` payload stores (no `key`, no `src`).
 * - [EXTRA_SOURCE]: `shortcut`, `pinned`, `tile`, `widget`, `notification`.
 * - [EXTRA_PLACEHOLDER]: words for the native card shown until Flutter's first
 *   frame on a cold start ("Adding Auto to office ₹120…"), from OutsideCopy:
 *   native code never builds sentences.
 * - [EXTRA_LOCK_SCREEN]: the tile's opt-in "Add from the lock screen".
 * The launcher's tapped rect arrives as `Intent.getSourceBounds()`.
 */
class OutsideActivity : FlutterFragmentActivity() {
	companion object {
		const val ENGINE_ID = "outside"
		const val CHANNEL = "monivo/outside_window"
		const val ENTRYPOINT = "outsideMain"

		const val EXTRA_MODE = "mode"
		const val EXTRA_REQUEST = "request"
		const val EXTRA_SOURCE = "src"
		const val EXTRA_PLACEHOLDER = "placeholder"
		const val EXTRA_LOCK_SCREEN = "lockScreen"

		const val MODE_CARD = "card"
		const val MODE_QUICK_ADD = "quickAdd"

		private const val STATE_KEY = "outside_key"

		/** The card's Undo time, before Android's "Time to take action". */
		private const val UNDO_MS = 4000

		/** Dart has asked for its first launch: later ones are pushed to it. */
		private var dartReady = false

		/** Each launch's number, so Dart never plays one twice. */
		private var launchSeq = 0L

		/** The intent that opens the window; for the shortcuts, tile and widget. */
		fun intent(
			context: Context,
			mode: String,
			request: String? = null,
			source: String? = null,
			placeholder: String? = null,
			lockScreen: Boolean = false,
		): Intent = Intent(context, OutsideActivity::class.java).apply {
			action = Intent.ACTION_VIEW
			putExtra(EXTRA_MODE, mode)
			request?.let { putExtra(EXTRA_REQUEST, it) }
			source?.let { putExtra(EXTRA_SOURCE, it) }
			placeholder?.let { putExtra(EXTRA_PLACEHOLDER, it) }
			putExtra(EXTRA_LOCK_SCREEN, lockScreen)
			addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
		}
	}

	/** Made once per tap (IMPLEMENT.md §2.2); kept across a recreation. */
	private var key: String = ""
	private var pending: Map<String, Any?>? = null
	private var channel: MethodChannel? = null
	private var haptics: MethodChannel? = null
	private var placeholder: View? = null

	override fun onCreate(savedInstanceState: Bundle?) {
		val cold = ensureEngine()
		key = savedInstanceState?.getString(STATE_KEY) ?: UUID.randomUUID().toString()
		pending = launchOf(intent)
		applyLockScreen(intent)
		super.onCreate(savedInstanceState)
		@Suppress("DEPRECATION")
		overridePendingTransition(0, 0)
		if (cold && intent.getStringExtra(EXTRA_MODE) == MODE_CARD) {
			showPlaceholder(intent.getStringExtra(EXTRA_PLACEHOLDER))
		}
		// outside: P4 ── a tap on a shortcut (not a recreation of the window).
		if (savedInstanceState == null) ShortcutPublisher.reportUsed(this, intent)
		// end outside: P4
	}

	override fun onNewIntent(intent: Intent) {
		super.onNewIntent(intent)
		setIntent(intent)
		key = UUID.randomUUID().toString()
		applyLockScreen(intent)
		pending = launchOf(intent)
		deliver()
		ShortcutPublisher.reportUsed(this, intent) // outside: P4
	}

	override fun onSaveInstanceState(outState: Bundle) {
		super.onSaveInstanceState(outState)
		outState.putString(STATE_KEY, key)
	}

	override fun getCachedEngineId(): String = ENGINE_ID

	override fun shouldDestroyEngineWithHost(): Boolean = false

	override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		val messenger = flutterEngine.dartExecutor.binaryMessenger
		// outside: P4 ── monivo/outside: the window's engine keeps the app
		// icon's shortcuts in step after a save it wrote alone.
		ShortcutPublisher.attach(this, messenger)
		// end outside: P4
		channel = MethodChannel(messenger, CHANNEL).also {
			it.setMethodCallHandler { call, result ->
				when (call.method) {
					// Dart is listening: the launch waiting for it, if any.
					"ready" -> {
						dartReady = true
						result.success(pending)
						pending = null
					}
					// Flutter has drawn the card: the native one goes.
					"shown" -> {
						hidePlaceholder()
						result.success(null)
					}
					"close" -> {
						result.success(null)
						close()
					}
					"openApp" -> {
						result.success(openApp(call.argument<String>("route")))
						close()
					}
					else -> result.notImplemented()
				}
			}
		}
		// AppHaptics plays through the same channel as in the app.
		haptics = MethodChannel(messenger, "monivo/haptics").also {
			it.setMethodCallHandler { call, result ->
				if (call.method == "play") {
					window.decorView.performHapticFeedback(
						hapticConstant(call.argument<String>("kind")),
					)
					result.success(null)
				} else {
					result.notImplemented()
				}
			}
		}
		deliver()
	}

	override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
		// The engine stays cached; this window's handlers go with it.
		channel?.setMethodCallHandler(null)
		haptics?.setMethodCallHandler(null)
		channel = null
		haptics = null
		super.cleanUpFlutterEngine(flutterEngine)
	}

	/** Starts the outside engine at `outsideMain` once per process. */
	private fun ensureEngine(): Boolean {
		val cache = FlutterEngineCache.getInstance()
		if (cache.contains(ENGINE_ID)) return false
		val engine = FlutterEngine(applicationContext)
		val bundle = FlutterInjector.instance().flutterLoader().findAppBundlePath()
		engine.dartExecutor.executeDartEntrypoint(
			DartExecutor.DartEntrypoint(bundle, ENTRYPOINT),
		)
		cache.put(ENGINE_ID, engine)
		dartReady = false
		return true
	}

	/** Hands the waiting launch to Dart once it listens. */
	private fun deliver() {
		val launch = pending ?: return
		val ch = channel ?: return
		if (!dartReady) return
		pending = null
		ch.invokeMethod("launch", launch)
	}

	private fun launchOf(intent: Intent): Map<String, Any?> {
		val bounds = intent.sourceBounds
		launchSeq += 1
		return mapOf(
			"id" to launchSeq,
			"mode" to (intent.getStringExtra(EXTRA_MODE) ?: MODE_QUICK_ADD),
			"request" to intent.getStringExtra(EXTRA_REQUEST),
			"key" to key,
			"src" to intent.getStringExtra(EXTRA_SOURCE),
			"lockScreen" to intent.getBooleanExtra(EXTRA_LOCK_SCREEN, false),
			"origin" to bounds?.let {
				mapOf(
					"left" to it.left,
					"top" to it.top,
					"right" to it.right,
					"bottom" to it.bottom,
				)
			},
			"undoMs" to undoMillis(),
		)
	}

	/** Android's "Time to take action" stretches the card's 4 s. */
	private fun undoMillis(): Int {
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return UNDO_MS
		val a11y = getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
			?: return UNDO_MS
		return a11y.getRecommendedTimeoutMillis(
			UNDO_MS,
			AccessibilityManager.FLAG_CONTENT_CONTROLS or AccessibilityManager.FLAG_CONTENT_TEXT,
		)
	}

	/** Only the tile's opt-in shows over the keyguard. */
	private fun applyLockScreen(intent: Intent) {
		val over = intent.getBooleanExtra(EXTRA_LOCK_SCREEN, false) &&
			(getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager)
				?.isKeyguardLocked == true
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
			setShowWhenLocked(over)
		} else {
			@Suppress("DEPRECATION")
			if (over) {
				window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
			} else {
				window.clearFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
			}
		}
	}

	private fun close() {
		finish()
		@Suppress("DEPRECATION")
		overridePendingTransition(0, 0)
	}

	/**
	 * Opens Monivo itself at [route] ("/app/home?quickAdd=1"): a deep link
	 * the app's router reads, through MainActivity's `monivo` filter.
	 */
	private fun openApp(route: String?): Boolean {
		val path = route?.takeIf { it.startsWith("/") } ?: "/app/home"
		return try {
			startActivity(
				Intent(Intent.ACTION_VIEW, Uri.parse("monivo://$path"))
					.setClass(this, MainActivity::class.java)
					.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
			)
			true
		} catch (e: Exception) {
			false
		}
	}

	/**
	 * A cold engine takes a moment: until Flutter's first frame the window
	 * shows a plain card with the words it was given (Doherty), where
	 * Flutter's card will be.
	 */
	private fun showPlaceholder(words: String?) {
		val dark = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
			Configuration.UI_MODE_NIGHT_YES
		val dp = { v: Float ->
			TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics)
		}
		val card = TextView(this).apply {
			text = words ?: ""
			setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
			setTextColor(if (dark) Color.parseColor("#F2F2F5") else Color.parseColor("#0E1530"))
			minHeight = dp(160f).toInt()
			val pad = dp(16f).toInt()
			setPadding(pad, pad, pad, pad)
			background = GradientDrawable().apply {
				cornerRadius = dp(20f)
				setColor(if (dark) Color.parseColor("#1C1D24") else Color.WHITE)
			}
			importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
		}
		val holder = FrameLayout(this).apply {
			setBackgroundColor(Color.argb((0.32f * 255).toInt(), 14, 21, 48))
			addView(
				card,
				FrameLayout.LayoutParams(
					FrameLayout.LayoutParams.MATCH_PARENT,
					FrameLayout.LayoutParams.WRAP_CONTENT,
					Gravity.TOP,
				).apply {
					val side = dp(16f).toInt()
					setMargins(side, (resources.displayMetrics.heightPixels * 0.25f).toInt(), side, 0)
				},
			)
		}
		addContentView(
			holder,
			FrameLayout.LayoutParams(
				FrameLayout.LayoutParams.MATCH_PARENT,
				FrameLayout.LayoutParams.MATCH_PARENT,
			),
		)
		placeholder = holder
	}

	private fun hidePlaceholder() {
		val view = placeholder ?: return
		placeholder = null
		view.animate().alpha(0f).setDuration(120).withEndAction {
			(view.parent as? FrameLayout)?.removeView(view)
		}.start()
	}

	// The same constants as MainActivity.hapticConstant, so a kind feels the
	// same in the window as in the app.
	private fun hapticConstant(kind: String?): Int {
		val sdk = Build.VERSION.SDK_INT
		val r = Build.VERSION_CODES.R
		val u = Build.VERSION_CODES.UPSIDE_DOWN_CAKE
		return when (kind) {
			"selection", "edge" -> if (sdk >= u) HapticFeedbackConstants.SEGMENT_TICK
				else HapticFeedbackConstants.CLOCK_TICK
			"tick" -> if (sdk >= u) HapticFeedbackConstants.SEGMENT_FREQUENT_TICK
				else HapticFeedbackConstants.TEXT_HANDLE_MOVE
			"key" -> HapticFeedbackConstants.KEYBOARD_TAP
			"toggleOn" -> if (sdk >= u) HapticFeedbackConstants.TOGGLE_ON
				else HapticFeedbackConstants.CLOCK_TICK
			"toggleOff" -> if (sdk >= u) HapticFeedbackConstants.TOGGLE_OFF
				else HapticFeedbackConstants.CLOCK_TICK
			"confirm" -> if (sdk >= r) HapticFeedbackConstants.CONFIRM
				else HapticFeedbackConstants.VIRTUAL_KEY
			"threshold" -> if (sdk >= u) HapticFeedbackConstants.GESTURE_THRESHOLD_ACTIVATE
				else HapticFeedbackConstants.CONTEXT_CLICK
			"reject" -> if (sdk >= r) HapticFeedbackConstants.REJECT
				else HapticFeedbackConstants.LONG_PRESS
			else -> HapticFeedbackConstants.CLOCK_TICK
		}
	}
}
