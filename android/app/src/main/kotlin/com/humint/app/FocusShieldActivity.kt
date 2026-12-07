package com.humint.app

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CountDownTimer
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import java.lang.ref.WeakReference

class FocusShieldActivity : Activity() {
    private var countDownTimer: CountDownTimer? = null
    private lateinit var timerText: TextView
    private lateinit var subtitleText: TextView
    private var backInvokedCallback: OnBackInvokedCallback? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val callback = OnBackInvokedCallback { navigateToHome() }
            backInvokedCallback = callback
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT,
                callback,
            )
        }
        renderUi(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        renderUi(intent)
    }

    override fun onResume() {
        super.onResume()
        isActive = true
        currentInstance = WeakReference(this)
        Log.i(
            TAG,
            "FocusShieldActivity resumed for pkg=$activeBlockedPackage; handing off from overlay",
        )
        FocusShieldOverlayManager.dismiss(applicationContext, abandonAudioFocus = false)
        if (!FocusAudioFocusManager.isHoldingFocus) {
            FocusAudioFocusManager.acquire(
                applicationContext,
                activeBlockedPackage ?: "focus_shield",
            )
        }
    }

    override fun onPause() {
        isActive = false
        super.onPause()
    }

    override fun onStop() {
        if (!FocusShieldOverlayManager.isShowing()) {
            FocusAudioFocusManager.abandon(applicationContext, "shield_activity_stopped")
        }
        super.onStop()
    }

    @Suppress("DEPRECATION")
    @Deprecated("Handled via OnBackInvokedCallback on API 33+")
    override fun onBackPressed() {
        navigateToHome()
    }

    override fun onDestroy() {
        isActive = false
        activeBlockedPackage = null
        if (currentInstance?.get() === this) {
            currentInstance = null
        }
        countDownTimer?.cancel()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backInvokedCallback?.let { onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it) }
            backInvokedCallback = null
        }
        if (!FocusShieldOverlayManager.isShowing()) {
            FocusAudioFocusManager.abandon(applicationContext, "shield_activity_destroyed")
        }
        super.onDestroy()
    }

    private fun openHumintApp() {
        val openHumint = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("humint://focus"),
            this,
            MainActivity::class.java,
        ).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        startActivity(openHumint)
        finish()
        FocusAudioFocusManager.abandon(applicationContext, "user_exit_shield_activity")
    }

    private fun navigateToHome() {
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(homeIntent)
        finish()
        FocusAudioFocusManager.abandon(applicationContext, "user_exit_shield_activity")
    }

    private fun renderUi(currentIntent: Intent?) {
        val blockedPkg = currentIntent?.getStringExtra(EXTRA_BLOCKED_PACKAGE) ?: ""
        activeBlockedPackage = FocusPackageMatcher.normalize(blockedPkg).ifEmpty { null }
        val appName = if (blockedPkg.isNotEmpty()) {
            FocusConfigStore.getAppLabel(this, blockedPkg)
        } else {
            "Aplikasi ini"
        }
        val sessionLabel = FocusConfigStore.getSessionLabel(this)
        val endEpochMs = FocusConfigStore.getSessionEndEpochMs(this)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0A0D11"))
            setPadding(64, 96, 64, 96)
        }

        val badge = TextView(this).apply {
            text = "MODE FOKUS AKTIF"
            textSize = 12f
            setTextColor(Color.parseColor("#FF6B35"))
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            letterSpacing = 0.14f
            gravity = Gravity.CENTER
        }

        val title = TextView(this).apply {
            text = "$appName sedang ditahan"
            textSize = 24f
            setTextColor(Color.parseColor("#F3F5F4"))
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 12)
        }

        subtitleText = TextView(this).apply {
            text = "Sesi \"$sessionLabel\" sedang berjalan. Kembali fokus ke tugasmu dulu ya!"
            textSize = 15f
            setTextColor(Color.parseColor("#9AA4AD"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 36)
        }

        timerText = TextView(this).apply {
            text = "--:--"
            textSize = 42f
            setTextColor(Color.parseColor("#F3F5F4"))
            typeface = Typeface.MONOSPACE
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 48)
        }

        val primaryBtn = Button(this).apply {
            text = "Kembali ke Humint"
            textSize = 15f
            setTextColor(Color.WHITE)
            isAllCaps = false
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF6B35"))
                cornerRadius = 48f
            }
            setPadding(48, 28, 48, 28)
            setOnClickListener { openHumintApp() }
        }

        val secondaryBtn = Button(this).apply {
            text = "Ke Layar Utama"
            textSize = 14f
            setTextColor(Color.parseColor("#9AA4AD"))
            isAllCaps = false
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(48, 24, 48, 24)
            setOnClickListener { navigateToHome() }
        }

        root.addView(badge)
        root.addView(title)
        root.addView(subtitleText)
        root.addView(timerText)
        root.addView(primaryBtn)
        root.addView(secondaryBtn)
        setContentView(root)

        startCountdown(endEpochMs)
    }

    private fun startCountdown(endEpochMs: Long) {
        countDownTimer?.cancel()
        val remainingMs = (endEpochMs - System.currentTimeMillis()).coerceAtLeast(0L)
        if (remainingMs <= 0L) {
            timerText.text = "00:00"
            return
        }

        countDownTimer = object : CountDownTimer(remainingMs, 1000L) {
            override fun onTick(millisUntilFinished: Long) {
                val totalSeconds = millisUntilFinished / 1000L
                val hours = totalSeconds / 3600L
                val minutes = (totalSeconds % 3600L) / 60L
                val seconds = totalSeconds % 60L
                timerText.text = if (hours > 0) {
                    String.format("%02d:%02d:%02d", hours, minutes, seconds)
                } else {
                    String.format("%02d:%02d", minutes, seconds)
                }
            }

            override fun onFinish() {
                timerText.text = "00:00"
                finish()
            }
        }.start()
    }

    companion object {
        private const val TAG = "HumintFocus"
        const val EXTRA_BLOCKED_PACKAGE = "extra_blocked_package"

        @Volatile
        var isActive: Boolean = false
            private set

        @Volatile
        var activeBlockedPackage: String? = null
            private set

        private var currentInstance: WeakReference<FocusShieldActivity>? = null
        private val mainHandler = Handler(Looper.getMainLooper())

        fun isActiveFor(packageName: String): Boolean {
            val target = FocusPackageMatcher.normalize(packageName)
            return target.isNotEmpty() && isActive && activeBlockedPackage == target
        }

        fun finishIfActive() {
            val finishBlock = Runnable {
                currentInstance?.get()?.let { activity ->
                    if (!activity.isFinishing && !activity.isDestroyed) {
                        activity.finish()
                    }
                }
                isActive = false
                activeBlockedPackage = null
                currentInstance = null
            }
            if (Looper.myLooper() == Looper.getMainLooper()) {
                finishBlock.run()
            } else {
                mainHandler.post(finishBlock)
            }
        }
    }
}
