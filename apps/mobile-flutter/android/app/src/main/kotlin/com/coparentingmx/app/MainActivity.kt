package com.coparentingmx.app

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import android.os.Bundle
import android.util.Log
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Se invoca después de super.onCreate para que FlutterFragmentActivity
        // (configureStatusBarForFullscreenFlutterExperience) no sobrescriba la
        // transparencia ni los flags de borde a borde con setSystemUiVisibility(0x500)
        // ni setStatusBarColor(0x40000000) en API < 35.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(
                Color.TRANSPARENT,
                Color.TRANSPARENT,
            ),
            navigationBarStyle = SystemBarStyle.auto(
                Color.TRANSPARENT,
                Color.TRANSPARENT,
            ),
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    private val splashAudioChannel = "coparentingmx/splash_audio"
    private val deepLinkChannel = "coparentingmx/deep_link"
    private var heartbeatPool: SoundPool? = null
    @Volatile private var heartbeatSoundId = 0
    @Volatile private var heartbeatLoaded = false
    private val ioExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Canal de enlaces profundos (Deep Links / Invitaciones directas)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deepLinkChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialUri" -> {
                        val uri = intent?.dataString
                        result.success(uri)
                    }
                    else -> result.notImplemented()
                }
            }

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

        // Carga en hilo secundario para garantizar 0 ms de bloqueo en el hilo UI principal (Anti-ANR)
        ioExecutor.execute {
            try {
                assets.openFd("flutter_assets/assets/audio/heartbeat_soft.wav").use { audio ->
                    heartbeatSoundId = pool.load(audio, 1)
                }
            } catch (error: Exception) {
                try {
                    val tempFile = File(cacheDir, "heartbeat_soft.wav")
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
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, splashAudioChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playHeartbeat" -> {
                        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                        val isNormalRinger = audioManager?.ringerMode == AudioManager.RINGER_MODE_NORMAL
                        if (heartbeatLoaded && isNormalRinger) {
                            heartbeatPool?.play(heartbeatSoundId, 0.34f, 0.34f, 1, 0, 1f)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Evita que Android trate los Deep Links / App Links como rutas internas del Router de Flutter en cold start,
    // garantizando que la app siempre inicie en SplashScreen y los links se procesen vía DeepLinkService
    override fun getInitialRoute(): String = "/"

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.dataString?.let { uri ->
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, deepLinkChannel).invokeMethod("onDeepLink", uri)
            }
        }
    }

    override fun onDestroy() {
        ioExecutor.shutdownNow()
        heartbeatPool?.release()
        heartbeatPool = null
        heartbeatLoaded = false
        super.onDestroy()
    }
}
