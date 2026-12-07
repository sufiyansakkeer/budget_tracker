package com.example.monivo

import android.content.Intent
import android.os.Build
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

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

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

