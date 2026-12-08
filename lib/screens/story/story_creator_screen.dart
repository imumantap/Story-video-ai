import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../services/database_service.dart';
import '../../services/story_generator_service.dart';
import '../../utils/app_theme.dart';
import '../character/character_studio_screen.dart';
import '../storyboard/storyboard_screen.dart';

class StoryCreatorScreen extends StatefulWidget {
  final Project? project;
  const StoryCreatorScreen({super.key, this.project});

  @override
  State<StoryCreatorScreen> createState() => _StoryCreatorScreenState();
}

class _StoryCreatorScreenState extends State<StoryCreatorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _genre;
  late final TextEditingController _theme;
  String _language = 'id';
  int _duration = 10;
  bool _saving = false;
  bool _generating = false;
  Project? _project;
  String _storyText = '';

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _title = TextEditingController(text: _project?.title ?? '');
    _genre = TextEditingController(text: _project?.genre ?? '');
    _theme = TextEditingController(text: _project?.theme ?? '');
    _language = _project?.language ?? 'id';
    _duration = _project?.durationMinutes ?? 10;
    _storyText = _project?.storyText ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _genre.dispose();
    _theme.dispose();
    super.dispose();
  }

  Future<void> _saveProject() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<ProjectProvider>();
    try {
      if (_project == null) {
        _project = await provider.createProject(
          title: _title.text,
          genre: _genre.text,
          theme: _theme.text,
          language: _language,
          durationMinutes: _duration,
        );
      } else {
        final updated = _project!.copyWith(
          title: _title.text.trim(),
          genre: _genre.text.trim(),
          theme: _theme.text.trim(),
          language: _language,
          durationMinutes: _duration,
          storyText: _storyText.isEmpty ? null : _storyText,
        );
        await provider.updateProject(updated);
        _project = updated;
      }
      if (_storyText.isNotEmpty && _project != null) {
        await provider.updateProject(_project!.copyWith(storyText: _storyText));
        _project = _project!.copyWith(storyText: _storyText);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Proyek disimpan.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _generateStory() async {
    if (!_formKey.currentState!.validate()) return;
    await _saveProject();
    if (_project == null) return;
    setState(() => _generating = true);
    try {
      final chars = await DatabaseService.instance.getCharacters(_project!.id);
      final story = StoryGeneratorService.generateStory(
        title: _title.text,
        genre: _genre.text,
        theme: _theme.text,
        language: _language,
        durationMinutes: _duration,
        characters: chars,
      );
      // also build shots
      final shots = StoryGeneratorService.buildShots(
        projectId: _project!.id,
        story: story,
        durationMinutes: _duration,
        characters: chars,
      );
      await DatabaseService.instance.replaceShots(_project!.id, shots);
      final updated = _project!.copyWith(storyText: story, status: 'storyboard');
      await context.read<ProjectProvider>().updateProject(updated);
      setState(() {
        _storyText = story;
        _project = updated;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cerita dibuat (${shots.length} shot). Lanjut ke Storyboard.')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _openCharacters() async {
    await _saveProject();
    if (_project == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CharacterStudioScreen(project: _project!)));
  }

  void _openStoryboard() async {
    await _saveProject();
    if (_project == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => StoryboardScreen(project: _project!)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_project == null ? 'Proyek Baru' : 'Story Creator'),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _saveProject,
            icon: _saving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined, color: AppColors.purple),
            label: const Text('Simpan', style: TextStyle(color: AppColors.purple)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('Detail Proyek'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Judul', hintText: 'Contoh: Legenda Cahaya Senja'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _genre,
                    decoration: const InputDecoration(labelText: 'Genre', hintText: 'Fantasi, petualangan, drama, misteri...'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _theme,
                    decoration: const InputDecoration(labelText: 'Tema', hintText: 'Persahabatan, keberanian, keluarga...'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _language,
                          decoration: const InputDecoration(labelText: 'Bahasa'),
                          items: const [
                            DropdownMenuItem(value: 'id', child: Text('Indonesia')),
                            DropdownMenuItem(value: 'en', child: Text('English')),
                          ],
                          onChanged: (v) => setState(() => _language = v ?? 'id'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _duration,
                          decoration: const InputDecoration(labelText: 'Durasi target'),
                          items: const [10, 11, 12, 13, 14, 15]
                              .map((m) => DropdownMenuItem(value: m, child: Text('$m menit')))
                              .toList(),
                          onChanged: (v) => setState(() => _duration = v ?? 10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openCharacters,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Karakter'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openStoryboard,
                    icon: const Icon(Icons.view_timeline_outlined),
                    label: const Text('Storyboard'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _generating ? null : _generateStory,
                icon: _generating
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.auto_awesome),
                label: Text(_generating ? 'Membuat cerita...' : 'Generate Cerita + Storyboard'),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Generator lokal (gratis). Cerita dibagi menjadi narasi per shot dengan dialog. '
              'Provider AI eksternal bisa ditambahkan nanti (opsional).',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 16),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: _SectionLabel('Cerita / Narasi')),
                      if (_storyText.isNotEmpty)
                        Text('${_storyText.split(RegExp(r"\s+")).length} kata',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_storyText.isEmpty)
                    const Text('Belum ada cerita. Isi detail lalu tekan "Generate Cerita + Storyboard".',
                        style: TextStyle(color: AppColors.textMuted, height: 1.5))
                  else
                    SelectableText(_storyText,
                        style: const TextStyle(color: AppColors.text, height: 1.6, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 15));
  }
}
