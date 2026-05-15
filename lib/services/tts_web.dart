// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:html' as html;

import 'tts_service.dart';

class TtsWeb implements TtsService {
  bool _isInitialized = false;

  @override
  bool get isInitialized => _isInitialized;

  @override
  Future<void> init() async {
    final synthesis = html.window.speechSynthesis;
    _isInitialized = synthesis != null;

    if (!_isInitialized) {
      developer.log('Browser does not support Web Speech API.', name: 'TtsWeb');
      return;
    }

    await _warmUpVoices();
  }

  @override
  Future<void> speak(String text, {double rate = 1}) async {
    final value = text.trim();
    final synthesis = html.window.speechSynthesis;
    if (value.isEmpty || synthesis == null) {
      return;
    }

    if (!_isInitialized) {
      await init();
    }

    synthesis.cancel();

    final utterance = html.SpeechSynthesisUtterance(value)
      ..lang = 'zh-CN'
      ..rate = _normalizeRate(rate)
      ..pitch = 1.0
      ..volume = 1.0;

    final voice = _findMandarinVoice(synthesis.getVoices());
    if (voice != null) {
      utterance.voice = voice;
      utterance.lang = voice.lang;
    }

    synthesis.speak(utterance);
  }

  double _normalizeRate(double rate) {
    return (0.82 * rate).clamp(0.45, 1.0).toDouble();
  }

  html.SpeechSynthesisVoice? _findMandarinVoice(
    List<html.SpeechSynthesisVoice> voices,
  ) {
    final preferred = voices.where((voice) {
      final lang = (voice.lang ?? '').toLowerCase();
      final name = (voice.name ?? '').toLowerCase();
      return lang.startsWith('zh') ||
          name.contains('chinese') ||
          name.contains('mandarin');
    }).toList();

    if (preferred.isEmpty) {
      return null;
    }

    preferred.sort((a, b) {
      int score(html.SpeechSynthesisVoice voice) {
        final lang = (voice.lang ?? '').toLowerCase();
        final name = (voice.name ?? '').toLowerCase();
        if (lang == 'zh-cn' || name.contains('xiaoxiao')) return 0;
        if (lang.startsWith('zh-cn')) return 1;
        if (lang.startsWith('zh')) return 2;
        return 3;
      }

      return score(a).compareTo(score(b));
    });

    return preferred.first;
  }

  Future<void> _warmUpVoices() async {
    final synthesis = html.window.speechSynthesis;
    if (synthesis == null || synthesis.getVoices().isNotEmpty) {
      return;
    }

    final completer = Completer<void>();
    late final html.EventListener listener;
    listener = (_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
      synthesis.removeEventListener('voiceschanged', listener);
    };

    synthesis.addEventListener('voiceschanged', listener);

    await completer.future.timeout(
      const Duration(milliseconds: 800),
      onTimeout: () {
        synthesis.removeEventListener('voiceschanged', listener);
      },
    );
  }
}

TtsService getTtsService() => TtsWeb();
