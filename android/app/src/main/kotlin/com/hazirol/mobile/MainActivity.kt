package com.hazirol.mobile

import io.flutter.embedding.android.FlutterActivity

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.FlutterInjector

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val audio = SoundPool.Builder().setMaxStreams(5).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        ).build()
        pool = audio
        val samples = mutableMapOf<String, Int>()
        val streams = mutableMapOf<Int, Int>()
        val pending = mutableSetOf<Int>()
        fun play(id: Int) {
            streams.remove(id)?.let(audio::stop)
            streams[id] = audio.play(id, 1f, 1f, 1, 0, 1f)
        }
        audio.setOnLoadCompleteListener { _, id, status ->
            if (pending.remove(id) && status == 0) play(id)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hazirol/sounds")
            .setMethodCallHandler { call, result ->
                val path = call.arguments as? String ?: ""
                when (call.method) {
                    "stopAll" -> {
                        pending.clear()
                        streams.values.forEach(audio::stop)
                        streams.clear()
                    }
                    "stop" -> samples[path]?.let {
                        pending.remove(it)
                        streams.remove(it)?.let(audio::stop)
                    }
                    "play" -> {
                        val id = samples[path]
                        if (id == null) {
                            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(path)
                            val sample = assets.openFd(key).use { audio.load(it, 1) }
                            samples[path] = sample
                            pending.add(sample)
                        } else if (id !in pending) play(id)
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        pool?.release()
        pool = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
