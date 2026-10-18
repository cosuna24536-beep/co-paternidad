package com.coparentingmx.app

import android.media.AudioAttributes
import android.media.SoundPool
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val splashAudioChannel = "coparentingmx/splash_audio"
    private var heartbeatPool: SoundPool? = null
    private var heartbeatSoundId = 0
    private var heartbeatLoaded = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setAudioAttributes(audioAttributes)
            .setMaxStreams(1)
            .build()
        heartbeatPool = pool
        pool.setOnLoadCompleteListener { _, sampleId, status ->
            if (sampleId == heartbeatSoundId && status == 0) {
                heartbeatLoaded = true
            }
        }

        try {
            assets.openFd("flutter_assets/assets/audio/heartbeat_soft.wav").use { audio ->
                heartbeatSoundId = pool.load(audio, 1)
            }
        } catch (error: Exception) {
            try {
                val tempFile = java.io.File(cacheDir, "heartbeat_soft.wav")
                if (!tempFile.exists() || tempFile.length() == 0L) {
                    assets.open("flutter_assets/assets/audio/heartbeat_soft.wav").use { input ->
                        tempFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    }
                }
                heartbeatSoundId = pool.load(tempFile.absolutePath, 1)
            } catch (fallbackError: Exception) {
                Log.w("CoParentingSplash", "Could not load splash heartbeat via fallback", fallbackError)
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, splashAudioChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playHeartbeat" -> {
                        if (heartbeatLoaded) {
                            heartbeatPool?.play(heartbeatSoundId, 0.34f, 0.34f, 1, 0, 1f)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        heartbeatPool?.release()
        heartbeatPool = null
        heartbeatLoaded = false
        super.onDestroy()
    }
}
