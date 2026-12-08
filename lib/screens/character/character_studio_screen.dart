import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../models/character.dart';
import '../../models/project.dart';
import '../../services/database_service.dart';
import '../../utils/app_theme.dart';

class CharacterStudioScreen extends StatefulWidget {
  final Project project;
  const CharacterStudioScreen({super.key, required this.project});

  @override
  State<CharacterStudioScreen> createState() => _CharacterStudioScreenState();
}

class _CharacterStudioScreenState extends State<CharacterStudioScreen> {
  final _db = DatabaseService.instance;
  final _uuid = const Uuid();
  List<CharacterProfile> _chars = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _db.getCharacters(widget.project.id);
    if (mounted) setState(() { _chars = data; _loading = false; });
  }

  Future<void> _edit([CharacterProfile? existing]) async {
    final result = await showModalBottomSheet<CharacterProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CharacterForm(projectId: widget.project.id, existing: existing),
    );
    if (result == null) return;
    await _db.upsertCharacter(result);
    await _load();
  }

  Future<void> _delete(CharacterProfile c) async {
    await _db.deleteCharacter(c.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Character Studio')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: AppColors.purple,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _chars.isEmpty
              ? const Center(child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Belum ada karakter.\nTambahkan karakter agar konsisten di semua shot.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, height: 1.5)),
                ))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _chars.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final c = _chars[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _avatar(c),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(
                                  c.appearanceSummary.isEmpty ? 'Belum ada detail penampilan' : c.appearanceSummary,
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                                ),
                                if (c.referenceImagePath != null) ...[
                                  const SizedBox(height: 6),
                                  const Text('Referensi gambar: ada', style: TextStyle(color: AppColors.success, fontSize: 11)),
                                ],
                              ],
                            ),
                          ),
                          IconButton(onPressed: () => _edit(c), icon: const Icon(Icons.edit_outlined, color: AppColors.purple)),
                          IconButton(onPressed: () => _delete(c), icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _avatar(CharacterProfile c) {
    final path = c.referenceImagePath;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.purpleSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        image: (path != null && File(path).existsSync())
            ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
            : null,
      ),
      child: (path != null && File(path).existsSync())
          ? null
          : const Icon(Icons.person, color: AppColors.purple),
    );
  }
}

class _CharacterForm extends StatefulWidget {
  final String projectId;
  final CharacterProfile? existing;
  const _CharacterForm({required this.projectId, this.existing});

  @override
  State<_CharacterForm> createState() => _CharacterFormState();
}

class _CharacterFormState extends State<_CharacterForm> {
  final _uuid = const Uuid();
  late final TextEditingController _name;
  late final TextEditingController _gender;
  late final TextEditingController _age;
  late final TextEditingController _face;
  late final TextEditingController _hair;
  late final TextEditingController _outfit;
  late final TextEditingController _traits;
  late final TextEditingController _voice;
  String? _refPath;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _name = TextEditingController(text: c?.name ?? '');
    _gender = TextEditingController(text: c?.gender ?? '');
    _age = TextEditingController(text: c?.age ?? '');
    _face = TextEditingController(text: c?.face ?? '');
    _hair = TextEditingController(text: c?.hair ?? '');
    _outfit = TextEditingController(text: c?.outfit ?? '');
    _traits = TextEditingController(text: c?.traits ?? '');
    _voice = TextEditingController(text: c?.voiceStyle ?? '');
    _refPath = c?.referenceImagePath;
  }

  @override
  void dispose() {
    for (final c in [_name, _gender, _age, _face, _hair, _outfit, _traits, _voice]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x != null) setState(() => _refPath = x.path);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final c = CharacterProfile(
      id: widget.existing?.id ?? _uuid.v4(),
      projectId: widget.projectId,
      name: name,
      gender: _gender.text.trim(),
      age: _age.text.trim(),
      face: _face.text.trim(),
      hair: _hair.text.trim(),
      outfit: _outfit.text.trim(),
      traits: _traits.text.trim(),
      voiceStyle: _voice.text.trim(),
      referenceImagePath: _refPath,
    );
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Text(widget.existing == null ? 'Tambah Karakter' : 'Edit Karakter',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 14),
            Row(
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.purpleSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                      image: (_refPath != null && File(_refPath!).existsSync())
                          ? DecorationImage(image: FileImage(File(_refPath!)), fit: BoxFit.cover) : null,
                    ),
                    child: (_refPath != null && File(_refPath!).existsSync())
                        ? null : const Icon(Icons.add_a_photo_outlined, color: AppColors.purple),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('Impor gambar referensi karakter (opsional).\nGunakan untuk menjaga konsistensi.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4))),
              ],
            ),
            const SizedBox(height: 14),
            _field(_name, 'Nama *'),
            _field(_gender, 'Gender'),
            _field(_age, 'Usia'),
            _field(_face, 'Wajah (bentuk, warna kulit, mata)'),
            _field(_hair, 'Rambut'),
            _field(_outfit, 'Pakaian'),
            _field(_traits, 'Ciri khas'),
            _field(_voice, 'Gaya suara (catatan untuk TTS)'),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _save, child: const Text('Simpan Karakter'))),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(controller: c, decoration: InputDecoration(labelText: label)),
    );
  }
}
