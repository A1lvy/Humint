package com.humint.app

/**
 * Pure Kotlin policy helper for [VoiceInputChannel], kept free of Android SDK
 * runtime dependencies so it can be unit-tested directly on the JVM.
 */
object VoiceRecognitionPolicy {
    const val COMPLETE_SILENCE_MS = 4000L
    const val POSSIBLY_COMPLETE_SILENCE_MS = 3000L
    const val MINIMUM_SPEECH_LENGTH_MS = 5000L

    const val MIN_START_INTERVAL_MS = 280L
    const val CONTINUOUS_RESTART_DELAY_MS = 300L
    const val FALLBACK_RESTART_DELAY_MS = 320L
    const val RECREATE_RESTART_DELAY_MS = 360L
    const val TRANSIENT_RECOVERY_DELAY_MS = 420L
    const val BUSY_RESTART_DELAY_MS = 500L

    const val MAX_CONSECUTIVE_EMPTY_RESTARTS = 20
    const val MAX_EMPTY_RESTARTS_AFTER_SPEECH = 10
    const val MAX_BUSY_RESTARTS = 3
    const val MAX_TRANSIENT_CLIENT_RECOVERIES = 2
    const val MAX_TRANSIENT_NETWORK_RECOVERIES_AFTER_SPEECH = 1

    // Mirrors android.speech.SpeechRecognizer error constants.
    const val ERROR_NETWORK_TIMEOUT = 1
    const val ERROR_NETWORK = 2
    const val ERROR_AUDIO = 3
    const val ERROR_SERVER = 4
    const val ERROR_CLIENT = 5
    const val ERROR_SPEECH_TIMEOUT = 6
    const val ERROR_NO_MATCH = 7
    const val ERROR_RECOGNIZER_BUSY = 8
    const val ERROR_INSUFFICIENT_PERMISSIONS = 9
    const val ERROR_TOO_MANY_REQUESTS = 10
    const val ERROR_SERVER_DISCONNECTED = 11
    const val ERROR_LANGUAGE_NOT_SUPPORTED = 12
    const val ERROR_LANGUAGE_UNAVAILABLE = 13
    const val ERROR_CANNOT_CHECK_SUPPORT = 14

    fun normalizeLocaleTag(raw: String?): String {
        val cleaned = raw?.trim()?.replace('_', '-') ?: ""
        if (cleaned.isEmpty()) return "id-ID"

        val lower = cleaned.lowercase()
        return when (lower) {
            "id", "in", "id-id", "in-id" -> "id-ID"
            "en", "en-us" -> "en-US"
            else -> {
                val parts = cleaned.split('-').filter { it.isNotBlank() }
                if (parts.size >= 2) {
                    val rawLang = parts[0].lowercase()
                    val lang = if (rawLang == "in") "id" else rawLang
                    val region = parts[1].uppercase()
                    "$lang-$region"
                } else {
                    if (lower == "in") "id-ID" else lower
                }
            }
        }
    }

    fun shouldFallbackToStandard(
        usingOnDevice: Boolean,
        preferOffline: Boolean,
        alreadyRetried: Boolean,
        errorCode: Int,
        sawSpeechStart: Boolean = false,
        receivedTextInAttempt: Boolean = false,
    ): Boolean {
        if (alreadyRetried || (!usingOnDevice && !preferOffline)) {
            return false
        }
        return when (errorCode) {
            ERROR_NETWORK_TIMEOUT,
            ERROR_NETWORK,
            ERROR_SERVER,
            ERROR_CLIENT,
            ERROR_SERVER_DISCONNECTED,
            ERROR_LANGUAGE_NOT_SUPPORTED,
            ERROR_LANGUAGE_UNAVAILABLE,
            ERROR_CANNOT_CHECK_SUPPORT -> true
            ERROR_NO_MATCH -> sawSpeechStart && !receivedTextInAttempt
            else -> false
        }
    }

    fun shouldRestartContinuously(errorCode: Int): Boolean {
        return errorCode == ERROR_NO_MATCH ||
            errorCode == ERROR_SPEECH_TIMEOUT ||
            errorCode == ERROR_RECOGNIZER_BUSY
    }

    fun shouldAttemptTransientRecovery(
        errorCode: Int,
        transientRecoveryCount: Int,
        hasCapturedTextInSession: Boolean,
    ): Boolean {
        return when (errorCode) {
            ERROR_CLIENT,
            ERROR_SERVER_DISCONNECTED ->
                transientRecoveryCount < MAX_TRANSIENT_CLIENT_RECOVERIES
            ERROR_TOO_MANY_REQUESTS,
            ERROR_SERVER,
            ERROR_NETWORK,
            ERROR_NETWORK_TIMEOUT ->
                hasCapturedTextInSession &&
                    transientRecoveryCount < MAX_TRANSIENT_NETWORK_RECOVERIES_AFTER_SPEECH
            else -> false
        }
    }

    fun shouldDegradeCalmlyToPaused(
        errorCode: Int,
        hasCapturedTextInSession: Boolean,
    ): Boolean {
        return hasCapturedTextInSession && errorCode != ERROR_INSUFFICIENT_PERMISSIONS
    }

    fun errorName(errorCode: Int): String {
        return when (errorCode) {
            ERROR_NETWORK_TIMEOUT -> "ERROR_NETWORK_TIMEOUT"
            ERROR_NETWORK -> "ERROR_NETWORK"
            ERROR_AUDIO -> "ERROR_AUDIO"
            ERROR_SERVER -> "ERROR_SERVER"
            ERROR_CLIENT -> "ERROR_CLIENT"
            ERROR_SPEECH_TIMEOUT -> "ERROR_SPEECH_TIMEOUT"
            ERROR_NO_MATCH -> "ERROR_NO_MATCH"
            ERROR_RECOGNIZER_BUSY -> "ERROR_RECOGNIZER_BUSY"
            ERROR_INSUFFICIENT_PERMISSIONS -> "ERROR_INSUFFICIENT_PERMISSIONS"
            ERROR_TOO_MANY_REQUESTS -> "ERROR_TOO_MANY_REQUESTS"
            ERROR_SERVER_DISCONNECTED -> "ERROR_SERVER_DISCONNECTED"
            ERROR_LANGUAGE_NOT_SUPPORTED -> "ERROR_LANGUAGE_NOT_SUPPORTED"
            ERROR_LANGUAGE_UNAVAILABLE -> "ERROR_LANGUAGE_UNAVAILABLE"
            ERROR_CANNOT_CHECK_SUPPORT -> "ERROR_CANNOT_CHECK_SUPPORT"
            else -> "ERROR_UNKNOWN"
        }
    }

    fun describeError(
        errorCode: Int,
        localeId: String,
        @Suppress("UNUSED_PARAMETER") triedStandardFallback: Boolean,
    ): String {
        val isEnglish = localeId.lowercase().startsWith("en")
        return when (errorCode) {
            ERROR_INSUFFICIENT_PERMISSIONS ->
                if (isEnglish) {
                    "Allow microphone access so Humint can capture your task."
                } else {
                    "Izinkan akses mikrofon agar Humint dapat mencatat tugasmu."
                }
            ERROR_AUDIO ->
                if (isEnglish) {
                    "Microphone is busy in another app. Close it, then tap the mic."
                } else {
                    "Mikrofon sedang dipakai aplikasi lain. Tutup aplikasi tersebut lalu ketuk mikrofon."
                }
            ERROR_LANGUAGE_NOT_SUPPORTED,
            ERROR_LANGUAGE_UNAVAILABLE,
            ERROR_CANNOT_CHECK_SUPPORT ->
                if (isEnglish) {
                    "Language pack unavailable offline. Connect to the internet, then tap the mic."
                } else {
                    "Paket bahasa belum tersedia offline. Hubungkan ke internet lalu ketuk mikrofon."
                }
            ERROR_NETWORK_TIMEOUT,
            ERROR_NETWORK ->
                if (isEnglish) {
                    "Network connection interrupted. Check your internet, then tap the mic."
                } else {
                    "Koneksi jaringan terputus. Periksa internet lalu ketuk mikrofon."
                }
            ERROR_SERVER,
            ERROR_SERVER_DISCONNECTED,
            ERROR_CLIENT,
            ERROR_RECOGNIZER_BUSY,
            ERROR_TOO_MANY_REQUESTS ->
                if (isEnglish) {
                    "Voice service paused momentarily. Tap the mic to continue."
                } else {
                    "Layanan suara sempat terputus. Ketuk mikrofon untuk melanjutkan."
                }
            ERROR_NO_MATCH,
            ERROR_SPEECH_TIMEOUT ->
                if (isEnglish) {
                    "Didn't catch your voice clearly. Tap the mic and speak again."
                } else {
                    "Suara belum terdengar jelas. Ketuk mikrofon lalu bicara kembali."
                }
            else ->
                if (isEnglish) {
                    "Voice recognition stopped (code $errorCode). Tap the mic to try again."
                } else {
                    "Pengenalan suara terhenti (kode $errorCode). Ketuk mikrofon untuk mencoba lagi."
                }
        }
    }
}
