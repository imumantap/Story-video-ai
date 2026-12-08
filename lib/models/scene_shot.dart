class SceneShot {
  final String id;
  final String projectId;
  final int shotNumber;
  final int durationSeconds;
  final String narration;
  final String dialogue;
  final String characters; // comma-separated names
  final String location;
  final String imagePrompt;
  final String cameraMovement; // zoom_in, zoom_out, pan_left, pan_right, static
  final String visualEffect; // none, rain, fog, light
  final String subtitle;
  final String? imagePath;
  final String? audioPath;
  final String status; // pending, image_ready, audio_ready, done

  const SceneShot({
    required this.id,
    required this.projectId,
    required this.shotNumber,
    required this.durationSeconds,
    required this.narration,
    this.dialogue = '',
    this.characters = '',
    this.location = '',
    this.imagePrompt = '',
    this.cameraMovement = 'slow_zoom_in',
    this.visualEffect = 'none',
    this.subtitle = '',
    this.imagePath,
    this.audioPath,
    this.status = 'pending',
  });

  SceneShot copyWith({
    int? durationSeconds,
    String? narration,
    String? dialogue,
    String? characters,
    String? location,
    String? imagePrompt,
    String? cameraMovement,
    String? visualEffect,
    String? subtitle,
    String? imagePath,
    String? audioPath,
    String? status,
  }) {
    return SceneShot(
      id: id,
      projectId: projectId,
      shotNumber: shotNumber,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      narration: narration ?? this.narration,
      dialogue: dialogue ?? this.dialogue,
      characters: characters ?? this.characters,
      location: location ?? this.location,
      imagePrompt: imagePrompt ?? this.imagePrompt,
      cameraMovement: cameraMovement ?? this.cameraMovement,
      visualEffect: visualEffect ?? this.visualEffect,
      subtitle: subtitle ?? this.subtitle,
      imagePath: imagePath ?? this.imagePath,
      audioPath: audioPath ?? this.audioPath,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'project_id': projectId,
        'shot_number': shotNumber,
        'duration_seconds': durationSeconds,
        'narration': narration,
        'dialogue': dialogue,
        'characters': characters,
        'location': location,
        'image_prompt': imagePrompt,
        'camera_movement': cameraMovement,
        'visual_effect': visualEffect,
        'subtitle': subtitle,
        'image_path': imagePath,
        'audio_path': audioPath,
        'status': status,
      };

  factory SceneShot.fromMap(Map<String, dynamic> m) => SceneShot(
        id: m['id'] as String,
        projectId: m['project_id'] as String,
        shotNumber: m['shot_number'] as int,
        durationSeconds: (m['duration_seconds'] as int?) ?? 8,
        narration: (m['narration'] as String?) ?? '',
        dialogue: (m['dialogue'] as String?) ?? '',
        characters: (m['characters'] as String?) ?? '',
        location: (m['location'] as String?) ?? '',
        imagePrompt: (m['image_prompt'] as String?) ?? '',
        cameraMovement: (m['camera_movement'] as String?) ?? 'slow_zoom_in',
        visualEffect: (m['visual_effect'] as String?) ?? 'none',
        subtitle: (m['subtitle'] as String?) ?? '',
        imagePath: m['image_path'] as String?,
        audioPath: m['audio_path'] as String?,
        status: (m['status'] as String?) ?? 'pending',
      );
}
