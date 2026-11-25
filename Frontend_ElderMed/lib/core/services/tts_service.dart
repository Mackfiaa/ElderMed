import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Resilient Indonesian Text-to-Speech (TTS) service for elderly accessibility.
/// Per PRD F3: TTS failure must NEVER crash or block readable medicine text.
class TtsService {
  TtsService() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  Future<void> _ensureInitialized({
    VoidCallback? onComplete,
    ValueChanged<String>? onError,
  }) async {
    if (_initialized) return;
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.45); // Calm, clear pace for elderly listeners
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        onComplete?.call();
      });
      _tts.setCancelHandler(() {
        onComplete?.call();
      });
      _tts.setErrorHandler((msg) {
        onError?.call(msg.toString());
        onComplete?.call();
      });
      _initialized = true;
    } catch (e) {
      debugPrint('ElderMed TTS init fallback: $e');
    }
  }

  /// Returns `true` if speech playback started successfully, `false` on graceful fallback.
  Future<bool> speak(
    String text, {
    VoidCallback? onComplete,
    ValueChanged<String>? onError,
  }) async {
    try {
      await _ensureInitialized(onComplete: onComplete, onError: onError);
      await _tts.stop();
      final result = await _tts.speak(text);
      return result == 1 || result == true;
    } catch (e) {
      debugPrint('ElderMed TTS speak fallback: $e');
      onError?.call(
        'Suara TTS tidak tersedia pada perangkat ini. Seluruh informasi obat tetap dapat dibaca di layar.',
      );
      onComplete?.call();
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore stop errors on unsupported platforms/tests.
    }
  }
}
