import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/project.dart';
import '../services/database_service.dart';

class ProjectProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _uuid = const Uuid();

  List<Project> _projects = [];
  bool _loading = false;

  List<Project> get projects => _projects;
  bool get loading => _loading;

  Future<void> loadProjects() async {
    _loading = true;
    notifyListeners();
    _projects = await _db.getProjects();
    _loading = false;
    notifyListeners();
  }

  Future<Project> createProject({
    required String title,
    required String genre,
    required String theme,
    required String language,
    required int durationMinutes,
  }) async {
    final now = DateTime.now();
    final project = Project(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Proyek Tanpa Judul' : title.trim(),
      genre: genre.trim(),
      theme: theme.trim(),
      language: language,
      durationMinutes: durationMinutes.clamp(10, 15),
      status: 'draft',
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertProject(project);
    _projects.insert(0, project);
    notifyListeners();
    return project;
  }

  Future<void> updateProject(Project project) async {
    final updated = project.copyWith(updatedAt: DateTime.now());
    await _db.upsertProject(updated);
    final idx = _projects.indexWhere((p) => p.id == updated.id);
    if (idx != -1) _projects[idx] = updated;
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    await _db.deleteProject(id);
    _projects.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  Future<void> refresh() => loadProjects();
}
