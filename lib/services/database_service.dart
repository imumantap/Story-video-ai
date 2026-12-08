import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/character.dart';
import '../models/project.dart';
import '../models/scene_shot.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    await init();
    return _db!;
  }

  Future<void> init() async {
    if (_db != null) return;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'storyto_video_ai.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future<void> _onCreate(Database d, int version) async {
    await d.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        genre TEXT,
        theme TEXT,
        language TEXT,
        duration_minutes INTEGER DEFAULT 10,
        status TEXT DEFAULT 'draft',
        story_text TEXT,
        output_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await d.execute('''
      CREATE TABLE characters (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        name TEXT NOT NULL,
        gender TEXT,
        age TEXT,
        face TEXT,
        hair TEXT,
        outfit TEXT,
        traits TEXT,
        voice_style TEXT,
        reference_image_path TEXT,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await d.execute('''
      CREATE TABLE shots (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        shot_number INTEGER NOT NULL,
        duration_seconds INTEGER DEFAULT 8,
        narration TEXT,
        dialogue TEXT,
        characters TEXT,
        location TEXT,
        image_prompt TEXT,
        camera_movement TEXT,
        visual_effect TEXT,
        subtitle TEXT,
        image_path TEXT,
        audio_path TEXT,
        status TEXT DEFAULT 'pending',
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await d.execute('CREATE INDEX idx_chars_project ON characters(project_id)');
    await d.execute('CREATE INDEX idx_shots_project ON shots(project_id)');
  }

  // Projects
  Future<void> upsertProject(Project p) async {
    final d = await db;
    await d.insert('projects', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Project>> getProjects() async {
    final d = await db;
    final rows = await d.query('projects', orderBy: 'updated_at DESC');
    return rows.map(Project.fromMap).toList();
  }

  Future<Project?> getProject(String id) async {
    final d = await db;
    final rows = await d.query('projects', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Project.fromMap(rows.first);
  }

  Future<void> deleteProject(String id) async {
    final d = await db;
    await d.delete('projects', where: 'id = ?', whereArgs: [id]);
  }

  // Characters
  Future<void> upsertCharacter(CharacterProfile c) async {
    final d = await db;
    await d.insert('characters', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<CharacterProfile>> getCharacters(String projectId) async {
    final d = await db;
    final rows = await d.query('characters', where: 'project_id = ?', whereArgs: [projectId], orderBy: 'rowid ASC');
    return rows.map(CharacterProfile.fromMap).toList();
  }

  Future<void> deleteCharacter(String id) async {
    final d = await db;
    await d.delete('characters', where: 'id = ?', whereArgs: [id]);
  }

  // Shots
  Future<void> upsertShot(SceneShot s) async {
    final d = await db;
    await d.insert('shots', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> replaceShots(String projectId, List<SceneShot> shots) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('shots', where: 'project_id = ?', whereArgs: [projectId]);
      for (final s in shots) {
        await txn.insert('shots', s.toMap());
      }
    });
  }

  Future<List<SceneShot>> getShots(String projectId) async {
    final d = await db;
    final rows = await d.query('shots', where: 'project_id = ?', whereArgs: [projectId], orderBy: 'shot_number ASC');
    return rows.map(SceneShot.fromMap).toList();
  }

  Future<void> deleteShot(String id) async {
    final d = await db;
    await d.delete('shots', where: 'id = ?', whereArgs: [id]);
  }
}
