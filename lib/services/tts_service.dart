import 'tts_stub.dart'
    if (dart.library.html) 'tts_web.dart'
    if (dart.library.io) 'tts_native.dart';

abstract class TtsService {
  bool get isInitialized;
  Future<void> init();
  Future<void> speak(String text, {double rate = 1});

  factory TtsService() => getTtsService();
}
