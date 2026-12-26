part of '../main.dart';

class Dictator {
  final sp = SpeechToText();
  bool loop = false, ready = false;
  String loc = 'ar_EG', partial = '', err = '', _last = '';
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  void Function(String)? onText;
  void Function()? onChange;

  void _deliver(String raw) {
    final t = fixAr(raw.trim());
    if (t.isEmpty) return;
    final now = DateTime.now();
    if (t == _last && now.difference(_lastAt).inSeconds < 3) return;
    _last = t;
    _lastAt = now;
    onText?.call(t);
  }

  void _flush() {
    final p = partial;
    partial = '';
    if (p.trim().isNotEmpty) _deliver(p);
  }

  Future<bool> start(void Function(String) cb, {bool continuous = false, void Function()? changed}) async {
    onText = cb;
    onChange = changed;
    err = '';
    partial = '';
    if (!ready) {
      ready = await sp.initialize(
        onError: (e) {
          final m = voiceErr(e.errorMsg);
          if (m.isNotEmpty) err = m;
          _flush();
          if (loop && (e.errorMsg == 'error_no_match' || e.errorMsg == 'error_speech_timeout')) {
            Future.delayed(const Duration(milliseconds: 120), () { if (loop) _go(); });
          }
          onChange?.call();
        },
        onStatus: (s) {
          if (s == 'notListening') _flush();
          if (s.startsWith('done')) _flush();
          if (s.startsWith('done') && loop) {
            Future.delayed(const Duration(milliseconds: 120), () { if (loop) _go(); });
          } else if (s.startsWith('done')) {
            onChange?.call();
          }
        },
      );
      if (!ready) { err = voiceErr('init'); return false; }
      try {
        final ids = (await sp.locales()).map((e) => e.localeId).toList();
        final ar = ids.where((e) => e.toLowerCase().startsWith('ar')).toList();
        if (ar.isNotEmpty) loc = ar.contains('ar_EG') ? 'ar_EG' : (ar.contains('ar-EG') ? 'ar-EG' : ar.first);
      } catch (_) {}
    }
    loop = continuous;
    _go();
    onChange?.call();
    return true;
  }

  void _go() {
    if (sp.isListening) return;
    sp.listen(
      localeId: loc,
      listenFor: const Duration(seconds: 90),
      pauseFor: const Duration(seconds: 5),
      listenOptions: SpeechListenOptions(listenMode: ListenMode.dictation, partialResults: true, cancelOnError: false),
      onResult: (r) {
        if (r.finalResult) {
          partial = '';
          _deliver(r.recognizedWords);
        } else {
          partial = r.recognizedWords;
        }
        onChange?.call();
      },
    );
  }

  Future<void> stop() async {
    loop = false;
    _flush();
    await sp.stop();
    onChange?.call();
  }

  bool get active => loop || sp.isListening;
}
