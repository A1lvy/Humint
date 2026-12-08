package com.humint.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class VoiceRecognitionPolicyTest {
    @Test
    fun normalizesLocalesToStrictBcp47Tags() {
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag(null))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag(""))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag("id"))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag("in"))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag("id_ID"))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag("in_ID"))
        assertEquals("id-ID", VoiceRecognitionPolicy.normalizeLocaleTag("id-id"))
        assertEquals("en-US", VoiceRecognitionPolicy.normalizeLocaleTag("en"))
        assertEquals("en-US", VoiceRecognitionPolicy.normalizeLocaleTag("en_US"))
        assertEquals("en-GB", VoiceRecognitionPolicy.normalizeLocaleTag("en_gb"))
    }

    @Test
    fun fallsBackFromOfflineOrOnDeviceWhenLanguageOrNetworkFails() {
        val fallbackCodes = listOf(
            VoiceRecognitionPolicy.ERROR_NETWORK_TIMEOUT,
            VoiceRecognitionPolicy.ERROR_NETWORK,
            VoiceRecognitionPolicy.ERROR_SERVER,
            VoiceRecognitionPolicy.ERROR_CLIENT,
            VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
            VoiceRecognitionPolicy.ERROR_LANGUAGE_NOT_SUPPORTED,
            VoiceRecognitionPolicy.ERROR_LANGUAGE_UNAVAILABLE,
            VoiceRecognitionPolicy.ERROR_CANNOT_CHECK_SUPPORT,
        )

        for (code in fallbackCodes) {
            assertTrue(
                "Expected fallback for code=$code onDevice",
                VoiceRecognitionPolicy.shouldFallbackToStandard(
                    usingOnDevice = true,
                    preferOffline = true,
                    alreadyRetried = false,
                    errorCode = code,
                ),
            )
            assertTrue(
                "Expected fallback for code=$code with preferOffline",
                VoiceRecognitionPolicy.shouldFallbackToStandard(
                    usingOnDevice = false,
                    preferOffline = true,
                    alreadyRetried = false,
                    errorCode = code,
                ),
            )
            assertFalse(
                "Must not fallback twice for code=$code",
                VoiceRecognitionPolicy.shouldFallbackToStandard(
                    usingOnDevice = true,
                    preferOffline = true,
                    alreadyRetried = true,
                    errorCode = code,
                ),
            )
        }
    }

    @Test
    fun fallsBackOnSilentNoMatchOnlyWhenSpeechStartedWithoutText() {
        assertTrue(
            VoiceRecognitionPolicy.shouldFallbackToStandard(
                usingOnDevice = true,
                preferOffline = true,
                alreadyRetried = false,
                errorCode = VoiceRecognitionPolicy.ERROR_NO_MATCH,
                sawSpeechStart = true,
                receivedTextInAttempt = false,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldFallbackToStandard(
                usingOnDevice = true,
                preferOffline = true,
                alreadyRetried = false,
                errorCode = VoiceRecognitionPolicy.ERROR_NO_MATCH,
                sawSpeechStart = false,
                receivedTextInAttempt = false,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldFallbackToStandard(
                usingOnDevice = true,
                preferOffline = true,
                alreadyRetried = false,
                errorCode = VoiceRecognitionPolicy.ERROR_NO_MATCH,
                sawSpeechStart = true,
                receivedTextInAttempt = true,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldFallbackToStandard(
                usingOnDevice = true,
                preferOffline = true,
                alreadyRetried = false,
                errorCode = VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS,
                sawSpeechStart = true,
                receivedTextInAttempt = false,
            ),
        )
    }

    @Test
    fun restartsContinuouslyOnlyForSilenceNoMatchOrBusy() {
        assertTrue(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_NO_MATCH))
        assertTrue(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_SPEECH_TIMEOUT))
        assertTrue(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_RECOGNIZER_BUSY))

        assertFalse(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS))
        assertFalse(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_AUDIO))
        assertFalse(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_NETWORK))
        assertFalse(VoiceRecognitionPolicy.shouldRestartContinuously(VoiceRecognitionPolicy.ERROR_LANGUAGE_UNAVAILABLE))
    }

    @Test
    fun attemptsBoundedTransientRecoveryForBinderAndPostSpeechHiccups() {
        // ERROR_CLIENT and ERROR_SERVER_DISCONNECTED allow up to 2 retries regardless of speech.
        assertTrue(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_CLIENT,
                transientRecoveryCount = 0,
                hasCapturedTextInSession = false,
            ),
        )
        assertTrue(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
                transientRecoveryCount = 1,
                hasCapturedTextInSession = false,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
                transientRecoveryCount = 2,
                hasCapturedTextInSession = true,
            ),
        )

        // Network/Server hiccups allow 1 retry only after speech was already captured in session.
        assertFalse(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_NETWORK,
                transientRecoveryCount = 0,
                hasCapturedTextInSession = false,
            ),
        )
        assertTrue(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_NETWORK,
                transientRecoveryCount = 0,
                hasCapturedTextInSession = true,
            ),
        )
        assertTrue(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_SERVER,
                transientRecoveryCount = 0,
                hasCapturedTextInSession = true,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldAttemptTransientRecovery(
                errorCode = VoiceRecognitionPolicy.ERROR_SERVER,
                transientRecoveryCount = 1,
                hasCapturedTextInSession = true,
            ),
        )
    }

    @Test
    fun degradesCalmlyToPausedWhenUsableTextAlreadyCaptured() {
        assertTrue(
            VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                errorCode = VoiceRecognitionPolicy.ERROR_NETWORK,
                hasCapturedTextInSession = true,
            ),
        )
        assertTrue(
            VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                errorCode = VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
                hasCapturedTextInSession = true,
            ),
        )
        assertTrue(
            VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                errorCode = VoiceRecognitionPolicy.ERROR_CLIENT,
                hasCapturedTextInSession = true,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                errorCode = VoiceRecognitionPolicy.ERROR_NETWORK,
                hasCapturedTextInSession = false,
            ),
        )
        assertFalse(
            VoiceRecognitionPolicy.shouldDegradeCalmlyToPaused(
                errorCode = VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS,
                hasCapturedTextInSession = true,
            ),
        )
    }

    @Test
    fun describesErrorsClearlyAndLanguageConsistently() {
        val idServerDisconnected = VoiceRecognitionPolicy.describeError(
            VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
            "id-ID",
            triedStandardFallback = true,
        )
        assertTrue(idServerDisconnected.contains("mikrofon"))
        assertFalse(idServerDisconnected.lowercase().contains("offline"))

        val enServerDisconnected = VoiceRecognitionPolicy.describeError(
            VoiceRecognitionPolicy.ERROR_SERVER_DISCONNECTED,
            "en-US",
            triedStandardFallback = true,
        )
        assertTrue(enServerDisconnected.contains("Tap the mic"))
        assertFalse(enServerDisconnected.contains("Bahasa"))

        val idNetMsg = VoiceRecognitionPolicy.describeError(
            VoiceRecognitionPolicy.ERROR_NETWORK,
            "id-ID",
            triedStandardFallback = true,
        )
        assertTrue(idNetMsg.contains("internet"))

        val enNetMsg = VoiceRecognitionPolicy.describeError(
            VoiceRecognitionPolicy.ERROR_NETWORK,
            "en-US",
            triedStandardFallback = true,
        )
        assertTrue(enNetMsg.contains("internet"))
        assertTrue(enNetMsg.lowercase().contains("tap the mic"))

        val enPermMsg = VoiceRecognitionPolicy.describeError(
            VoiceRecognitionPolicy.ERROR_INSUFFICIENT_PERMISSIONS,
            "en-US",
            triedStandardFallback = false,
        )
        assertTrue(enPermMsg.contains("microphone"))
    }
}
