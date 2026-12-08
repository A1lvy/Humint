package com.humint.app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference
import kotlin.math.max

object VoiceInputChannel : EventChannel.StreamHandler {
    private const val TAG = "HumintVoice"
    private const val METHOD_CHANNEL = "com.humint.app/voice_input"
    private const val EVENT_CHANNEL = "com.humint.app/voice_input_events"
    private const val REQUEST_RECORD_AUDIO = 4401

    private val mainHandler = Handler(Looper.getMainLooper())
    private val standardModeLocales = mutableSetOf<String>()
    private var activityRef: WeakReference<Activity>? = null
    private var eventSink: EventChannel.EventSink? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var speechRecognizer: SpeechRecognizer? = null

    private var sessionGeneration: Int = 0
    private var currentAttemptId: Int = 0
    private var isSessionActive: Boolean = false
    private var activeLocaleId: String = "id-ID"
    private var currentPreferOffline: Boolean = true
    private var usingOnDeviceRecognizer: Boolean = false
    private var retriedWithStandardRecognizer: Boolean = false
    private var isStoppingOrCancelling: Boolean = false
    private var sawSpeechStartInAttempt: Boolean = false
    private var receivedTextInAttempt: Boolean = false
    private var hasCapturedTextInSession: Boolean = false
    private var restartCountInSession: Int = 0
    private var transientRecoveryCount: Int = 0
    private var consecutiveEmptyRestarts: Int = 0
    private var consecutiveBusyRestarts: Int = 0
    private var lastStartElapsedMs: Long = 0L
    private var lastPartialTranscript: String = ""
    private var pendingRestartRunnable: Runnable? = null

    fun register(activity: Activity, messenger: BinaryMessenger) {
        activityRef = WeakReference(activity)
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            handleMethodCall(activity, call, result)
        }
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_RECORD_AUDIO) return false
        val pending = pendingPermissionResult
        pendingPermissionResult = null
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pending?.success(granted)
        return true
    }

    fun dispose() {
        mainHandler.post {
            sessionGeneration++
            currentAttemptId++
            isSessionActive = false
            isStoppingOrCancelling = true
            cancelPendingRestart()
            lastPartialTranscript = ""
            destroyRecognizerLocked()
        }
        pendingPermissionResult = null
        eventSink = null
        activityRef = null
    }

    private fun handleMethodCall(
        activity: Activity,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val context = activity.applicationContext
        when (call.method) {
            "isAvailable" -> {
                val standardAvailable = SpeechRecognizer.isRecognitionAvailable(context)
                val onDeviceAvailable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    SpeechRecognizer.isOnDeviceRecognitionAvailable(context)
                } else {
                    false
                }
                result.success(standardAvailable || onDeviceAvailable)
            }

            "hasPermission" -> {
                result.success(hasAudioPermission(context))
            }

            "requestPermission" -> {
                if (hasAudioPermission(context)) {
                    result.success(true)
                    return
                }
                pendingPermissionResult?.success(false)
                pendingPermissionResult = result
                val currentActivity = activityRef?.get() ?: activity
                ActivityCompat.requestPermissions(
                    currentActivity,
                    arrayOf(Manifest.permission.RECORD_AUDIO),
                    REQUEST_RECORD_AUDIO,
                )
            }

            "startListening" -> {
                val rawLocale = call.argument<String>("localeId")
                val localeId = VoiceRecognitionPolicy.normalizeLocaleTag(rawLocale)
                if (!hasAudioPermission(context)) {
                    emitEvent(
                        mapOf(
                            "type" to "error",
                            "code" to "permission_denied",
                            "message" to VoiceRecognitionPolicy.describeError(
                                errorCode = VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS,
                                localeId = localeId,
                                triedStandardFallback = false,
                            ),
                        ),
                    )
                    result.success(false)
                    return
                }
                val preferOffline = call.argument<Boolean>("preferOffline") ?: true
                Log.i(TAG, "startListening rawLocale=$rawLocale normalized=$localeId preferOffline=$preferOffline stickyStandard=${standardModeLocales.contains(localeId)}")
                startListeningOnMain(context, localeId, preferOffline, result)
            }

            "stopListening" -> {
                mainHandler.post {
                    isSessionActive = false
                    isStoppingOrCancelling = true
                    cancelPendingRestart()
                    try {
                        speechRecognizer?.stopListening()
                    } catch (_: Exception) {
                        // Ignore stop errors if recognizer already finished.
                    }
                    emitEvent(
                        mapOf(
                            "type" to "status",
                            "status" to "processing",
                            "isOnDevice" to usingOnDeviceRecognizer,
                        ),
                    )
                }
                result.success(null)
            }

            "cancelListening" -> {
                mainHandler.post {
                    sessionGeneration++
                    currentAttemptId++
                    isSessionActive = false
                    isStoppingOrCancelling = true
                    cancelPendingRestart()
                    lastPartialTranscript = ""
                    destroyRecognizerLocked()
                }
                result.success(null)
            }

            "openAppSettings" -> {
                val intent = Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:${context.packageName}"),
                ).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                try {
                    activity.startActivity(intent)
                } catch (_: Exception) {
                    // Best-effort settings launch.
                }
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun hasAudioPermission(context: Context): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun modeLabel(): String {
        return when {
            usingOnDeviceRecognizer -> "on-device"
            currentPreferOffline -> "standard-offline-pref"
            else -> "standard-online"
        }
    }

    private fun cancelPendingRestart() {
        pendingRestartRunnable?.let { mainHandler.removeCallbacks(it) }
        pendingRestartRunnable = null
    }

    private fun startListeningOnMain(
        context: Context,
        localeId: String,
        preferOffline: Boolean,
        result: MethodChannel.Result?,
    ) {
        mainHandler.post {
            sessionGeneration++
            currentAttemptId++
            cancelPendingRestart()

            val stickyStandard = standardModeLocales.contains(localeId)
            isSessionActive = true
            activeLocaleId = localeId
            currentPreferOffline = if (stickyStandard) false else preferOffline
            retriedWithStandardRecognizer = stickyStandard
            isStoppingOrCancelling = false
            restartCountInSession = 0
            transientRecoveryCount = 0
            hasCapturedTextInSession = false
            consecutiveEmptyRestarts = 0
            consecutiveBusyRestarts = 0
            lastPartialTranscript = ""

            val useOnDevice = !stickyStandard &&
                currentPreferOffline &&
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                SpeechRecognizer.isOnDeviceRecognitionAvailable(context)

            val started = startRecognizerAttempt(
                context = context,
                useOnDevice = useOnDevice,
                preferOffline = currentPreferOffline,
                generation = sessionGeneration,
                forceRecreate = true,
            )
            result?.success(started)
        }
    }

    private fun startRecognizerAttempt(
        context: Context,
        useOnDevice: Boolean,
        preferOffline: Boolean,
        generation: Int,
        forceRecreate: Boolean,
    ): Boolean {
        if (generation != sessionGeneration || !isSessionActive) {
            return false
        }

        currentAttemptId++
        val attemptId = currentAttemptId
        sawSpeechStartInAttempt = false
        receivedTextInAttempt = false
        lastPartialTranscript = ""

        val canReuse = !forceRecreate &&
            speechRecognizer != null &&
            usingOnDeviceRecognizer == useOnDevice

        val recognizer = if (canReuse) {
            speechRecognizer!!
        } else {
            destroyRecognizerLocked()
            try {
                if (useOnDevice && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    usingOnDeviceRecognizer = true
                    SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
                } else {
                    usingOnDeviceRecognizer = false
                    SpeechRecognizer.createSpeechRecognizer(context)
                }
            } catch (e: Exception) {
                Log.w(TAG, "createSpeechRecognizer failed (onDevice=$useOnDevice preferOffline=$preferOffline): ${e.message}")
                if ((useOnDevice || preferOffline) && !retriedWithStandardRecognizer) {
                    retriedWithStandardRecognizer = true
                    currentPreferOffline = false
                    standardModeLocales.add(activeLocaleId)
                    return startRecognizerAttempt(
                        context = context,
                        useOnDevice = false,
                        preferOffline = false,
                        generation = generation,
                        forceRecreate = true,
                    )
                }
                isSessionActive = false
                emitEvent(
                    mapOf(
                        "type" to "error",
                        "code" to "unavailable",
                        "message" to VoiceRecognitionPolicy.describeError(
                            errorCode = VoiceRecognitionPolicy.ERROR_LANGUAGE_UNAVAILABLE,
                            localeId = activeLocaleId,
                            triedStandardFallback = retriedWithStandardRecognizer,
                        ),
                    ),
                )
                return false
            }
        }

        speechRecognizer = recognizer
        recognizer.setRecognitionListener(createListener(context, generation, attemptId))

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, activeLocaleId)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, activeLocaleId)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, preferOffline)
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS,
                VoiceRecognitionPolicy.COMPLETE_SILENCE_MS,
            )
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS,
                VoiceRecognitionPolicy.POSSIBLY_COMPLETE_SILENCE_MS,
            )
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS,
                VoiceRecognitionPolicy.MINIMUM_SPEECH_LENGTH_MS,
            )
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, context.packageName)
        }

        lastStartElapsedMs = SystemClock.elapsedRealtime()
        Log.i(
            TAG,
            "startAttempt gen=$generation attempt=$attemptId restarts=$restartCountInSession reused=$canReuse locale=$activeLocaleId mode=${modeLabel()} preferOffline=$preferOffline stickyStandard=${standardModeLocales.contains(activeLocaleId)}",
        )

        return try {
            recognizer.startListening(intent)
            emitEvent(
                mapOf(
                    "type" to "status",
                    "status" to "listening",
                    "isOnDevice" to usingOnDeviceRecognizer,
                ),
            )
            true
        } catch (e: Exception) {
            Log.w(TAG, "startListening threw (mode=${modeLabel()} preferOffline=$preferOffline): ${e.message}")
            destroyRecognizerLocked()
            if ((usingOnDeviceRecognizer || preferOffline) && !retriedWithStandardRecognizer) {
                retriedWithStandardRecognizer = true
                currentPreferOffline = false
                standardModeLocales.add(activeLocaleId)
                return startRecognizerAttempt(
                    context = context,
                    useOnDevice = false,
                    preferOffline = false,
                    generation = generation,
                    forceRecreate = true,
                )
            }
            if (hasCapturedTextInSession) {
                isSessionActive = false
                emitEvent(
                    mapOf(
                        "type" to "status",
                        "status" to "paused",
                        "isOnDevice" to usingOnDeviceRecognizer,
                    ),
                )
                return false
            }
            isSessionActive = false
            emitEvent(
                mapOf(
                    "type" to "error",
                    "code" to "error",
                    "message" to VoiceRecognitionPolicy.describeError(
                        errorCode = VoiceRecognitionPolicy.ERROR_CLIENT,
                        localeId = activeLocaleId,
                        triedStandardFallback = retriedWithStandardRecognizer,
                    ),
                ),
            )
            false
        }
    }

    private fun scheduleRestart(
        context: Context,
        generation: Int,
        useOnDevice: Boolean,
        preferOffline: Boolean,
        forceRecreate: Boolean,
        delayMs: Long,
    ) {
        cancelPendingRestart()
        if (forceRecreate) {
            // Unbind old RecognitionService before cooldown so the new binder connects cleanly.
            destroyRecognizerLocked()
        }

        val sinceLastStart = SystemClock.elapsedRealtime() - lastStartElapsedMs
        val pacedDelay = max(delayMs, VoiceRecognitionPolicy.MIN_START_INTERVAL_MS - sinceLastStart)

        val runnable = Runnable {
            pendingRestartRunnable = null
            if (generation != sessionGeneration || !isSessionActive) return@Runnable
            restartCountInSession++
            startRecognizerAttempt(
                context = context,
                useOnDevice = useOnDevice,
                preferOffline = preferOffline,
                generation = generation,
                forceRecreate = forceRecreate,
            )
        }
        pendingRestartRunnable = runnable
        mainHandler.postDelayed(runnable, pacedDelay)
    }

    private fun createListener(
        context: Context,
        generation: Int,
        attemptId: Int,
    ): RecognitionListener {
        return object : RecognitionListener {
            private fun isCurrent(): Boolean {
                return generation == sessionGeneration && attemptId == currentAttemptId
            }

            private fun flushPendingPartialIfAny() {
                if (lastPartialTranscript.isNotEmpty()) {
                    emitEvent(
                        mapOf(
                            "type" to "segment",
                            "text" to lastPartialTranscript,
                            "isOnDevice" to usingOnDeviceRecognizer,
                        ),
                    )
                    hasCapturedTextInSession = true
                    lastPartialTranscript = ""
                    consecutiveEmptyRestarts = 0
                }
            }

            override fun onReadyForSpeech(params: Bundle?) {
                if (!isCurrent()) return
                Log.d(TAG, "onReadyForSpeech gen=$generation attempt=$attemptId locale=$activeLocaleId mode=${modeLabel()}")
                emitEvent(
                    mapOf(
                        "type" to "status",
                        "status" to "listening",
                        "isOnDevice" to usingOnDeviceRecognizer,
                    ),
                )
            }

            override fun onBeginningOfSpeech() {
                if (!isCurrent()) return
                sawSpeechStartInAttempt = true
                consecutiveBusyRestarts = 0
                Log.d(TAG, "onBeginningOfSpeech gen=$generation attempt=$attemptId")
            }

            override fun onRmsChanged(rmsdB: Float) {
                if (!isCurrent()) return
                val normalized = ((rmsdB + 2.0f) / 12.0f).coerceIn(0.0f, 1.0f)
                emitEvent(
                    mapOf(
                        "type" to "soundLevel",
                        "soundLevel" to normalized.toDouble(),
                        "isOnDevice" to usingOnDeviceRecognizer,
                    ),
                )
            }

            override fun onBufferReceived(buffer: ByteArray?) {}

            override fun onEndOfSpeech() {
                if (!isCurrent()) return
                Log.d(TAG, "onEndOfSpeech gen=$generation attempt=$attemptId")
            }

            override fun onError(error: Int) {
                if (!isCurrent()) return
                // Invalidate this attempt immediately so trailing callbacks cannot re-enter.
                currentAttemptId++

                Log.w(
                    TAG,
                    "onError gen=$generation attempt=$attemptId code=$error (${VoiceRecognitionPolicy.errorName(error)}) locale=$activeLocaleId mode=${modeLabel()} preferOffline=$currentPreferOffline restarts=$restartCountInSession transientRetries=$transientRecoveryCount hasSessionText=$hasCapturedTextInSession sawSpeech=$sawSpeechStartInAttempt receivedText=$receivedTextInAttempt",
                )

                if (isStoppingOrCancelling) {
                    isStoppingOrCancelling = false
                    return
                }

                // 1. Sticky fallback from on-device/offline to standard online recognizer.
                if (VoiceRecognitionPolicy.shouldFallbackToStandard(
                        usingOnDevice = usingOnDeviceRecognizer,
                        preferOffline = currentPreferOffline,
                        alreadyRetried = retriedWithStandardRecognizer,
                        errorCode = error,
                        sawSpeechStart = sawSpeechStartInAttempt,
                        receivedTextInAttempt = receivedTextInAttempt,
                    )
                ) {
                    if (receivedTextInAttempt) {
                        flushPendingPartialIfAny()
                    } else {
                        lastPartialTranscript = ""
                    }
                    retriedWithStandardRecognizer = true
                    currentPreferOffline = false
                    usingOnDeviceRecognizer = false
                    standardModeLocales.add(activeLocaleId)
                    Log.i(
                        TAG,
                        "Sticky fallback -> standard-online for locale=$activeLocaleId (trigger code=$error)",
                    )
                    scheduleRestart(
                        context = context,
                        generation = generation,
                        useOnDevice = false,
                        preferOffline = false,
                        forceRecreate = true,
                        delayMs = VoiceRecognitionPolicy.FALLBACK_RESTART_DELAY_MS,
                    )
                    return
                }

                // 2. Normal continuous silence / no-match / busy restart.
                if (isSessionActive && VoiceRecognitionPolicy.shouldRestartContinuously(error)) {
                    flushPendingPartialIfAny()

                    if (error == SpeechRecognizer.ERROR_RECOGNIZER_BUSY) {
                        consecutiveBusyRestarts++
                        if (consecutiveBusyRestarts <= VoiceRecognitionPolicy.MAX_BUSY_RESTARTS) {
                            scheduleRestart(
                                context = context,
                                generation = generation,
                                useOnDevice = usingOnDeviceRecognizer,
                                preferOffline = currentPreferOffline,
                                forceRecreate = consecutiveBusyRestarts >= 2,
                                delayMs = VoiceRecognitionPolicy.BUSY_RESTART_DELAY_MS,
                            )
                            return
                        }
                    } else {
                        consecutiveEmptyRestarts++
                        val maxEmpty = if (hasCapturedTextInSession) {
                            VoiceRecognitionPolicy.MAX_EMPTY_RESTARTS_AFTER_SPEECH
                        } else {
                            VoiceRecognitionPolicy.MAX_CONSECUTIVE_EMPTY_RESTARTS
                        }
                        if (consecutiveEmptyRestarts <= maxEmpty) {
                            scheduleRestart(
                                context = context,
                                generation = generation,
                                useOnDevice = usingOnDeviceRecognizer,
                                preferOffline = currentPreferOffline,
                                forceRecreate = false,
                                delayMs = VoiceRecognitionPolicy.CONTINUOUS_RESTART_DELAY_MS,
                            )
                            return
                        }
                    }
                }

                // 3. Transient Binder/service disconnect recovery via paced recreate.
                if (isSessionActive &&
                    VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                        errorCode = error,
                        transientRecoveryCount = transientRecoveryCount,
                        hasCapturedTextInSession = hasCapturedTextInSession,
                    )
                ) {
                    flushPendingPartialIfAny()
                    transientRecoveryCount++
                    Log.i(
                        TAG,
                        "Transient recovery #$transientRecoveryCount for code=$error (${VoiceRecognitionPolicy.errorName(error)}) mode=${modeLabel()}",
                    )
                    scheduleRestart(
                        context = context,
                        generation = generation,
                        useOnDevice = usingOnDeviceRecognizer,
                        preferOffline = currentPreferOffline,
                        forceRecreate = true,
                        delayMs = VoiceRecognitionPolicy.TRANSIENT_RECOVERY_DELAY_MS,
                    )
                    return
                }

                // 4. Calm degraded pause if usable text was already captured; otherwise surface clean error.
                flushPendingPartialIfAny()
                isSessionActive = false
                cancelPendingRestart()
                destroyRecognizerLocked()

                if (VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                        errorCode = error,
                        hasCapturedTextInSession = hasCapturedTextInSession,
                    )
                ) {
                    Log.i(
                        TAG,
                        "Calm degraded pause after code=$error; preserving captured transcript",
                    )
                    emitEvent(
                        mapOf(
                            "type" to "status",
                            "status" to "paused",
                            "isOnDevice" to usingOnDeviceRecognizer,
                        ),
                    )
                    return
                }

                val code = when (error) {
                    VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS -> "permission_denied"
                    VoiceRecognitionPolicy.ERROR_LANGUAGE_NOT_SUPPORTED,
                    VoiceRecognitionPolicy.ERROR_LANGUAGE_UNAVAILABLE,
                    VoiceRecognitionPolicy.ERROR_CANNOT_CHECK_SUPPORT -> "unavailable"
                    else -> "error"
                }

                emitEvent(
                    mapOf(
                        "type" to "error",
                        "code" to code,
                        "message" to VoiceRecognitionPolicy.describeError(
                            errorCode = error,
                            localeId = activeLocaleId,
                            triedStandardFallback = retriedWithStandardRecognizer,
                        ),
                        "isOnDevice" to usingOnDeviceRecognizer,
                    ),
                )
            }

            override fun onResults(results: Bundle?) {
                if (!isCurrent()) return
                // Invalidate this attempt immediately so no trailing duplicate callback can fire.
                currentAttemptId++

                val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull()?.trim().orEmpty()
                val text = if (best.isNotEmpty()) best else lastPartialTranscript
                lastPartialTranscript = ""
                transientRecoveryCount = 0

                if (text.isNotEmpty()) {
                    hasCapturedTextInSession = true
                    consecutiveEmptyRestarts = 0
                }

                Log.i(
                    TAG,
                    "onResults gen=$generation attempt=$attemptId mode=${modeLabel()} restarts=$restartCountInSession text='$text'",
                )

                if (isSessionActive && !isStoppingOrCancelling) {
                    if (text.isNotEmpty()) {
                        emitEvent(
                            mapOf(
                                "type" to "segment",
                                "text" to text,
                                "isOnDevice" to usingOnDeviceRecognizer,
                            ),
                        )
                    }
                    // Reuse existing recognizer instance with clean pacing to avoid Binder collisions.
                    scheduleRestart(
                        context = context,
                        generation = generation,
                        useOnDevice = usingOnDeviceRecognizer,
                        preferOffline = currentPreferOffline,
                        forceRecreate = false,
                        delayMs = VoiceRecognitionPolicy.CONTINUOUS_RESTART_DELAY_MS,
                    )
                } else {
                    isStoppingOrCancelling = false
                    emitEvent(
                        mapOf(
                            "type" to "final",
                            "text" to text,
                            "isOnDevice" to usingOnDeviceRecognizer,
                        ),
                    )
                }
            }

            override fun onPartialResults(partialResults: Bundle?) {
                if (!isCurrent()) return
                val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val partial = matches?.firstOrNull()?.trim().orEmpty()
                if (partial.isNotEmpty()) {
                    receivedTextInAttempt = true
                    hasCapturedTextInSession = true
                    consecutiveEmptyRestarts = 0
                    transientRecoveryCount = 0
                    lastPartialTranscript = partial
                    Log.d(TAG, "onPartialResults gen=$generation attempt=$attemptId text='$partial'")
                    emitEvent(
                        mapOf(
                            "type" to "partial",
                            "text" to partial,
                            "isOnDevice" to usingOnDeviceRecognizer,
                        ),
                    )
                }
            }

            override fun onEvent(eventType: Int, params: Bundle?) {}
        }
    }

    private fun destroyRecognizerLocked() {
        try {
            speechRecognizer?.cancel()
            speechRecognizer?.destroy()
        } catch (_: Exception) {
            // Safe cleanup.
        }
        speechRecognizer = null
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(payload)
        }
    }
}
