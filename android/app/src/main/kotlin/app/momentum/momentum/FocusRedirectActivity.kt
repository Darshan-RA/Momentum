package app.momentum.momentum

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.os.CountDownTimer
import android.view.Gravity
import android.view.MotionEvent
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

class FocusRedirectActivity : Activity() {
    private val limits by lazy { AppLimits(this) }
    private var countdown: CountDownTimer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        render()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        render()
    }

    private fun render() {
        countdown?.cancel()
        val app = intent.getStringExtra("blockedApp") ?: run { finish(); return }
        window.statusBarColor = Color.rgb(8, 10, 18)
        window.navigationBarColor = window.statusBarColor
        val padding = (24 * resources.displayMetrics.density).toInt()
        val screen = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(padding, padding, padding, padding)
        }
        val scroll = ScrollView(this).apply {
            isFillViewport = true
            setBackgroundColor(window.statusBarColor)
            addView(screen)
        }
        fun text(value: String, size: Float, color: Int, bold: Boolean = false) = TextView(this).apply {
            this.text = value
            textSize = size
            setTextColor(color)
            setPadding(0, padding / 3, 0, padding / 2)
            if (bold) setTypeface(typeface, Typeface.BOLD)
            screen.addView(this)
        }
        fun button(label: String, action: () -> Unit) = Button(this).apply {
            text = label
            isAllCaps = false
            setOnClickListener { action() }
            screen.addView(this)
        }
        val minutes = (limits.remainingSeconds() + 59) / 60
        text(limits.label(app), 15f, Color.rgb(175, 190, 213))
        text("Take a breath. Choose what matters next.", 30f, Color.WHITE, true)
        if (minutes > 0) {
            text(limits.studyTask()?.let { "$minutes min left · $it" } ?: "$minutes minutes left in your focus session.",
                16f, Color.rgb(199, 206, 221))
        }
        button(if (minutes > 0) "Return to focus" else "Open Momentum") { openMomentum("return") }
        if (minutes > 0) button("Take a 2-minute mindful pause") { openMomentum("pause") }
        val access = button("Hold 10 seconds for a brief override") {}
        var holding = false
        var ready = false
        fun begin() {
            if (holding || ready) return
            holding = true
            countdown = object : CountDownTimer(10_000, 1_000) {
                override fun onTick(millis: Long) {
                    access.text = "Keep holding · ${(millis + 999) / 1000}s"
                }

                override fun onFinish() {
                    holding = false
                    ready = true
                    access.text = "Allow this app for 2 minutes"
                    access.setOnTouchListener(null)
                    access.setOnClickListener {
                        val launch = packageManager.getLaunchIntentForPackage(app)
                        if (launch != null) {
                            limits.allowBriefly(app)
                            startActivity(launch)
                        }
                        finish()
                    }
                }
            }.start()
        }
        access.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> { begin(); true }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (holding) {
                        countdown?.cancel()
                        holding = false
                        access.text = "Hold 10 seconds for a brief override"
                    }
                    true
                }
                else -> true
            }
        }
        // Screen reader and keyboard activation also get the same wait period.
        access.setOnClickListener { begin() }
        scroll.setOnApplyWindowInsetsListener { view, insets ->
            @Suppress("DEPRECATION")
            view.setPadding(0, insets.systemWindowInsetTop, 0, insets.systemWindowInsetBottom)
            insets
        }
        setContentView(scroll)
    }

    private fun openMomentum(action: String) {
        startActivity(Intent(this, MainActivity::class.java)
            .putExtra("redirectAction", action)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }

    override fun onDestroy() {
        countdown?.cancel()
        super.onDestroy()
    }
}
