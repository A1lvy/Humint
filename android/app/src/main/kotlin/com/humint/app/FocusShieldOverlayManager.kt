package com.humint.app

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.CountDownTimer
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Draws and manages a native WindowManager (`TYPE_APPLICATION_OVERLAY`) focus shield
 * over blocked apps so Android 14/15 Background Activity Launch (BAL) and HyperOS 2
 * background start restrictions cannot silently suppress distraction blocking.
 */
object FocusShieldOverlayManager {
    private const val TAG = "HumintFocus"

    private val mainHandler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var titleText: TextView? = null
    private var subtitleText: TextView? = null
    private var timerText: TextView? = null
    private var countDownTimer: CountDownTimer? = null
    private var dismissCallback: (() -> Unit)? = null

    @Volatile
    var showingForPackage: String? = null
        private set

    fun isShowing(): Boolean = overlayView != null && showingForPackage != null

    fun isShowingFor(packageName: String): Boolean {
        val target = FocusPackageMatcher.normalize(packageName)
        return target.isNotEmpty() && overlayView != null && showingForPackage == target
    }

    fun show(
        context: Context,
        blockedPackage: String,
        onDismissedByUser: (() -> Unit)? = null,
    ): Boolean {
        val appContext = context.applicationContext
        if (!FocusConfigStore.hasOverlayPermission(appContext)) {
            Log.w(TAG, "Cannot draw overlay for $blockedPackage: missing SYSTEM_ALERT_WINDOW")
            return false
        }

        if (Looper.myLooper() == Looper.getMainLooper()) {
            return showOnMainThread(appContext, blockedPackage, onDismissedByUser)
        }

        val succeeded = AtomicBoolean(false)
        val latch = CountDownLatch(1)
        mainHandler.post {
            try {
                succeeded.set(showOnMainThread(appContext, blockedPackage, onDismissedByUser))
            } finally {
                latch.countDown()
            }
        }
        return try {
            if (!latch.await(1500L, TimeUnit.MILLISECONDS)) {
                Log.w(TAG, "Timed out waiting for main thread overlay attach for $blockedPackage")
                false
            } else {
                succeeded.get()
            }
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            false
        }
    }

    fun dismiss(context: Context? = null, abandonAudioFocus: Boolean = true) {
        val appContext = context?.applicationContext
        if (Looper.myLooper() == Looper.getMainLooper()) {
            dismissOnMainThread(appContext, abandonAudioFocus = abandonAudioFocus)
        } else {
            mainHandler.post {
                dismissOnMainThread(appContext, abandonAudioFocus = abandonAudioFocus)
            }
        }
    }

    private fun showOnMainThread(
        appContext: Context,
        blockedPackage: String,
        onDismissedByUser: (() -> Unit)?,
    ): Boolean {
        val normalizedPkg = FocusPackageMatcher.normalize(blockedPackage)
        if (normalizedPkg.isEmpty()) return false

        val appName = FocusConfigStore.getAppLabel(appContext, blockedPackage)
            .ifBlank { "Aplikasi ini" }
        val sessionLabel = FocusConfigStore.getSessionLabel(appContext)
        val endEpochMs = FocusConfigStore.getSessionEndEpochMs(appContext)
        dismissCallback = onDismissedByUser

        val existingView = overlayView
        if (existingView != null && existingView.isAttachedToWindow) {
            showingForPackage = normalizedPkg
            titleText?.text = "$appName sedang ditahan"
            subtitleText?.text =
                "Sesi \"$sessionLabel\" sedang berjalan. Kembali fokus ke tugasmu dulu ya!"
            startCountdown(appContext, endEpochMs)
            Log.i(TAG, "Updated active overlay shield for $normalizedPkg ($appName)")
            return true
        }

        if (existingView != null) {
            dismissOnMainThread(appContext, abandonAudioFocus = false)
        }

        val wm = appContext.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            ?: return false
        windowManager = wm

        val root = object : FrameLayout(appContext) {
            override fun dispatchKeyEvent(event: KeyEvent): Boolean {
                if (event.keyCode == KeyEvent.KEYCODE_BACK && event.action == KeyEvent.ACTION_UP) {
                    navigateToHome(appContext)
                    return true
                }
                return super.dispatchKeyEvent(event)
            }
        }.apply {
            setBackgroundColor(Color.parseColor("#0A0D11"))
            isFocusable = true
            isFocusableInTouchMode = true
        }

        val content = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(64, 96, 64, 96)
        }

        val badge = TextView(appContext).apply {
            text = "MODE FOKUS AKTIF"
            textSize = 12f
            setTextColor(Color.parseColor("#FF6B35"))
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            letterSpacing = 0.14f
            gravity = Gravity.CENTER
        }

        val title = TextView(appContext).apply {
            text = "$appName sedang ditahan"
            textSize = 24f
            setTextColor(Color.parseColor("#F3F5F4"))
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 12)
        }.also { titleText = it }

        val subtitle = TextView(appContext).apply {
            text = "Sesi \"$sessionLabel\" sedang berjalan. Kembali fokus ke tugasmu dulu ya!"
            textSize = 15f
            setTextColor(Color.parseColor("#9AA4AD"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 36)
        }.also { subtitleText = it }

        val timer = TextView(appContext).apply {
            text = "--:--"
            textSize = 42f
            setTextColor(Color.parseColor("#F3F5F4"))
            typeface = Typeface.MONOSPACE
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 48)
        }.also { timerText = it }

        val primaryBtn = Button(appContext).apply {
            text = "Kembali ke Humint"
            textSize = 15f
            setTextColor(Color.WHITE)
            isAllCaps = false
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF6B35"))
                cornerRadius = 48f
            }
            setPadding(48, 28, 48, 28)
            setOnClickListener { openHumintApp(appContext) }
        }

        val secondaryBtn = Button(appContext).apply {
            text = "Ke Layar Utama"
            textSize = 14f
            setTextColor(Color.parseColor("#9AA4AD"))
            isAllCaps = false
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(48, 24, 48, 24)
            setOnClickListener { navigateToHome(appContext) }
        }

        content.addView(badge)
        content.addView(title)
        content.addView(subtitle)
        content.addView(timer)
        content.addView(primaryBtn)
        content.addView(secondaryBtn)

        root.addView(
            content,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
                Gravity.CENTER,
            ),
        )

        @Suppress("DEPRECATION")
        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            windowType,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }

        return try {
            wm.addView(root, params)
            overlayView = root
            showingForPackage = normalizedPkg
            root.requestFocus()
            startCountdown(appContext, endEpochMs)
            Log.i(TAG, "Overlay shield attached for $normalizedPkg ($appName)")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to attach overlay shield for $normalizedPkg: ${e.message}", e)
            countDownTimer?.cancel()
            countDownTimer = null
            overlayView = null
            titleText = null
            subtitleText = null
            timerText = null
            showingForPackage = null
            false
        }
    }

    private fun startCountdown(appContext: Context, endEpochMs: Long) {
        countDownTimer?.cancel()
        val remainingMs = (endEpochMs - System.currentTimeMillis()).coerceAtLeast(0L)
        if (remainingMs <= 0L) {
            timerText?.text = "00:00"
            return
        }

        countDownTimer = object : CountDownTimer(remainingMs, 1000L) {
            override fun onTick(millisUntilFinished: Long) {
                if (!FocusConfigStore.isSessionActive(appContext)) {
                    dismissOnMainThread(appContext, abandonAudioFocus = true)
                    return
                }
                val totalSeconds = millisUntilFinished / 1000L
                val hours = totalSeconds / 3600L
                val minutes = (totalSeconds % 3600L) / 60L
                val seconds = totalSeconds % 60L
                timerText?.text = if (hours > 0) {
                    String.format("%02d:%02d:%02d", hours, minutes, seconds)
                } else {
                    String.format("%02d:%02d", minutes, seconds)
                }
            }

            override fun onFinish() {
                timerText?.text = "00:00"
                dismissOnMainThread(appContext, abandonAudioFocus = true)
            }
        }.start()
    }

    private fun openHumintApp(appContext: Context) {
        val cb = dismissCallback
        try {
            val openHumint = Intent(
                Intent.ACTION_VIEW,
                Uri.parse("humint://focus"),
                appContext,
                MainActivity::class.java,
            ).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            appContext.startActivity(openHumint)
        } catch (e: Exception) {
            Log.w(TAG, "openHumintApp from overlay failed: ${e.message}")
        }
        dismissOnMainThread(appContext, abandonAudioFocus = false)
        cb?.invoke()
        FocusAudioFocusManager.abandonDelayed(appContext, 350L, "overlay_user_exit")
    }

    private fun navigateToHome(appContext: Context) {
        val cb = dismissCallback
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            appContext.startActivity(homeIntent)
        } catch (e: Exception) {
            Log.w(TAG, "navigateToHome from overlay failed: ${e.message}")
        }
        dismissOnMainThread(appContext, abandonAudioFocus = false)
        cb?.invoke()
        FocusAudioFocusManager.abandonDelayed(appContext, 350L, "overlay_user_exit")
    }

    private fun dismissOnMainThread(
        appContext: Context?,
        abandonAudioFocus: Boolean = true,
    ) {
        countDownTimer?.cancel()
        countDownTimer = null
        val view = overlayView
        val prevPkg = showingForPackage
        overlayView = null
        titleText = null
        subtitleText = null
        timerText = null
        showingForPackage = null
        dismissCallback = null
        if (view != null) {
            try {
                val wm = windowManager
                    ?: appContext?.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                wm?.removeViewImmediate(view)
                Log.i(TAG, "Overlay shield dismissed (was=$prevPkg)")
            } catch (e: Exception) {
                Log.w(TAG, "Error removing overlay view: ${e.message}")
            }
        }
        if (abandonAudioFocus && appContext != null && !FocusShieldActivity.isActive) {
            FocusAudioFocusManager.abandon(appContext, "overlay_dismissed")
        }
    }
}
