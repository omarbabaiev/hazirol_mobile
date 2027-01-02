package com.hazirol.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat

/**
 * Renders Android notifications using the Duo-İzi custom [RemoteViews] card
 * with an automatic [NotificationCompat.BigPictureStyle] fallback.
 */
object IziNotificationRenderer {
    private const val TAG = "IziNotifRenderer"

    const val PUSH_CHANNEL_ID = "hazirol_push_v2"
    const val PUSH_CHANNEL_NAME = "HazırOl bildirişləri"
    const val PUSH_CHANNEL_DESC = "HazırOl tədris və sınaq bildirişləri"

    const val STUDY_CHANNEL_ID = "daily_study_v2"
    const val STUDY_CHANNEL_NAME = "Gündəlik məşq"
    const val STUDY_CHANNEL_DESC = "İzi ilə gündəlik məşq xatırlatmaları"

    const val FRIEND_STREAKS_CHANNEL_ID = "friend_streaks_v1"
    const val SOCIAL_CHANNEL_ID = "social_v1"
    const val LEAGUES_CHANNEL_ID = "leagues_v1"
    const val EXAMS_STUDY_CHANNEL_ID = "exams_study_v1"
    const val REWARDS_ENERGY_CHANNEL_ID = "rewards_energy_v1"
    const val OFFERS_CHANNEL_ID = "offers_v1"
    const val SYSTEM_CHANNEL_ID = "system_v1"

    private const val LEGACY_PUSH_CHANNEL_ID = "hazirol_push"
    private const val LEGACY_STUDY_CHANNEL_ID = "daily_study"

    const val DAILY_STUDY_ID = 20001
    const val SNOOZE_STUDY_ID = 20002

    const val EXTRA_PAYLOAD = "hazirol_notif_payload"
    const val EXTRA_ACTION = "hazirol_notif_action"
    const val ACTION_START_PRACTICE = "start_practice"
    const val CTA_LABEL = "Məşqə başla"
    const val SNOOZE_LABEL = "Sonra"

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return

        // Remove legacy v1 channels so existing devices adopt the bespoke İzi sound.
        manager.deleteNotificationChannel(LEGACY_PUSH_CHANNEL_ID)
        manager.deleteNotificationChannel(LEGACY_STUDY_CHANNEL_ID)

        val soundUri = Uri.parse("android.resource://${context.packageName}/${R.raw.izi_notif}")
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val accent = ContextCompat.getColor(context, R.color.izi_notification_accent)

        val specs = listOf(
            Triple(PUSH_CHANNEL_ID, PUSH_CHANNEL_NAME, PUSH_CHANNEL_DESC),
            Triple(STUDY_CHANNEL_ID, STUDY_CHANNEL_NAME, STUDY_CHANNEL_DESC),
            Triple(FRIEND_STREAKS_CHANNEL_ID, "Dost seriyaları", "Ortaq seriya dəvətləri, xatırlatmalar və mərhələlər"),
            Triple(SOCIAL_CHANNEL_ID, "Sosial və lent", "Yeni izləyicilər, təbriklər və şərhlər"),
            Triple(LEAGUES_CHANNEL_ID, "Liqa və reytinq", "Həftəlik liqa dəyişiklikləri və nəticələr"),
            Triple(EXAMS_STUDY_CHANNEL_ID, "Sınaqlar və tədris", "Esse nəticəsi, zəif mövzular və imtahan sayımı"),
            Triple(REWARDS_ENERGY_CHANNEL_ID, "Enerji və mükafatlar", "Enerji doldu, sandıqlar və nailiyyətlər"),
            Triple(OFFERS_CHANNEL_ID, "Təkliflər və promo", "Endirimlər, promo kodlar və dəvət mükafatları"),
            Triple(SYSTEM_CHANNEL_ID, "Sistem və təhlükəsizlik", "Dəstək cavabları, ödəniş və hesab təhlükəsizliyi")
        )
        val channels = specs.map { (id, name, desc) ->
            NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH).apply {
                description = desc
                enableLights(true)
                lightColor = accent
                enableVibration(true)
                setSound(soundUri, audioAttributes)
                setShowBadge(true)
            }
        }
        channels.forEach(manager::createNotificationChannel)
    }

    fun show(
        context: Context,
        notificationId: Int,
        channelId: String,
        title: String,
        body: String,
        payload: String? = null,
        isReminder: Boolean = false,
        useBigPictureFallback: Boolean = false,
        subTextOverride: String? = null,
        ctaLabelOverride: String? = null,
        actionIdOverride: String? = null,
        secondaryActionId: String? = null,
        secondaryActionLabel: String? = null
    ) {
        ensureChannels(context)

        val accent = ContextCompat.getColor(context, R.color.izi_notification_accent)
        val avatarBitmap = BitmapFactory.decodeResource(context.resources, R.drawable.izi_notif_avatar)
        val soundUri = Uri.parse("android.resource://${context.packageName}/${R.raw.izi_notif}")
        val subText = subTextOverride?.takeIf { it.isNotBlank() }
            ?: if (isReminder) "İzi • Gündəlik məşq" else "İzi"
        val ctaLabel = ctaLabelOverride?.takeIf { it.isNotBlank() } ?: CTA_LABEL
        val primaryActionId = actionIdOverride?.takeIf { it.isNotBlank() } ?: ACTION_START_PRACTICE

        val launchIntent = buildLaunchIntent(context, payload, action = null)
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            launchIntent,
            immutablePendingFlags()
        )

        val practiceIntent = buildLaunchIntent(context, payload, action = primaryActionId)
        val practicePendingIntent = PendingIntent.getActivity(
            context,
            notificationId * 16 + 1,
            practiceIntent,
            immutablePendingFlags()
        )

        val category = when {
            isReminder -> NotificationCompat.CATEGORY_REMINDER
            channelId == OFFERS_CHANNEL_ID -> NotificationCompat.CATEGORY_PROMO
            channelId == SYSTEM_CHANNEL_ID -> NotificationCompat.CATEGORY_STATUS
            else -> NotificationCompat.CATEGORY_SOCIAL
        }

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.izi_notif_small)
            .setLargeIcon(avatarBitmap)
            .setColor(accent)
            .setContentTitle(title)
            .setContentText(body)
            .setSubText(subText)
            .setTicker("$title — $body")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(category)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setSound(soundUri)
            .setContentIntent(contentPendingIntent)
            .addAction(0, ctaLabel, practicePendingIntent)

        if (isReminder) {
            val snoozeIntent = Intent(context, IziReminderReceiver::class.java).apply {
                action = IziReminderReceiver.ACTION_SNOOZE_REMINDER
                putExtra(IziReminderReceiver.EXTRA_NOTIFICATION_ID, notificationId)
            }
            val snoozePendingIntent = PendingIntent.getBroadcast(
                context,
                notificationId * 16 + 2,
                snoozeIntent,
                immutablePendingFlags()
            )
            builder.addAction(0, SNOOZE_LABEL, snoozePendingIntent)
        } else if (!secondaryActionId.isNullOrBlank() && !secondaryActionLabel.isNullOrBlank()) {
            val secondaryIntent = buildLaunchIntent(context, payload, action = secondaryActionId)
            val secondaryPending = PendingIntent.getActivity(
                context,
                notificationId * 16 + 3,
                secondaryIntent,
                immutablePendingFlags()
            )
            builder.addAction(0, secondaryActionLabel, secondaryPending)
        }

        val styled = if (!useBigPictureFallback) {
            applyCustomRemoteViews(context, builder, title, body, subText, ctaLabel)
        } else {
            false
        }
        if (!styled) {
            applyBigPictureStyle(context, builder, title, body, isReminder)
        }

        val notification: Notification = builder.build()
        try {
            NotificationManagerCompat.from(context).notify(notificationId, notification)
        } catch (se: SecurityException) {
            Log.w(TAG, "Notification permission missing: ${se.message}")
        }
    }

    private fun applyCustomRemoteViews(
        context: Context,
        builder: NotificationCompat.Builder,
        title: String,
        body: String,
        badgeLabel: String,
        ctaLabel: String
    ): Boolean {
        return try {
            val collapsed = RemoteViews(context.packageName, R.layout.izi_notification_collapsed).apply {
                setTextViewText(R.id.izi_notif_title, title)
                setTextViewText(R.id.izi_notif_body, body)
                setImageViewResource(R.id.izi_notif_avatar, R.drawable.izi_notif_avatar)
            }
            val expanded = RemoteViews(context.packageName, R.layout.izi_notification_expanded).apply {
                setTextViewText(R.id.izi_notif_badge, badgeLabel)
                setTextViewText(R.id.izi_notif_title, title)
                setTextViewText(R.id.izi_notif_body, body)
                setTextViewText(R.id.izi_notif_cta, "$ctaLabel →")
                setImageViewResource(R.id.izi_notif_avatar, R.drawable.izi_notif_avatar)
            }
            builder
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setCustomContentView(collapsed)
                .setCustomBigContentView(expanded)
            true
        } catch (e: Exception) {
            Log.w(TAG, "RemoteViews fallback to BigPictureStyle: ${e.message}")
            false
        }
    }

    private fun applyBigPictureStyle(
        context: Context,
        builder: NotificationCompat.Builder,
        title: String,
        body: String,
        isReminder: Boolean
    ) {
        val banner = BitmapFactory.decodeResource(context.resources, R.drawable.izi_notif_banner)
        val style = NotificationCompat.BigPictureStyle()
            .bigPicture(banner)
            .bigLargeIcon(null as android.graphics.Bitmap?)
            .setBigContentTitle(title)
            .setSummaryText(if (body.isNotEmpty()) body else if (isReminder) "İzi səni gözləyir" else "")
        builder.setStyle(style)
    }

    private fun buildLaunchIntent(context: Context, payload: String?, action: String?): Intent {
        // A notification can outlive the launcher alias that was active when posted.
        val intent = Intent(context, MainActivity::class.java).setAction(Intent.ACTION_MAIN)
        intent.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        if (!payload.isNullOrEmpty()) {
            intent.putExtra(EXTRA_PAYLOAD, payload)
        }
        if (!action.isNullOrEmpty()) {
            intent.putExtra(EXTRA_ACTION, action)
        }
        return intent
    }

    private fun immutablePendingFlags(): Int {
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return flags
    }
}
