package com.hazirol.mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationManagerCompat

/**
 * Displays scheduled Duo-İzi daily reminders, handles 1-hour snooze actions,
 * and re-arms schedules after device reboot or app update.
 */
class IziReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_DAILY_REMINDER -> {
                val cfg = IziReminderScheduler.readConfig(context)
                if (!cfg.enabled) return
                IziNotificationRenderer.show(
                    context = context,
                    notificationId = IziNotificationRenderer.DAILY_STUDY_ID,
                    channelId = IziNotificationRenderer.STUDY_CHANNEL_ID,
                    title = cfg.title,
                    body = cfg.body,
                    payload = "daily_study",
                    isReminder = true
                )
                IziReminderScheduler.rescheduleIfEnabled(context)
            }

            ACTION_SNOOZE_TRIGGER -> {
                val cfg = IziReminderScheduler.readConfig(context)
                IziNotificationRenderer.show(
                    context = context,
                    notificationId = IziNotificationRenderer.SNOOZE_STUDY_ID,
                    channelId = IziNotificationRenderer.STUDY_CHANNEL_ID,
                    title = cfg.title,
                    body = cfg.body,
                    payload = "daily_study_snooze",
                    isReminder = true
                )
            }

            ACTION_SNOOZE_REMINDER -> {
                val notificationId = intent.getIntExtra(
                    EXTRA_NOTIFICATION_ID,
                    IziNotificationRenderer.DAILY_STUDY_ID
                )
                NotificationManagerCompat.from(context).cancel(notificationId)
                IziReminderScheduler.scheduleSnooze(context)
            }

            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                IziReminderScheduler.rescheduleIfEnabled(context)
            }
        }
    }

    companion object {
        const val ACTION_DAILY_REMINDER = "com.hazirol.mobile.ACTION_DAILY_REMINDER"
        const val ACTION_SNOOZE_TRIGGER = "com.hazirol.mobile.ACTION_SNOOZE_TRIGGER"
        const val ACTION_SNOOZE_REMINDER = "com.hazirol.mobile.ACTION_SNOOZE_REMINDER"
        const val EXTRA_NOTIFICATION_ID = "notification_id"
    }
}
