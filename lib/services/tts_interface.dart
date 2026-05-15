abstract class TtsService {
  bool get isInitialized;
  Future<void> init();
  Future<void> speak(String text);

  // Notice that we rely on the conditional export to provide 'getTtsService()'
}
