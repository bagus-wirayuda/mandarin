import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'tts_service.dart';

class TtsNative implements TtsService {
  static const MethodChannel _channel = MethodChannel('mandrin/tts');

  bool _isInitialized = false;

  @override
  bool get isInitialized => _isInitialized;

  @override
  Future<void> init() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      developer.log(
        'Native TTS is only implemented for Android.',
        name: 'TtsNative',
      );
      return;
    }

    try {
      _isInitialized = await _channel.invokeMethod<bool>('init') ?? false;
      if (!_isInitialized) {
        developer.log(
          'Android TextToSpeech is unavailable or Mandarin is not installed.',
          name: 'TtsNative',
        );
      }
    } on PlatformException catch (e, stackTrace) {
      developer.log(
        'Failed to initialize Android TextToSpeech',
        name: 'TtsNative',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> speak(String text, {double rate = 1}) async {
    final value = text.trim();
    if (value.isEmpty || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      if (!_isInitialized) {
        await init();
      }

      if (!_isInitialized) {
        return;
      }

      await _channel.invokeMethod<bool>('speak', <String, Object>{
        'text': value,
        'rate': rate,
      });
    } on PlatformException catch (e, stackTrace) {
      developer.log(
        'Failed to speak with Android TextToSpeech',
        name: 'TtsNative',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}

TtsService getTtsService() => TtsNative();
