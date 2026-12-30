package com.speakbridge.app.speakbridge

import android.Manifest
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {

    private val methodChannelName = "com.speakbridge.app.speakbridge/native"
    private val eventChannelName = "com.speakbridge.app.speakbridge/events"
    private val micPermissionRequestCode = 4012

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    private lateinit var database: SpeakBridgeDatabase

    // Offline TTS
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var offlineEnglishVoices: List<Voice> = emptyList()
    private var offlineTamilVoices: List<Voice> = emptyList()
    private var activeSpeechRate = 0.9f

    // Offline ASR
    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false
    private var pendingPermissionResult: MethodChannel.Result? = null

    // Local practice recording (app-private storage only, never uploaded)
    private var mediaRecorder: MediaRecorder? = null
    private var mediaPlayer: MediaPlayer? = null
    private var isRecording = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        database = SpeakBridgeDatabase(applicationContext)
        tts = TextToSpeech(applicationContext, this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                handleMethodCall(call, result)
            }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getCapabilities" -> result.success(buildCapabilitiesMap())
                "hasMicPermission" -> result.success(hasMicPermission())
                "requestMicPermission" -> requestMicPermission(result)

                // TTS
                "speak" -> {
                    val text = call.argument<String>("text") ?: ""
                    val lang = call.argument<String>("lang") ?: "en-IN"
                    val rate = (call.argument<Double>("rate") ?: activeSpeechRate.toDouble()).toFloat()
                    val pitch = (call.argument<Double>("pitch") ?: 1.0).toFloat()
                    result.success(speakOffline(text, lang, rate, pitch))
                }
                "stopSpeaking" -> {
                    tts?.stop()
                    emitEvent(mapOf("type" to "tts_done", "utteranceId" to "stopped"))
                    result.success(true)
                }

                // ASR
                "startListening" -> {
                    val lang = call.argument<String>("lang") ?: "en-IN"
                    startOfflineListening(lang, result)
                }
                "stopListening" -> {
                    stopListeningInternal()
                    result.success(true)
                }

                // System settings for one-time offline voice/language setup
                "openTtsInstallSettings" -> {
                    openIntentSafely(Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA))
                    result.success(true)
                }
                "openTtsSettings" -> {
                    openIntentSafely(Intent("com.android.settings.TTS_SETTINGS"))
                    result.success(true)
                }
                "openVoiceInputSettings" -> {
                    openIntentSafely(Intent(Settings.ACTION_VOICE_INPUT_SETTINGS))
                    result.success(true)
                }
                "openAppSettings" -> {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = android.net.Uri.fromParts("package", packageName, null)
                    }
                    openIntentSafely(intent)
                    result.success(true)
                }

                // Local practice recording (100% private on device)
                "startRecording" -> result.success(startLocalRecording())
                "stopRecording" -> result.success(stopLocalRecording())
                "playLastRecording" -> result.success(playLastLocalRecording())
                "stopPlayback" -> {
                    stopMediaPlayback()
                    result.success(true)
                }
                "hasLastRecording" -> result.success(getRecordingFile().exists() && getRecordingFile().length() > 0)
                "deleteRecordings" -> result.success(deleteAllLocalRecordings())

                // Local SQLite database
                "dbGetAllSettings" -> result.success(database.getAllSettings())
                "dbSetSetting" -> {
                    val key = call.argument<String>("key") ?: ""
                    val value = call.argument<String>("value") ?: ""
                    database.setSetting(key, value)
                    result.success(true)
                }
                "dbGetCompletedLessons" -> result.success(database.getCompletedLessons())
                "dbMarkLessonCompleted" -> {
                    val lessonId = call.argument<String>("lessonId") ?: ""
                    val score = call.argument<Double>("score") ?: 1.0
                    database.markLessonCompleted(lessonId, score)
                    result.success(true)
                }
                "dbGetFavoriteWords" -> result.success(database.getFavoriteWordIds())
                "dbSetFavoriteWord" -> {
                    val wordId = call.argument<String>("wordId") ?: ""
                    val isFav = call.argument<Boolean>("isFavorite") ?: false
                    database.setFavoriteWord(wordId, isFav)
                    result.success(true)
                }
                "dbGetPracticeHistory" -> {
                    val limit = call.argument<Int>("limit") ?: 200
                    result.success(database.getPracticeHistory(limit))
                }
                "dbAddPracticeHistory" -> {
                    @Suppress("UNCHECKED_CAST")
                    val entry = call.arguments as? Map<String, Any?> ?: emptyMap()
                    val rowId = database.addPracticeHistory(entry)
                    result.success(rowId)
                }
                "dbDeletePracticeHistory" -> {
                    database.deletePracticeHistory()
                    result.success(true)
                }
                "dbDeleteAllProgress" -> {
                    database.deleteAllProgress()
                    deleteAllLocalRecordings()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("NATIVE_ERROR", e.localizedMessage ?: "Unexpected native error", null)
        }
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            ttsReady = true
            refreshOfflineVoices()
            tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(utteranceId: String?) {
                    emitEvent(mapOf("type" to "tts_start", "utteranceId" to (utteranceId ?: "")))
                }

                override fun onDone(utteranceId: String?) {
                    emitEvent(mapOf("type" to "tts_done", "utteranceId" to (utteranceId ?: "")))
                }

                @Deprecated("Deprecated in Java")
                override fun onError(utteranceId: String?) {
                    emitEvent(
                        mapOf(
                            "type" to "tts_error",
                            "utteranceId" to (utteranceId ?: ""),
                            "message" to "Offline speech synthesis failed"
                        )
                    )
                }

                override fun onError(utteranceId: String?, errorCode: Int) {
                    emitEvent(
                        mapOf(
                            "type" to "tts_error",
                            "utteranceId" to (utteranceId ?: ""),
                            "errorCode" to errorCode,
                            "message" to "Offline TTS voice unavailable (error $errorCode)"
                        )
                    )
                }
            })
            emitEvent(mapOf("type" to "tts_ready", "capabilities" to buildCapabilitiesMap()))
        } else {
            ttsReady = false
            emitEvent(
                mapOf(
                    "type" to "tts_error",
                    "message" to "Local TTS engine could not be initialized on this device."
                )
            )
        }
    }

    private fun refreshOfflineVoices() {
        val engine = tts ?: return
        val allVoices = try {
            engine.voices?.toList() ?: emptyList()
        } catch (_: Exception) {
            emptyList()
        }
        offlineEnglishVoices = allVoices.filter { v ->
            v.locale.language.equals("en", ignoreCase = true) && !v.isNetworkConnectionRequired
        }
        offlineTamilVoices = allVoices.filter { v ->
            v.locale.language.equals("ta", ignoreCase = true) && !v.isNetworkConnectionRequired
        }
    }

    private fun pickBestOfflineVoice(requestedTag: String): Voice? {
        refreshOfflineVoices()
        val lower = requestedTag.lowercase(Locale.ROOT)
        if (lower.startsWith("ta")) {
            return offlineTamilVoices.firstOrNull {
                it.locale.country.equals("IN", ignoreCase = true)
            } ?: offlineTamilVoices.firstOrNull()
        }
        // Prefer requested locale (e.g. en-IN), then en-IN, then en-GB, then en-US, then any offline English voice
        return offlineEnglishVoices.firstOrNull {
            it.locale.toLanguageTag().equals(requestedTag, ignoreCase = true)
        } ?: offlineEnglishVoices.firstOrNull {
            it.locale.country.equals("IN", ignoreCase = true)
        } ?: offlineEnglishVoices.firstOrNull {
            it.locale.country.equals("GB", ignoreCase = true)
        } ?: offlineEnglishVoices.firstOrNull {
            it.locale.country.equals("US", ignoreCase = true)
        } ?: offlineEnglishVoices.firstOrNull()
    }

    private fun speakOffline(text: String, langTag: String, rate: Float, pitch: Float): Map<String, Any> {
        val engine = tts
        if (!ttsReady || engine == null) {
            return mapOf(
                "ok" to false,
                "reason" to "tts_not_ready",
                "message" to "Offline text-to-speech engine is not ready on this device."
            )
        }
        val trimmed = text.trim()
        if (trimmed.isEmpty()) {
            return mapOf("ok" to false, "reason" to "empty_text")
        }

        val voice = pickBestOfflineVoice(langTag)
        if (voice != null) {
            engine.voice = voice
        } else {
            val locale = if (langTag.lowercase(Locale.ROOT).startsWith("ta")) {
                Locale("ta", "IN")
            } else {
                Locale("en", "IN")
            }
            val avail = engine.isLanguageAvailable(locale)
            if (avail == TextToSpeech.LANG_MISSING_DATA || avail == TextToSpeech.LANG_NOT_SUPPORTED) {
                return mapOf(
                    "ok" to false,
                    "reason" to "missing_offline_voice",
                    "lang" to langTag,
                    "message" to if (langTag.startsWith("ta")) {
                        "Offline Tamil TTS voice is not installed on this device. Text explanation is still available."
                    } else {
                        "Offline English TTS voice is not installed. Please install an offline voice pack in Android TTS settings."
                    }
                )
            }
            engine.language = locale
        }

        activeSpeechRate = rate.coerceIn(0.45f, 1.3f)
        engine.setSpeechRate(activeSpeechRate)
        engine.setPitch(pitch.coerceIn(0.7f, 1.25f))

        val utteranceId = UUID.randomUUID().toString()
        val params = Bundle().apply {
            // Strictly prohibit network synthesis!
            putString(TextToSpeech.Engine.KEY_FEATURE_NETWORK_SYNTHESIS, "false")
            putString(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, utteranceId)
        }
        val status = engine.speak(trimmed, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
        return mapOf(
            "ok" to (status == TextToSpeech.SUCCESS),
            "utteranceId" to utteranceId,
            "voiceName" to (voice?.name ?: "default-local"),
            "locale" to (voice?.locale?.toLanguageTag() ?: langTag),
        )
    }

    private fun isOnDeviceAsrAvailable(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                SpeechRecognizer.isOnDeviceRecognitionAvailable(applicationContext)
            } catch (_: Exception) {
                false
            }
        } else {
            false
        }
    }

    private fun hasAnySpeechRecognizer(): Boolean {
        return try {
            SpeechRecognizer.isRecognitionAvailable(applicationContext)
        } catch (_: Exception) {
            false
        }
    }

    private fun hasMicPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestMicPermission(result: MethodChannel.Result) {
        if (hasMicPermission()) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            micPermissionRequestCode
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == micPermissionRequestCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun startOfflineListening(langTag: String, result: MethodChannel.Result) {
        if (!hasMicPermission()) {
            result.success(
                mapOf(
                    "ok" to false,
                    "reason" to "mic_permission_denied",
                    "message" to "Microphone permission is required for voice practice."
                )
            )
            return
        }

        val onDevice = isOnDeviceAsrAvailable()
        val anyRecognizer = hasAnySpeechRecognizer()
        if (!onDevice && !anyRecognizer) {
            result.success(
                mapOf(
                    "ok" to false,
                    "reason" to "no_asr_engine",
                    "message" to "No offline speech recognition engine was found on this device. You can continue using text practice."
                )
            )
            return
        }

        // Stop TTS so the microphone doesn't pick up our own reply
        tts?.stop()
        stopMediaPlayback()
        stopListeningInternal()

        mainHandler.post {
            try {
                val recognizer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && onDevice) {
                    SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
                } else {
                    SpeechRecognizer.createSpeechRecognizer(this)
                }
                speechRecognizer = recognizer
                recognizer.setRecognitionListener(createRecognitionListener(onDevice))

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(
                        RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                        RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                    )
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, langTag)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, langTag)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
                    // Strictly request offline recognition
                    putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                }

                isListening = true
                recognizer.startListening(intent)
                result.success(
                    mapOf(
                        "ok" to true,
                        "onDevice" to onDevice,
                        "lang" to langTag
                    )
                )
            } catch (e: Exception) {
                isListening = false
                result.success(
                    mapOf(
                        "ok" to false,
                        "reason" to "asr_init_failed",
                        "message" to (e.localizedMessage ?: "Could not start offline speech recognizer.")
                    )
                )
            }
        }
    }

    private fun createRecognitionListener(onDevice: Boolean): RecognitionListener {
        return object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {
                emitEvent(mapOf("type" to "asr_ready", "onDevice" to onDevice))
            }

            override fun onBeginningOfSpeech() {
                emitEvent(mapOf("type" to "asr_beginning"))
            }

            override fun onRmsChanged(rmsdB: Float) {
                val normalized = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f)
                emitEvent(mapOf("type" to "asr_rms", "level" to normalized))
            }

            override fun onBufferReceived(buffer: ByteArray?) {}

            override fun onEndOfSpeech() {
                emitEvent(mapOf("type" to "asr_end"))
            }

            override fun onError(error: Int) {
                isListening = false
                val (code, message) = mapAsrError(error, onDevice)
                emitEvent(
                    mapOf(
                        "type" to "asr_error",
                        "code" to code,
                        "errorInt" to error,
                        "message" to message
                    )
                )
                destroyRecognizerLater()
            }

            override fun onResults(results: Bundle?) {
                isListening = false
                val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull()?.trim() ?: ""
                emitEvent(
                    mapOf(
                        "type" to "asr_final",
                        "text" to best,
                        "alternatives" to (matches?.toList() ?: emptyList<String>()),
                        "onDevice" to onDevice
                    )
                )
                destroyRecognizerLater()
            }

            override fun onPartialResults(partialResults: Bundle?) {
                val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val partial = matches?.firstOrNull()?.trim() ?: ""
                if (partial.isNotEmpty()) {
                    emitEvent(mapOf("type" to "asr_partial", "text" to partial))
                }
            }

            override fun onEvent(eventType: Int, params: Bundle?) {}
        }
    }

    private fun mapAsrError(error: Int, onDevice: Boolean): Pair<String, String> {
        return when (error) {
            SpeechRecognizer.ERROR_NO_MATCH ->
                "no_match" to "Could not catch that clearly. Please speak closer to the mic or try again."
            SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
                "timeout" to "No speech detected. Tap the microphone whenever you are ready—no rush!"
            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
                "permission" to "Microphone permission is needed for voice practice."
            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                "offline_model_missing" to "Offline speech pack is not installed on this device. SpeakBridge never uses internet fallback—please install an offline language pack or use text practice."
            SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED, SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE ->
                "language_missing" to "This offline language pack is missing on your device. Open Offline Language Setup or continue with text input."
            SpeechRecognizer.ERROR_RECOGNIZER_BUSY ->
                "busy" to "Speech engine is busy. Please wait a moment and tap again."
            SpeechRecognizer.ERROR_AUDIO ->
                "audio_error" to "Microphone audio error. Close other apps using the mic and try again."
            else ->
                if (!onDevice) {
                    "offline_unavailable" to "On-device speech recognition is unavailable on this Android version/device. You can use text practice instead."
                } else {
                    "asr_error" to "Offline speech recognition stopped (code $error). Try again or type your reply."
                }
        }
    }

    private fun stopListeningInternal() {
        isListening = false
        mainHandler.post {
            try {
                speechRecognizer?.stopListening()
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
            } catch (_: Exception) {
            }
            speechRecognizer = null
        }
    }

    private fun destroyRecognizerLater() {
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
            } catch (_: Exception) {
            }
            speechRecognizer = null
        }
    }

    // Local private voice recording for Repeat-After-Me self-comparison
    private fun getRecordingsDir(): File {
        val dir = File(filesDir, "recordings")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private fun getRecordingFile(): File = File(getRecordingsDir(), "latest_practice.m4a")

    private fun startLocalRecording(): Map<String, Any> {
        if (!hasMicPermission()) {
            return mapOf("ok" to false, "reason" to "mic_permission_denied")
        }
        stopListeningInternal()
        stopMediaPlayback()
        stopLocalRecording()
        return try {
            val file = getRecordingFile()
            if (file.exists()) file.delete()
            val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            recorder.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setAudioSamplingRate(16000)
                setAudioEncodingBitRate(32000)
                setOutputFile(file.absolutePath)
                prepare()
                start()
            }
            mediaRecorder = recorder
            isRecording = true
            mapOf("ok" to true)
        } catch (e: Exception) {
            isRecording = false
            mapOf("ok" to false, "message" to (e.localizedMessage ?: "Recording failed"))
        }
    }

    private fun stopLocalRecording(): Map<String, Any> {
        val recorder = mediaRecorder
        mediaRecorder = null
        val wasRecording = isRecording
        isRecording = false
        if (recorder != null && wasRecording) {
            try {
                recorder.stop()
            } catch (_: Exception) {
            }
            try {
                recorder.release()
            } catch (_: Exception) {
            }
        }
        val f = getRecordingFile()
        return mapOf(
            "ok" to (f.exists() && f.length() > 0),
            "bytes" to (if (f.exists()) f.length() else 0L)
        )
    }

    private fun playLastLocalRecording(): Map<String, Any> {
        val file = getRecordingFile()
        if (!file.exists() || file.length() == 0L) {
            return mapOf("ok" to false, "reason" to "no_recording")
        }
        tts?.stop()
        stopMediaPlayback()
        return try {
            val player = MediaPlayer().apply {
                setDataSource(file.absolutePath)
                setOnCompletionListener {
                    emitEvent(mapOf("type" to "recording_playback_done"))
                    stopMediaPlayback()
                }
                prepare()
                start()
            }
            mediaPlayer = player
            mapOf("ok" to true)
        } catch (e: Exception) {
            mapOf("ok" to false, "message" to (e.localizedMessage ?: "Playback failed"))
        }
    }

    private fun stopMediaPlayback() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
    }

    private fun deleteAllLocalRecordings(): Long {
        stopMediaPlayback()
        stopLocalRecording()
        var deletedBytes = 0L
        val dir = getRecordingsDir()
        dir.listFiles()?.forEach { f ->
            deletedBytes += f.length()
            f.delete()
        }
        return deletedBytes
    }

    private fun getFolderSizeBytes(dir: File): Long {
        if (!dir.exists()) return 0L
        var total = 0L
        dir.listFiles()?.forEach { f ->
            total += if (f.isDirectory) getFolderSizeBytes(f) else f.length()
        }
        return total
    }

    private fun buildCapabilitiesMap(): Map<String, Any> {
        refreshOfflineVoices()
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memInfo)

        val dbFile = getDatabasePath("speakbridge.db")
        val recBytes = getFolderSizeBytes(getRecordingsDir())

        return mapOf(
            "apiLevel" to Build.VERSION.SDK_INT,
            "androidRelease" to Build.VERSION.RELEASE,
            "isLowRamDevice" to activityManager.isLowRamDevice,
            "totalRamMb" to (memInfo.totalMem / (1024 * 1024)),
            "hasMicPermission" to hasMicPermission(),
            "ttsReady" to ttsReady,
            "hasOfflineEnglishTts" to offlineEnglishVoices.isNotEmpty(),
            "hasOfflineTamilTts" to offlineTamilVoices.isNotEmpty(),
            "englishVoices" to offlineEnglishVoices.map { it.locale.toLanguageTag() }.distinct(),
            "tamilVoices" to offlineTamilVoices.map { it.locale.toLanguageTag() }.distinct(),
            "onDeviceAsrAvailable" to isOnDeviceAsrAvailable(),
            "anyAsrAvailable" to hasAnySpeechRecognizer(),
            "hasInternetPermission" to false,
            "engineType" to "offline_branching_engine",
            "recordingsBytes" to recBytes,
            "databaseBytes" to (if (dbFile.exists()) dbFile.length() else 0L),
            "hasLastRecording" to (getRecordingFile().exists() && getRecordingFile().length() > 0),
        )
    }

    private fun openIntentSafely(intent: Intent) {
        try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (_: Exception) {
            try {
                val fallback = Intent(Settings.ACTION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(fallback)
            } catch (_: Exception) {
            }
        }
    }

    private fun emitEvent(event: Map<String, Any>) {
        mainHandler.post {
            eventSink?.success(event)
        }
    }

    override fun onPause() {
        super.onPause()
        // Release microphone and stop TTS cleanly when app is backgrounded
        stopListeningInternal()
        tts?.stop()
        if (isRecording) stopLocalRecording()
        stopMediaPlayback()
    }

    override fun onDestroy() {
        stopListeningInternal()
        stopMediaPlayback()
        if (isRecording) stopLocalRecording()
        tts?.stop()
        tts?.shutdown()
        tts = null
        database.close()
        super.onDestroy()
    }
}
