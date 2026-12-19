package com.example.monivo

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.HapticFeedbackConstants
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodChannel

// IMPORTANT: Must extend FlutterFragmentActivity (not FlutterActivity) so the
// local_auth plugin can attach its BiometricPrompt fragment. The default
// FlutterActivity is a plain Activity and is NOT a FragmentActivity, which
// prevents the native biometric prompt from appearing on Android.
class MainActivity : FlutterFragmentActivity() {
	override fun onNewIntent(intent: Intent) {
		super.onNewIntent(intent)
		setIntent(intent)
	}

	// outside: P4 ── the app is in front, so rate limiting is reset: a
	// shortcuts menu held back in the background goes out now.
	override fun onResume() {
		super.onResume()
		ShortcutPublisher.flushPending(this)
	}
	// end outside: P4

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		// outside: P4 ── monivo/outside: the app icon's shortcuts.
		ShortcutPublisher.attach(this, flutterEngine.dartExecutor.binaryMessenger)
		// end outside: P4

		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"monivo/notifications",
		).setMethodCallHandler { call, result ->
			if (call.method == "clearScheduledNotificationsStore") {
				getSharedPreferences("scheduled_notifications", MODE_PRIVATE)
					.edit()
					.clear()
					.apply()
				result.success(null)
			} else {
				result.notImplemented()
			}
		}

		// App lock on: keep the app's figures out of the recent-apps screen.
		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"monivo/privacy",
		).setMethodCallHandler { call, result ->
			if (call.method == "setRecentsProtected") {
				setRecentsProtected(call.argument<Boolean>("protect") ?: false)
				result.success(null)
			} else {
				result.notImplemented()
			}
		}

		// The phone's own settings pages a notice points to
		// (lib/core/platform/phone_settings.dart): Monivo's notification
		// settings, and the screen-lock settings App lock needs.
		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"monivo/phone_settings",
		).setMethodCallHandler { call, result ->
			val intent = when (call.method) {
				"notifications" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
					Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
						.putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
				} else {
					Intent(
						Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
						Uri.fromParts("package", packageName, null),
					)
				}
				"screenLock" -> Intent(Settings.ACTION_SECURITY_SETTINGS)
				else -> null
			}
			if (intent == null) {
				result.notImplemented()
			} else {
				try {
					startActivity(intent)
					result.success(true)
				} catch (e: Exception) {
					result.success(false)
				}
			}
		}

		// The app's haptics (lib/core/feedback/app_haptics.dart), played with
		// the system's own feedback constants so each one feels distinct.
		MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"monivo/haptics",
		).setMethodCallHandler { call, result ->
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

	// The newest constant the phone knows for each kind; older phones get the
	// closest older one. performHapticFeedback follows the phone's own
	// touch-feedback setting.
	private fun hapticConstant(kind: String?): Int {
		val sdk = Build.VERSION.SDK_INT
		val r = Build.VERSION_CODES.R
		val u = Build.VERSION_CODES.UPSIDE_DOWN_CAKE
		return when (kind) {
			"selection" -> if (sdk >= u) HapticFeedbackConstants.SEGMENT_TICK
				else HapticFeedbackConstants.CLOCK_TICK
			"tick" -> if (sdk >= u) HapticFeedbackConstants.SEGMENT_FREQUENT_TICK
				else HapticFeedbackConstants.TEXT_HANDLE_MOVE
			"key" -> HapticFeedbackConstants.KEYBOARD_TAP
			"edge" -> if (sdk >= u) HapticFeedbackConstants.SEGMENT_TICK
				else HapticFeedbackConstants.CLOCK_TICK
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

	// Android 13+ can drop just the recents thumbnail, so screenshots keep
	// working. Older versions only have FLAG_SECURE, which also blocks
	// screenshots and screen recording while the lock is on.
	private fun setRecentsProtected(protect: Boolean) {
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
			setRecentsScreenshotEnabled(!protect)
		} else if (protect) {
			window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
		} else {
			window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
		}
	}
}

