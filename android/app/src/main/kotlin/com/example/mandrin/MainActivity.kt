package com.example.mandrin

import android.os.Bundle
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val channelName = "mandrin/tts"
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingInitResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(this, this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "init" -> handleInit(result)
                    "speak" -> {
                        val text = call.argument<String>("text").orEmpty().trim()
                        val rate = call.argument<Double>("rate") ?: 1.0
                        handleSpeak(text, rate.toFloat(), result)
                    }
                    "stop" -> {
                        tts?.stop()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onInit(status: Int) {
        ttsReady = status == TextToSpeech.SUCCESS && configureMandarinVoice()
        pendingInitResult?.success(ttsReady)
        pendingInitResult = null
    }

    private fun handleInit(result: MethodChannel.Result) {
        if (ttsReady) {
            result.success(true)
            return
        }

        if (pendingInitResult != null) {
            result.success(false)
            return
        }

        pendingInitResult = result
    }

    private fun handleSpeak(text: String, rate: Float, result: MethodChannel.Result) {
        if (text.isBlank()) {
            result.success(false)
            return
        }

        if (!ttsReady) {
            val configured = configureMandarinVoice()
            if (!configured) {
                result.error(
                    "TTS_NOT_READY",
                    "Android TextToSpeech is not ready or Mandarin voice data is not installed.",
                    null
                )
                return
            }
            ttsReady = true
        }

        tts?.stop()
        tts?.setSpeechRate((0.86f * rate).coerceIn(0.45f, 1.0f))
        val utteranceId = "mandrin-${System.currentTimeMillis()}"
        val code = tts?.speak(text, TextToSpeech.QUEUE_FLUSH, Bundle(), utteranceId)
            ?: TextToSpeech.ERROR

        if (code == TextToSpeech.ERROR) {
            result.error("TTS_SPEAK_FAILED", "Android TextToSpeech failed to speak.", null)
        } else {
            result.success(true)
        }
    }

    private fun configureMandarinVoice(): Boolean {
        val engine = tts ?: return false
        val candidates = listOf(
            Locale.SIMPLIFIED_CHINESE,
            Locale.CHINA,
            Locale.CHINESE,
            Locale.forLanguageTag("zh-CN")
        )

        for (locale in candidates) {
            val availability = engine.setLanguage(locale)
            if (
                availability != TextToSpeech.LANG_MISSING_DATA &&
                availability != TextToSpeech.LANG_NOT_SUPPORTED
            ) {
                engine.setSpeechRate(0.86f)
                engine.setPitch(1.0f)
                return true
            }
        }

        return false
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
