package com.hazirol.mobile

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.time.ZoneId
import java.time.ZonedDateTime

/**
 * Schedules and persists the daily Duo-İzi study reminder using [AlarmManager].
 */
object IziReminderScheduler {
    private const val PREFS_NAME = "izi_daily_reminder_prefs"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_TITLE = "title"
    private const val KEY_BODY = "body"
    private const val KEY_HOUR = "hour"
    private const val KEY_MINUTE = "minute"
    private const val KEY_TIMEZONE = "timezone"

    private const val DEFAULT_TITLE = "İzi ilə məşq vaxtıdır"
    private const val DEFAULT_BODY = "Bir az vaxtın var? Gəl, bir sualdan başlayaq."
    private const val DEFAULT_TIMEZONE = "Asia/Baku"

    data class Config(
        val enabled: Boolean,
        val title: String,
        val body: String,
        val hour: Int,
        val minute: Int,
        val timezone: String
    )

    fun scheduleDaily(
        context: Context,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        timezone: String
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_ENABLED, true)
            .putString(KEY_TITLE, title)
            .putString(KEY_BODY, body)
            .putInt(KEY_HOUR, hour)
            .putInt(KEY_MINUTE, minute)
            .putString(KEY_TIMEZONE, timezone)
            .apply()

        IziNotificationRenderer.ensureChannels(context)
        val triggerAtMillis = computeNextTriggerMillis(hour, minute, timezone)
        armAlarm(
            context = context,
            requestCode = IziNotificationRenderer.DAILY_STUDY_ID,
            action = IziReminderReceiver.ACTION_DAILY_REMINDER,
            triggerAtMillis = triggerAtMillis
        )
    }

    fun scheduleSnooze(context: Context, delayMillis: Long = 3_600_000L) {
        val triggerAtMillis = System.currentTimeMillis() + delayMillis
        armAlarm(
            context = context,
            requestCode = IziNotificationRenderer.SNOOZE_STUDY_ID,
            action = IziReminderReceiver.ACTION_SNOOZE_TRIGGER,
            triggerAtMillis = triggerAtMillis
        )
    }

    fun cancelDaily(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ENABLED, false)
            .apply()

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarmManager.cancel(buildPendingIntent(context, IziNotificationRenderer.DAILY_STUDY_ID, IziReminderReceiver.ACTION_DAILY_REMINDER))
        alarmManager.cancel(buildPendingIntent(context, IziNotificationRenderer.SNOOZE_STUDY_ID, IziReminderReceiver.ACTION_SNOOZE_TRIGGER))
    }

    fun rescheduleIfEnabled(context: Context) {
        val cfg = readConfig(context)
        if (!cfg.enabled) return
        val triggerAtMillis = computeNextTriggerMillis(cfg.hour, cfg.minute, cfg.timezone)
        armAlarm(
            context = context,
            requestCode = IziNotificationRenderer.DAILY_STUDY_ID,
            action = IziReminderReceiver.ACTION_DAILY_REMINDER,
            triggerAtMillis = triggerAtMillis
        )
    }

    fun readConfig(context: Context): Config {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return Config(
            enabled = prefs.getBoolean(KEY_ENABLED, false),
            title = prefs.getString(KEY_TITLE, DEFAULT_TITLE) ?: DEFAULT_TITLE,
            body = prefs.getString(KEY_BODY, DEFAULT_BODY) ?: DEFAULT_BODY,
            hour = prefs.getInt(KEY_HOUR, 20),
            minute = prefs.getInt(KEY_MINUTE, 0),
            timezone = prefs.getString(KEY_TIMEZONE, DEFAULT_TIMEZONE) ?: DEFAULT_TIMEZONE
        )
    }

    private fun computeNextTriggerMillis(hour: Int, minute: Int, timezone: String): Long {
        val zone = runCatching { ZoneId.of(timezone) }.getOrElse { ZoneId.of(DEFAULT_TIMEZONE) }
        val now = ZonedDateTime.now(zone)
        var target = now.withHour(hour).withMinute(minute).withSecond(0).withNano(0)
        if (!target.isAfter(now)) {
            target = target.plusDays(1)
        }
        return target.toInstant().toEpochMilli()
    }

    private fun armAlarm(
        context: Context,
        requestCode: Int,
        action: String,
        triggerAtMillis: Long
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pending = buildPendingIntent(context, requestCode, action)
        val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()
        if (canExact) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
        } else {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
        }
    }

    private fun buildPendingIntent(context: Context, requestCode: Int, action: String): PendingIntent {
        val intent = Intent(context, IziReminderReceiver::class.java).apply {
            this.action = action
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, flags)
    }
}
