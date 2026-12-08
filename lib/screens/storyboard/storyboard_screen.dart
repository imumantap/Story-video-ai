import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/project.dart';
import '../../models/scene_shot.dart';
import '../../services/database_service.dart';
import '../../services/story_generator_service.dart';
import '../../utils/app_theme.dart';
import '../video/video_composer_screen.dart';

class StoryboardScreen extends StatefulWidget {
  final Project project;
  const StoryboardScreen({super.key, required this.project});

  @override
  State<StoryboardScreen> createState() => _StoryboardScreenState();
}

class _StoryboardScreenState extends State<StoryboardScreen> {
  final _db = DatabaseService.instance;
  List<SceneShot> _shots = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _db.getShots(widget.project.id);
    if (mounted) setState(() { _shots = data; _loading = false; });
  }

  Future<void> _regenerate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Buat ulang storyboard?'),
        content: const Text('Shot yang ada akan diganti dari cerita proyek saat ini. Gambar/audio shot lama bisa tidak sinkron.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buat Ulang')),
        ],
      ),
    );
    if (confirmed != true) return;
    final p = await _db.getProject(widget.project.id) ?? widget.project;
    final chars = await _db.getCharacters(widget.project.id);
    if ((p.storyText ?? '').trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cerita belum ada. Generate cerita dulu di Story Creator.')));
      return;
    }
    final shots = StoryGeneratorService.buildShots(
      projectId: p.id,
      story: p.storyText!,
      durationMinutes: p.durationMinutes,
      characters: chars,
    );
    await _db.replaceShots(p.id, shots);
    await _load();
  }

  Future<void> _pickImage(SceneShot shot) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;
    final updated = shot.copyWith(imagePath: x.path, status: 'image_ready');
    await _db.upsertShot(updated);
    await _load();
  }

  Future<void> _editShot(SceneShot shot) async {
    final narration = TextEditingController(text: shot.narration);
    final dialogue = TextEditingController(text: shot.dialogue);
    final location = TextEditingController(text: shot.location);
    final prompt = TextEditingController(text: shot.imagePrompt);
    final subtitle = TextEditingController(text: shot.subtitle);
    String movement = shot.cameraMovement;
    String effect = shot.visualEffect;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setS) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Edit Shot #${shot.shotNumber}', style: const TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _ta(narration, 'Narasi'),
                  _ta(dialogue, 'Dialog'),
                  _ta(location, 'Lokasi'),
                  _ta(prompt, 'Prompt gambar 3D'),
                  _ta(subtitle, 'Subtitle'),
                  DropdownButtonFormField<String>(
                    value: movement,
                    decoration: const InputDecoration(labelText: 'Gerakan kamera'),
                    items: const [
                      DropdownMenuItem(value: 'slow_zoom_in', child: Text('Slow zoom in')),
                      DropdownMenuItem(value: 'slow_zoom_out', child: Text('Slow zoom out')),
                      DropdownMenuItem(value: 'pan_left', child: Text('Pan kiri')),
                      DropdownMenuItem(value: 'pan_right', child: Text('Pan kanan')),
                      DropdownMenuItem(value: 'static', child: Text('Static')),
                    ],
                    onChanged: (v) => setS(() => movement = v ?? movement),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: effect,
                    decoration: const InputDecoration(labelText: 'Efek visual'),
                    items: const [
                      DropdownMenuItem(value: 'none', child: Text('Tanpa efek')),
                      DropdownMenuItem(value: 'light', child: Text('Cahaya')),
                      DropdownMenuItem(value: 'fog', child: Text('Kabut')),
                      DropdownMenuItem(value: 'rain', child: Text('Hujan')),
                    ],
                    onChanged: (v) => setS(() => effect = v ?? effect),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan Shot'))),
                ],
              ),
            ),
          );
        });
      },
    );
    if (ok != true) return;
    final updated = shot.copyWith(
      narration: narration.text.trim(),
      dialogue: dialogue.text.trim(),
      location: location.text.trim(),
      imagePrompt: prompt.text.trim(),
      subtitle: subtitle.text.trim(),
      cameraMovement: movement,
      visualEffect: effect,
    );
    await _db.upsertShot(updated);
    await _load();
  }

  Widget _ta(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(controller: c, maxLines: 3, decoration: InputDecoration(labelText: label)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalDur = _shots.fold<int>(0, (a, s) => a + s.durationSeconds);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Storyboard'),
        actions: [
          IconButton(onPressed: _regenerate, icon: const Icon(Icons.refresh), tooltip: 'Buat ulang dari cerita'),
        ],
      ),
      floatingActionButton: _shots.isEmpty ? null : FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VideoComposerScreen(project: widget.project))),
        backgroundColor: AppColors.purple,
        icon: const Icon(Icons.movie_creation_outlined),
        label: const Text('Render Video'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _shots.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.view_timeline_outlined, size: 56, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        const Text('Belum ada shot.\nGenerate cerita di Story Creator dulu.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, height: 1.5)),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(onPressed: _regenerate, icon: const Icon(Icons.refresh), label: const Text('Coba muat dari cerita')),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                      child: Text('${_shots.length} shot • Total ${_fmtDur(totalDur)} • Target ${widget.project.durationMinutes} menit',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: _shots.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _shotCard(_shots[i]),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _shotCard(SceneShot s) {
    final hasImage = s.imagePath != null && File(s.imagePath!).existsSync();
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: AspectRatio(aspectRatio: 16/9, child: Image.file(File(s.imagePath!), fit: BoxFit.cover)),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _badge('Shot ${s.shotNumber}'),
                    const SizedBox(width: 8),
                    _badge('${s.durationSeconds}s'),
                    const SizedBox(width: 8),
                    _badge(s.cameraMovement.replaceAll('_', ' ')),
                    const Spacer(),
                    if (s.audioPath != null) const Icon(Icons.graphic_eq, size: 16, color: AppColors.success),
                  ],
                ),
                const SizedBox(height: 8),
                Text(s.narration, maxLines: 3, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.text, fontSize: 13, height: 1.4)),
                if (s.dialogue.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(s.dialogue, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.purple, fontSize: 12, fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 6),
                Text('${s.location} • efek: ${s.visualEffect}', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    OutlinedButton.icon(onPressed: () => _pickImage(s), icon: const Icon(Icons.image_outlined, size: 18), label: Text(hasImage ? 'Ganti Gambar' : 'Impor Gambar')),
                    const SizedBox(width: 8),
                    TextButton.icon(onPressed: () => _editShot(s), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Edit')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppColors.purpleSoft, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: const TextStyle(color: AppColors.purple, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  String _fmtDur(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m}m ${s}s';
  }
}
