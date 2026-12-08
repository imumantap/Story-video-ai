import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Free local TTS using Android's built-in Text-to-Speech engine.
/// No paid API required.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> init({String language = 'id-ID'}) async {
    if (_initialized) return;
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(language);
    await _tts.setSpeechRate(0.45); // calm narration
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _initialized = true;
  }

  Future<List<dynamic>> getVoices() async {
    try {
      final voices = await _tts.getVoices;
      return (voices as List?) ?? [];
    } catch (_) {
      return [];
    }
  }

  Future<void> setVoice(Map<String, String> voice) async {
    await _tts.setVoice(voice);
  }

  Future<void> setSpeechRate(double rate) async {
    await _tts.setSpeechRate(rate.clamp(0.2, 0.8));
  }

  Future<void> setLanguage(String language) async {
    final lang = language.toLowerCase().startsWith('id') ? 'id-ID' : 'en-US';
    await _tts.setLanguage(lang);
  }

  /// Synthesize narration to a WAV file. Returns the file path.
  /// Note: flutter_tts behavior varies by Android device/engine; this is best-effort.
  Future<String> synthesizeToFile({
    required String text,
    required String projectId,
    required int shotNumber,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final outDir = Directory(p.join(dir.path, 'storyto_video_ai', projectId, 'audio'));
    if (!await outDir.exists()) await outDir.create(recursive: true);
    final fileName = 'shot_${shotNumber.toString().padLeft(3, '0')}.wav';
    final filePath = p.join(outDir.path, fileName);

    // Try full path first (works on some engines/devices).
    try {
      await _tts.synthesizeToFile(text, filePath);
      final f = File(filePath);
      if (await f.exists() && await f.length() > 0) return filePath;
    } catch (_) {}

    // Fallback: some engines only accept a file name and save to their own dir.
    try {
      await _tts.synthesizeToFile(text, fileName);
      final f = File(filePath);
      if (await f.exists() && await f.length() > 0) return filePath;
    } catch (_) {}

    // Return expected path; caller will verify existence before render.
    return filePath;
  }

  Future<void> stop() => _tts.stop();
}
