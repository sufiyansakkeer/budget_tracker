package com.example.monivo

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Re-arms the today post's mornings and evenings (outside: P7) after a
 * reboot or an app update, which clear every alarm. The schedule itself is
 * stored (`monivo_today.schedule`), so nothing waits for the app to open.
 * `RECEIVE_BOOT_COMPLETED` is already in the manifest; BOOT_COMPLETED only
 * arrives once the person has unlocked the phone after the boot, and only
 * if Monivo was opened at least once.
 */
class MorningBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> {
                val app = context.applicationContext
                HomeScreenWidgetProvider.onWorker(this) { MorningScheduler.arm(app) }
            }
        }
    }
}
