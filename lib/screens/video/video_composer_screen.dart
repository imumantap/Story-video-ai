import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/project.dart';
import '../../models/scene_shot.dart';
import '../../services/database_service.dart';
import '../../services/render_service.dart';
import '../../services/tts_service.dart';
import '../../utils/app_theme.dart';
import '../../providers/project_provider.dart';

class VideoComposerScreen extends StatefulWidget {
  final Project project;
  const VideoComposerScreen({super.key, required this.project});

  @override
  State<VideoComposerScreen> createState() => _VideoComposerScreenState();
}

class _VideoComposerScreenState extends State<VideoComposerScreen> {
  final _db = DatabaseService.instance;
  final _tts = TtsService();
  final _renderer = RenderService();

  List<SceneShot> _shots = [];
  bool _loading = true;
  bool _busy = false;
  double _progress = 0;
  String _status = 'Siap.';
  String? _outputPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final shots = await _db.getShots(widget.project.id);
    final p = await _db.getProject(widget.project.id);
    if (mounted) {
      setState(() {
        _shots = shots;
        _outputPath = p?.outputPath;
        _loading = false;
      });
    }
  }

  Future<void> _generateAllTts() async {
    if (_shots.isEmpty) return;
    setState(() { _busy = true; _status = 'Menyiapkan TTS...'; _progress = 0; });
    try {
      await _tts.init(language: widget.project.language);
      for (var i = 0; i < _shots.length; i++) {
        final s = _shots[i];
        setState(() {
          _status = 'TTS shot ${s.shotNumber}/${_shots.length}...';
          _progress = i / _shots.length;
        });
        final text = (s.narration.isNotEmpty ? s.narration : s.subtitle).trim();
        if (text.isEmpty) continue;
        try {
          final path = await _tts.synthesizeToFile(
            text: text,
            projectId: widget.project.id,
            shotNumber: s.shotNumber,
          );
          final updated = s.copyWith(audioPath: path, status: s.imagePath != null ? 'done' : 'audio_ready');
          await _db.upsertShot(updated);
          _shots[i] = updated;
        } catch (e) {
          // Continue with next shot; mark status message
          setState(() { _status = 'TTS shot ${s.shotNumber} gagal: $e'; });
        }
      }
      setState(() { _status = 'TTS selesai.'; _progress = 1; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _render() async {
    if (_shots.isEmpty) return;
    setState(() { _busy = true; _status = 'Mulai render...'; _progress = 0; });
    try {
      // ensure TTS for shots that have no audio
      await _tts.init(language: widget.project.language);
      for (var i = 0; i < _shots.length; i++) {
        final s = _shots[i];
        final hasAudio = s.audioPath != null && File(s.audioPath!).existsSync();
        final text = (s.narration.isNotEmpty ? s.narration : s.subtitle).trim();
        if (!hasAudio && text.isNotEmpty) {
          setState(() { _status = 'TTS shot ${s.shotNumber}/${_shots.length}...'; _progress = (i / _shots.length) * 0.3; });
          try {
            final path = await _tts.synthesizeToFile(text: text, projectId: widget.project.id, shotNumber: s.shotNumber);
            final updated = s.copyWith(audioPath: path);
            await _db.upsertShot(updated);
            _shots[i] = updated;
          } catch (_) {
            // continue without audio for this shot
          }
        }
      }

      final out = await _renderer.renderProject(
        projectId: widget.project.id,
        title: widget.project.title,
        shots: _shots,
        onProgress: (p) {
          if (!mounted) return;
          setState(() {
            _progress = 0.3 + (p.percent * 0.7);
            _status = p.message;
          });
        },
      );

      final proj = await _db.getProject(widget.project.id);
      if (proj != null) {
        await context.read<ProjectProvider>().updateProject(proj.copyWith(status: 'done', outputPath: out));
      }
      setState(() { _outputPath = out; _status = 'Render selesai.'; _progress = 1; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Video tersimpan: $out')));
      }
    } catch (e) {
      setState(() { _status = 'Gagal: $e'; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Render gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final readyImages = _shots.where((s) => s.imagePath != null && File(s.imagePath!).existsSync()).length;
    final readyAudio = _shots.where((s) => s.audioPath != null && File(s.audioPath!).existsSync()).length;
    final totalDur = _shots.fold<int>(0, (a, s) => a + s.durationSeconds);

    return Scaffold(
      appBar: AppBar(title: const Text('Render Video')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ringkasan Proyek', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      _row('Judul', widget.project.title),
                      _row('Durasi target', '${widget.project.durationMinutes} menit'),
                      _row('Total shot', '${_shots.length}'),
                      _row('Total durasi shot', _fmtDur(totalDur)),
                      _row('Shot dengan gambar', '$readyImages / ${_shots.length}'),
                      _row('Shot dengan audio', '$readyAudio / ${_shots.length}'),
                      const SizedBox(height: 8),
                      const Text(
                        'Free-first: shot tanpa gambar akan memakai background gelap. Shot tanpa audio akan dibuat TTS lokal saat render.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Proses', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: _busy ? (_progress == 0 ? null : _progress) : _progress, backgroundColor: AppColors.border, color: AppColors.purple),
                      const SizedBox(height: 10),
                      Text(_status, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _generateAllTts,
                        icon: const Icon(Icons.record_voice_over_outlined),
                        label: const Text('Generate TTS'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _busy || _shots.isEmpty ? null : _render,
                        icon: const Icon(Icons.movie_creation_outlined),
                        label: const Text('Render MP4'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_outputPath != null)
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Output', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(_outputPath!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        const SizedBox(height: 6),
                        Text(File(_outputPath!).existsSync() ? 'File tersedia.' : 'File belum ditemukan.',
                            style: TextStyle(color: File(_outputPath!).existsSync() ? AppColors.success : AppColors.danger, fontSize: 12)),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                const Text(
                  'Catatan: Render memakai FFmpeg (libx264 + aac). Kecepatan tergantung perangkat. '
                  'Jika gagal, pastikan gambar/audio shot valid dan ruang penyimpanan cukup.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.5),
                ),
              ],
            ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: child,
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text(k, style: const TextStyle(color: AppColors.textMuted, fontSize: 13))),
          Text(v, style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _fmtDur(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m}m ${s}s';
  }
}
