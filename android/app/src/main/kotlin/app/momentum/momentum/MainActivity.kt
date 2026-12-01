package app.momentum.momentum

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sound: MediaPlayer? = null
    private var chime: MediaPlayer? = null
    private var volume = .4f
    private val audioHandler = Handler(Looper.getMainLooper())
    private var redirectAction: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        redirectAction = intent.getStringExtra("redirectAction")
    }
    private val limits by lazy { AppLimits(this) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "momentum/study")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "apps" -> {
                            Thread {
                                try {
                                    val data = limits.describe()
                                    runOnUiThread { result.success(data) }
                                } catch (error: Exception) {
                                    runOnUiThread { result.error("study", error.message, null) }
                                }
                            }.start()
                        }
                        "accessibility" -> {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(null)
                        }
                        "usage" -> {
                            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                            result.success(null)
                        }
                        "limit" -> {
                            limits.set(
                                requireNotNull(call.argument<String>("package")),
                                requireNotNull(call.argument<Int>("daily")),
                                requireNotNull(call.argument<Int>("temporary")),
                                call.argument<Boolean>("duringStudy") == true
                            )
                            result.success(null)
                        }
                        "studyWindow" -> {
                            limits.setStudyWindow(requireNotNull(call.argument<Int>("seconds")), call.argument<String>("task"))
                            result.success(limits.hasStudyShield())
                        }
                        "sound" -> {
                            call.argument<Double>("volume")?.let { volume = it.toFloat().coerceIn(0f, 1f) }
                            playSound(call.argument<String>("track"), call.argument<Boolean>("fade") == true)
                            result.success(null)
                        }
                        "notificationPermission" -> {
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 72)
                            }
                            result.success(null)
                        }
                        "scheduleNotification" -> {
                            FocusNotifications.schedule(this, requireNotNull(call.argument<Long>("at")))
                            result.success(null)
                        }
                        "cancelNotification" -> {
                            FocusNotifications.cancel(this)
                            result.success(null)
                        }
                        "limitStats" -> result.success(limits.distractionStats())
                        "redirectAction" -> {
                            val action = redirectAction ?: intent.getStringExtra("redirectAction")
                            redirectAction = null
                            intent.removeExtra("redirectAction")
                            result.success(action)
                        }
                        "volume" -> {
                            volume = requireNotNull(call.argument<Double>("value")).toFloat().coerceIn(0f, 1f)
                            sound?.setVolume(volume, volume)
                            result.success(null)
                        }
                        "pauseAudio" -> {
                            if (call.argument<Boolean>("pause") == true) sound?.pause() else sound?.start()
                            result.success(null)
                        }
                        "feedbackSound" -> {
                            chime?.release()
                            chime = MediaPlayer.create(this, R.raw.chime)?.apply {
                                setVolume(.28f, .28f)
                                setOnCompletionListener { player -> player.release(); if (chime === player) chime = null }
                                start()
                            }
                            result.success(null)
                        }
                        "share" -> {
                            val share = Intent(Intent.ACTION_SEND).setType("text/plain")
                                .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                            startActivity(Intent.createChooser(share, "Share focus snapshot"))
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("study", error.message, null)
                }
            }
    }

    private fun playSound(track: String?, fade: Boolean) {
        audioHandler.removeCallbacksAndMessages(null)
        if (track == null && fade && sound?.isPlaying == true) {
            val playing = sound ?: return
            val start = volume
            for (step in 1..8) {
                audioHandler.postDelayed({
                    if (sound === playing) {
                        val level = start * (8 - step) / 8
                        playing.setVolume(level, level)
                        if (step == 8) {
                            playing.release()
                            sound = null
                        }
                    }
                }, step * 60L)
            }
            return
        }
        sound?.release()
        sound = null
        val audio = when (track) {
            "Alpha-inspired" -> R.raw.alpha
            "Beta-inspired" -> R.raw.beta
            "Gamma-inspired" -> R.raw.gamma
            "Calm Focus" -> R.raw.calm
            "Deep Focus" -> R.raw.deep
            "Dopamine Reset" -> R.raw.reset
            "Exam Mode" -> R.raw.exam
            else -> return
        }
        sound = checkNotNull(MediaPlayer.create(this, audio)).apply {
            isLooping = true
            setVolume(volume, volume)
            start()
        }
    }

    override fun onDestroy() {
        audioHandler.removeCallbacksAndMessages(null)
        sound?.release()
        sound = null
        chime?.release()
        chime = null
        super.onDestroy()
    }
}
