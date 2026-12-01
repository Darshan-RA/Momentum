package app.momentum.momentum

import android.accessibilityservice.AccessibilityService
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.telecom.TelecomManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.accessibilityservice.AccessibilityServiceInfo
import android.widget.Toast
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.Date
import java.util.Calendar

internal class AppLimits(private val context: Context) {
    private val settings = context.getSharedPreferences("momentum_app_limits", Context.MODE_PRIVATE)
    private val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)

    private fun eligibleApps(): Map<String, String> {
        val pm = context.packageManager
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val exempt = pm.queryIntentActivities(home, 0).map { it.activityInfo.packageName }.toMutableSet()
        exempt += setOf(context.packageName, "android", "com.android.systemui", "com.android.settings")
        context.getSystemService(TelecomManager::class.java)?.defaultDialerPackage?.let { exempt.add(it) }
        pm.resolveActivity(Intent(Settings.ACTION_SETTINGS), 0)?.activityInfo?.packageName?.let { exempt.add(it) }
        return pm.queryIntentActivities(launcher, 0)
            .filter { it.activityInfo.packageName !in exempt }
            .associate { it.activityInfo.packageName to it.activityInfo.applicationInfo.loadLabel(pm).toString() }
    }

    fun usageAllowed(): Boolean {
        val ops = context.getSystemService(AppOpsManager::class.java)
        val mode = if (Build.VERSION.SDK_INT >= 29) {
            ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun usedToday(): Map<String, Long> {
        if (!usageAllowed()) return emptyMap()
        val now = System.currentTimeMillis()
        val midnight = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val events = context.getSystemService(UsageStatsManager::class.java)
            .queryEvents(midnight - 86_400_000L, now) ?: return emptyMap()
        val times = mutableMapOf<String, Long>()
        val event = UsageEvents.Event()
        var foreground: String? = null
        var started = midnight
        fun finish(at: Long) {
            val app = foreground ?: return
            times[app] = (times[app] ?: 0L) + (at - maxOf(midnight, started)).coerceAtLeast(0L)
            foreground = null
        }
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    if (foreground != event.packageName) {
                        finish(event.timeStamp)
                        foreground = event.packageName
                        started = event.timeStamp
                    }
                }
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    if (foreground == event.packageName) finish(event.timeStamp)
                }
                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.DEVICE_SHUTDOWN -> finish(event.timeStamp)
            }
        }
        finish(now)
        return times
    }

    private fun daily(app: String) = settings.getInt("daily:$app", 0)
    private fun timed(app: String) = settings.getLong("until:$app", 0) > System.currentTimeMillis()

    private fun duringStudy(app: String) = settings.getBoolean("study:$app", false)

    fun setStudyWindow(seconds: Int, task: String?) {
        val end = if (seconds > 0) System.currentTimeMillis() + seconds * 1000L else 0L
        settings.edit().putLong("studyEnd", end).putString("studyTask", task).apply()
    }

    private fun dateKey(): String = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).format(Date())

    fun remainingSeconds(): Long =
        ((settings.getLong("studyEnd", 0L) - System.currentTimeMillis() + 999) / 1000).coerceAtLeast(0L)

    fun studyTask(): String? = settings.getString("studyTask", null)

    fun label(app: String): String = eligibleApps()[app] ?: "This app"

    fun recordRedirect() {
        val today = dateKey()
        val count = if (settings.getString("redirectDay", null) == today) settings.getInt("redirects", 0) else 0
        settings.edit().putString("redirectDay", today).putInt("redirects", count + 1).apply()
    }

    fun distractionStats(): Map<String, Any?> {
        val selected = eligibleApps().filterKeys { timed(it) || daily(it) > 0 || duringStudy(it) }
        val top = usedToday().filterKeys { it in selected }.maxByOrNull { it.value }?.key
        return mapOf("top" to selected[top], "blocks" to
            if (settings.getString("redirectDay", null) == dateKey()) settings.getInt("redirects", 0) else 0)
    }

    fun allowBriefly(app: String) {
        if (app in eligibleApps()) settings.edit().putLong("override:$app", System.currentTimeMillis() + 120_000).apply()
    }

    private fun studyActive() = settings.getLong("studyEnd", 0) > System.currentTimeMillis()

    fun hasRule(app: String) = timed(app) || daily(app) > 0 || (duringStudy(app) && studyActive())

    fun isBlocked(app: String): Boolean {
        if (!hasRule(app) || app !in eligibleApps() || settings.getLong("override:$app", 0L) > System.currentTimeMillis()) return false
        val cap = daily(app)
        return timed(app) || (duringStudy(app) && studyActive()) || (cap > 0 && (usedToday()[app] ?: 0) >= cap * 60_000L)
    }

    fun set(app: String, daily: Int, temporary: Int, duringStudy: Boolean) {
        require(app in eligibleApps())
        require(daily in setOf(0, 5, 10, 15, 20, 30, 45, 60, 90, 120))
        require(temporary in setOf(-1, 0, 5, 10, 15, 25, 50, 60))
        val editor = settings.edit().putInt("daily:$app", daily).putBoolean("study:$app", duringStudy)
        if (temporary == -1) editor.remove("until:$app")
        if (temporary > 0) editor.putLong("until:$app", System.currentTimeMillis() + temporary * 60_000L)
        editor.apply()
    }

    fun hasStudyShield(): Boolean =
        studyActive() && blockingEnabled() && eligibleApps().keys.any(::duringStudy)

    private fun blockingEnabled(): Boolean {
        val accessibility = context.getSystemService(AccessibilityManager::class.java)
        return accessibility.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any {
                val info = it.resolveInfo.serviceInfo
                info.packageName == context.packageName && info.name == AppLimitService::class.java.name
            }
    }

    fun describe(): Map<String, Any> {
        val usage = usageAllowed()
        val times = if (usage) usedToday() else emptyMap()
        val apps = eligibleApps().entries
            .sortedWith(compareByDescending<Map.Entry<String, String>> { times[it.key] ?: 0L }
                .thenBy { it.value.lowercase() })
            .map { (id, name) ->
                mapOf("package" to id, "label" to name, "daily" to daily(id),
                    "timed" to timed(id), "duringStudy" to duringStudy(id), "used" to ((times[id] ?: 0L) / 60_000L).toInt())
            }
        return mapOf("usage" to usage, "blocking" to blockingEnabled(), "apps" to apps)
    }
}

class AppLimitService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private val limits by lazy { AppLimits(this) }
    private var foreground: String? = null
    private val check = object : Runnable {
        override fun run() {
            val app = foreground ?: return
            val blocked = try {
                limits.isBlocked(app)
            } catch (_: SecurityException) {
                false
            }
            if (blocked) {
                foreground = null
                limits.recordRedirect()
                try {
                    startActivity(Intent(this@AppLimitService, FocusRedirectActivity::class.java)
                        .putExtra("blockedApp", app)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
                } catch (_: RuntimeException) {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                    Toast.makeText(this@AppLimitService, "Time to pause. Choose what’s next.", Toast.LENGTH_SHORT).show()
                }
                return
            }
            if (limits.hasRule(app)) handler.postDelayed(this, 4_000)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        foreground = event.packageName?.toString()
        handler.removeCallbacks(check)
        if (foreground?.let(limits::hasRule) == true) handler.post(check)
    }

    override fun onInterrupt() {
        foreground = null
        handler.removeCallbacks(check)
    }

    override fun onDestroy() {
        onInterrupt()
        super.onDestroy()
    }
}
