import 'dart:async';
import 'dart:ui' show TextDirection;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'settings.dart';

/// Text-to-speech and speech-to-text (Android system engines, free).
class Voice {
  Voice._();
  static final Voice i = Voice._();
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _ttsReady = false;
  bool _sttReady = false;
  String lastSpoken = '';
  bool listening = false;

  Future<void> _initTts() async {
    if (_ttsReady) return;
    await _tts.awaitSpeakCompletion(true);
    _ttsReady = true;
  }

  Future<void> _apply() async {
    final s = Settings.i;
    await _tts.setLanguage(s.ar ? 'ar' : 'en-US');
    await _tts.setSpeechRate(s.rate);
    await _tts.setVolume(s.volume);
    await _tts.setPitch(s.pitch);
  }

  /// Speak [text]. Interrupts earlier speech by default.
  Future<void> speak(String text, {bool interrupt = true, bool remember = true}) async {
    if (text.trim().isEmpty) return;
    if (remember) lastSpoken = text;
    if (!Settings.i.speakByApp) {
      SemanticsService.announce(text, Settings.i.ar ? TextDirection.rtl : TextDirection.ltr);
      return;
    }
    try {
      await _initTts();
      if (interrupt) await _tts.stop();
      await _apply();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> repeat() => speak(lastSpoken.isEmpty ? tr('مفيش حاجة أكررها.', 'Nothing to repeat yet.') : lastSpoken, remember: false);

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void haptic() {
    if (Settings.i.haptics) HapticFeedback.mediumImpact();
  }

  Future<bool> _initStt() async {
    if (_sttReady) return true;
    try {
      _sttReady = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
    } catch (_) {
      _sttReady = false;
    }
    return _sttReady;
  }

  Future<String> _locale() async {
    try {
      final locs = await _stt.locales();
      final ids = locs.map((l) => l.localeId).toList();
      if (Settings.i.ar) {
        for (final want in ['ar_EG', 'ar-EG', 'ar_SA', 'ar-SA']) {
          if (ids.contains(want)) return want;
        }
        final any = ids.where((e) => e.toLowerCase().startsWith('ar')).toList();
        if (any.isNotEmpty) return any.first;
        return 'ar_EG';
      }
      for (final want in ['en_US', 'en-US', 'en_GB']) {
        if (ids.contains(want)) return want;
      }
    } catch (_) {}
    return Settings.i.ar ? 'ar_EG' : 'en_US';
  }

  /// Listen once. Returns the final recognised text, or null when nothing was heard / not available.
  Future<String?> listenOnce({Duration max = const Duration(seconds: 12), void Function(String partial)? onPartial}) async {
    if (!await _initStt()) {
      await speak(tr('التعرف على الصوت غير متاح. اسمح بالميكروفون أو ثبّت خدمة Google للكلام.', 'Speech recognition is not available. Allow the microphone or install the Google speech service.'));
      return null;
    }
    await stop();
    final done = Completer<String?>();
    String last = '';
    listening = true;
    haptic();
    await _stt.listen(
      localeId: await _locale(),
      listenFor: max,
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        last = r.recognizedWords;
        onPartial?.call(last);
        if (r.finalResult && !done.isCompleted) done.complete(last);
      },
    );
    Timer(max + const Duration(seconds: 2), () {
      if (!done.isCompleted) done.complete(last.isEmpty ? null : last);
    });
    final res = await done.future;
    listening = false;
    try {
      await _stt.stop();
    } catch (_) {}
    return (res == null || res.trim().isEmpty) ? null : res;
  }

  Future<void> cancelListen() async {
    listening = false;
    try {
      await _stt.cancel();
    } catch (_) {}
  }
}
