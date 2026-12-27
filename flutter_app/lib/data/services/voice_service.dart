import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  VoiceService() : _tts = FlutterTts(), _stt = SpeechToText();

  final FlutterTts _tts;
  final SpeechToText _stt;
  bool _ttsInitialized = false;
  bool _sttInitialized = false;

  bool get isListening => _stt.isListening;

  Future<void> _ensureTts() async {
    if (_ttsInitialized) return;
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(1.0);
    _ttsInitialized = true;
  }

  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      await _ensureTts();
      await _tts.stop();
      await _tts.speak(trimmed);
    } catch (_) {
      // Ignore TTS errors on devices without a speech engine.
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore stop errors.
    }
  }

  Future<bool> startListening({
    required void Function(String recognizedText) onResult,
    required void Function() onDone,
  }) async {
    try {
      if (!_sttInitialized) {
        _sttInitialized = await _stt.initialize(
          onStatus: (status) {
            if (status == 'done' || status == 'notListening') {
              onDone();
            }
          },
          onError: (_) => onDone(),
        );
      }
      if (!_sttInitialized) return false;

      await _stt.listen(
        onResult: (result) {
          onResult(result.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          cancelOnError: true,
          partialResults: true,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _stt.stop();
    } catch (_) {
      // Ignore stop errors.
    }
  }

  Future<void> dispose() async {
    await stopSpeaking();
    await stopListening();
  }
}
