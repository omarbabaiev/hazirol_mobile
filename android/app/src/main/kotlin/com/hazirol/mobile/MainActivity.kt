package com.hazirol.mobile

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.animation.ValueAnimator
import android.graphics.Matrix
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.ViewGroup
import android.widget.ImageView
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private var notificationChannel: MethodChannel? = null
    private var pendingLaunchPayload: Map<String, String?>? = null
    private var launchView: ImageView? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null &&
            Settings.Global.getFloat(contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) > 0f
        ) {
            // Keep the same resting pose until the system window gives way to
            // Flutter. A launcher can obscure or skip a system icon animation.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                splashScreen.setOnExitAnimationListener { it.remove() }
            }
            launchView = ImageView(this).apply {
                setBackgroundColor(getColor(R.color.splash_background))
                setImageResource(R.drawable.izi_launch_face)
                scaleType = ImageView.ScaleType.CENTER
                isClickable = true
                importantForAccessibility = ImageView.IMPORTANT_FOR_ACCESSIBILITY_NO
                addContentView(this, ViewGroup.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT
                ))
            }
        }
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        val splash = launchView ?: return
        launchView = null
        val duration = resources.getInteger(R.integer.izi_launch_duration).toLong()
        val open = splash.drawable
        val wink = getDrawable(R.drawable.izi_launch_wink_face)
        val density = resources.displayMetrics.density
        val matrix = Matrix()
        splash.scaleType = ImageView.ScaleType.MATRIX
        ValueAnimator.ofFloat(0f, 1f).apply {
            this.duration = duration
            addUpdateListener { animator ->
                val t = animator.animatedFraction
                val lift = 4f * t * (1f - t)
                val frame = if (t in 0.30f..0.66f) wink else open
                if (splash.drawable !== frame) splash.setImageDrawable(frame)
                val x = open.intrinsicWidth / 2f
                val y = open.intrinsicHeight / 2f
                matrix.setRotate(-5f * lift, x, y)
                matrix.postTranslate(splash.width / 2f - x, splash.height / 2f - y - 12f * density * lift)
                splash.imageMatrix = matrix
            }
            start()
        }
        splash.animate().alpha(0f).setStartDelay(duration).setDuration(150)
            .withEndAction { (splash.parent as? ViewGroup)?.removeView(splash) }
    }

    private var cardShare: CardShare? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == CardShare.SAVE_REQUEST && cardShare != null) {
            cardShare?.finishSave(if (resultCode == RESULT_OK) data?.data else null)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        cardShare = CardShare(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.hazirol.mobile/widgets")
            .setMethodCallHandler { call, result ->
                val widgets = AppWidgetManager.getInstance(applicationContext)
                val small = ComponentName(applicationContext, StreakWidget::class.java)
                try {
                    when (call.method) {
                        "installed" -> result.success(
                            widgets.getAppWidgetIds(small).isNotEmpty() ||
                                widgets.getAppWidgetIds(ComponentName(applicationContext, GoalWidget::class.java)).isNotEmpty()
                        )
                        "showGuide" -> result.success(
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                widgets.isRequestPinAppWidgetSupported &&
                                widgets.requestPinAppWidget(small, null, null)
                        )
                        "refresh" -> {
                            StudyWidget.refresh(applicationContext, call.arguments as Map<*, *>)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: RuntimeException) {
                    result.error("widget", error.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "izi/app_icon")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "setIcon" -> IziLauncher.showActive(this, call.arguments as String)
                        "scheduleIcons" -> IziLauncher.schedule(this, call.arguments as Map<*, *>)
                        else -> return@setMethodCallHandler result.notImplemented()
                    }
                    result.success(null)
                } catch (error: RuntimeException) {
                    result.error("icon", error.message, null)
                }
            }
        captureLaunchExtras(intent)
        installSoundsChannel(flutterEngine)
        installNotificationsChannel(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val extracted = extractLaunchExtras(intent)
        if (extracted != null) {
            pendingLaunchPayload = extracted
            notificationChannel?.invokeMethod("onNotificationOpened", extracted)
        }
    }

    private fun installSoundsChannel(flutterEngine: FlutterEngine) {
        val audio = SoundPool.Builder().setMaxStreams(5).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        ).build()
        pool = audio
        val samples = mutableMapOf<String, Int>()
        val streams = mutableMapOf<Int, Int>()
        // A first play waits for SoundPool decoding before starting its animation.
        val pending = mutableMapOf<Int, MethodChannel.Result>()
        val pendingLoop = mutableSetOf<Int>()
        fun play(id: Int, loop: Int = 0) {
            streams.remove(id)?.let(audio::stop)
            streams[id] = audio.play(id, 1f, 1f, 1, loop, 1f)
        }
        audio.setOnLoadCompleteListener { _, id, status ->
            val shouldLoop = pendingLoop.remove(id)
            val request = pending.remove(id)
            if (status == 0) {
                if (shouldLoop) play(id, -1)
                else if (request != null) play(id, 0)
            }
            request?.success(null)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hazirol/sounds")
            .setMethodCallHandler { call, result ->
                val path = call.arguments as? String ?: ""
                when (call.method) {
                    "stopAll" -> {
                        pending.values.forEach { it.success(null) }
                        pending.clear()
                        pendingLoop.clear()
                        streams.values.forEach(audio::stop)
                        streams.clear()
                    }
                    "stop" -> samples[path]?.let {
                        pending.remove(it)?.success(null)
                        pendingLoop.remove(it)
                        streams.remove(it)?.let(audio::stop)
                    }
                    "preload" -> {
                        if (path.startsWith("assets/sounds/") && path !in samples) {
                            runCatching {
                                val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(path)
                                val sample = assets.openFd(key).use { audio.load(it, 1) }
                                samples[path] = sample
                            }
                        }
                    }
                    "play", "loop" -> {
                        val isLoop = call.method == "loop"
                        val id = samples[path]
                        if (id == null) {
                            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(path)
                            val sample = assets.openFd(key).use { audio.load(it, 1) }
                            samples[path] = sample
                            if (isLoop) pendingLoop.add(sample)
                            else if (sample != 0) {
                                pending[sample] = result
                                return@setMethodCallHandler
                            }
                        } else if (id !in pending && id !in pendingLoop) {
                            play(id, if (isLoop) -1 else 0)
                        } else if (isLoop) {
                            pending.remove(id)?.success(null)
                            pendingLoop.add(id)
                        }
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }

    private fun installNotificationsChannel(flutterEngine: FlutterEngine) {
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hazirol/notifications")
        notificationChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initChannels" -> {
                    IziNotificationRenderer.ensureChannels(applicationContext)
                    result.success(null)
                }

                "scheduleDailyReminder" -> {
                    val args = call.arguments as? Map<*, *>
                    val title = args?.get("title") as? String ?: "İzi ilə məşq vaxtıdır"
                    val body = args?.get("body") as? String
                        ?: "Bir az vaxtın var? Gəl, bir sualdan başlayaq."
                    val hour = (args?.get("hour") as? Number)?.toInt() ?: 20
                    val minute = (args?.get("minute") as? Number)?.toInt() ?: 0
                    val timezone = args?.get("timezone") as? String ?: "Asia/Baku"
                    IziReminderScheduler.scheduleDaily(
                        context = applicationContext,
                        title = title,
                        body = body,
                        hour = hour,
                        minute = minute,
                        timezone = timezone
                    )
                    result.success(null)
                }

                "cancelDailyReminder" -> {
                    IziReminderScheduler.cancelDaily(applicationContext)
                    result.success(null)
                }

                "showPushNotification" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = (args?.get("id") as? Number)?.toInt()
                        ?: (System.currentTimeMillis() and 0x7FFFFFFF).toInt()
                    val title = args?.get("title") as? String ?: "HazırOl"
                    val body = args?.get("body") as? String ?: ""
                    val payload = args?.get("payload") as? String
                    val isReminder = args?.get("isReminder") as? Boolean ?: false
                    val useBigPictureFallback = args?.get("useBigPictureFallback") as? Boolean ?: false
                    val channelOverride = args?.get("channelId") as? String
                    val channelId = channelOverride?.takeIf { it.isNotBlank() } ?: if (isReminder) {
                        IziNotificationRenderer.STUDY_CHANNEL_ID
                    } else {
                        IziNotificationRenderer.PUSH_CHANNEL_ID
                    }
                    IziNotificationRenderer.show(
                        context = applicationContext,
                        notificationId = id,
                        channelId = channelId,
                        title = title,
                        body = body,
                        payload = payload,
                        isReminder = isReminder,
                        useBigPictureFallback = useBigPictureFallback,
                        subTextOverride = args?.get("subText") as? String,
                        ctaLabelOverride = args?.get("ctaLabel") as? String,
                        actionIdOverride = args?.get("actionId") as? String,
                        secondaryActionId = args?.get("secondaryActionId") as? String,
                        secondaryActionLabel = args?.get("secondaryActionLabel") as? String
                    )
                    result.success(null)
                }

                "consumeLaunchPayload" -> {
                    val consumed = pendingLaunchPayload
                    pendingLaunchPayload = null
                    result.success(consumed)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun captureLaunchExtras(intent: Intent?) {
        val extracted = extractLaunchExtras(intent)
        if (extracted != null) {
            pendingLaunchPayload = extracted
        }
    }

    private fun extractLaunchExtras(intent: Intent?): Map<String, String?>? {
        intent ?: return null
        val payload = intent.getStringExtra(IziNotificationRenderer.EXTRA_PAYLOAD)
        val action = intent.getStringExtra(IziNotificationRenderer.EXTRA_ACTION)
        if (payload == null && action == null) return null
        return mapOf("payload" to payload, "action" to action)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        notificationChannel?.setMethodCallHandler(null)
        notificationChannel = null
        pool?.release()
        pool = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
