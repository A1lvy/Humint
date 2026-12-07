package com.humint.app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log

/**
 * Acquires exclusive Android media audio focus (`AUDIOFOCUS_GAIN`) the instant
 * a blocked app triggers Focus Mode so media players (TikTok, Reels, YouTube,
 * Snapchat, Spotify) immediately pause or mute playback even if HyperOS delays
 * background Activity transitions.
 */
object FocusAudioFocusManager {
    private const val TAG = "HumintFocus"

    private val lock = Any()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var activeRequest: AudioFocusRequest? = null
    private var pendingAbandonRunnable: Runnable? = null

    @Volatile
    var isHoldingFocus: Boolean = false
        private set

    private val focusChangeListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
        Log.d(TAG, "AudioFocus change=$focusChange")
    }

    fun acquire(context: Context, blockedPackage: String): Boolean {
        val appContext = context.applicationContext
        val audioManager = appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return false

        synchronized(lock) {
            pendingAbandonRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingAbandonRunnable = null

            val result = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(attributes)
                    .setAcceptsDelayedFocusGain(false)
                    .setWillPauseWhenDucked(false)
                    .setOnAudioFocusChangeListener(focusChangeListener)
                    .build()
                activeRequest = request
                audioManager.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(
                    focusChangeListener,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN,
                )
            }

            isHoldingFocus = (result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
            val resultLabel = when (result) {
                AudioManager.AUDIOFOCUS_REQUEST_GRANTED -> "GRANTED"
                AudioManager.AUDIOFOCUS_REQUEST_FAILED -> "FAILED"
                AudioManager.AUDIOFOCUS_REQUEST_DELAYED -> "DELAYED"
                else -> "UNKNOWN($result)"
            }
            Log.i(TAG, "AudioFocus acquire for $blockedPackage -> result=$resultLabel")
            return isHoldingFocus
        }
    }

    fun abandon(context: Context, reason: String) {
        val appContext = context.applicationContext
        val audioManager = appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

        synchronized(lock) {
            pendingAbandonRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingAbandonRunnable = null

            val hadFocus = isHoldingFocus || activeRequest != null
            if (!hadFocus) return

            if (audioManager != null) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        activeRequest?.let { audioManager.abandonAudioFocusRequest(it) }
                    } else {
                        @Suppress("DEPRECATION")
                        audioManager.abandonAudioFocus(focusChangeListener)
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "AudioFocus abandon failed ($reason): ${e.message}")
                }
            }

            activeRequest = null
            isHoldingFocus = false
            Log.i(TAG, "AudioFocus abandoned (reason=$reason)")
        }
    }

    fun abandonDelayed(context: Context, delayMs: Long, reason: String) {
        val appContext = context.applicationContext
        synchronized(lock) {
            pendingAbandonRunnable?.let { mainHandler.removeCallbacks(it) }
            if (!isHoldingFocus && activeRequest == null) {
                pendingAbandonRunnable = null
                return
            }
            val runnable = Runnable {
                abandon(appContext, reason)
            }
            pendingAbandonRunnable = runnable
            mainHandler.postDelayed(runnable, delayMs)
        }
    }
}
