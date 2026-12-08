class Project {
  final String id;
  final String title;
  final String genre;
  final String theme;
  final String language;
  final int durationMinutes; // target 10-15
  final String status; // draft, storyboard, rendering, done
  final String? storyText;
  final String? outputPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Project({
    required this.id,
    required this.title,
    required this.genre,
    required this.theme,
    required this.language,
    required this.durationMinutes,
    required this.status,
    this.storyText,
    this.outputPath,
    required this.createdAt,
    required this.updatedAt,
  });

  Project copyWith({
    String? title,
    String? genre,
    String? theme,
    String? language,
    int? durationMinutes,
    String? status,
    String? storyText,
    String? outputPath,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id,
      title: title ?? this.title,
      genre: genre ?? this.genre,
      theme: theme ?? this.theme,
      language: language ?? this.language,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      storyText: storyText ?? this.storyText,
      outputPath: outputPath ?? this.outputPath,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'genre': genre,
        'theme': theme,
        'language': language,
        'duration_minutes': durationMinutes,
        'status': status,
        'story_text': storyText,
        'output_path': outputPath,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Project.fromMap(Map<String, dynamic> m) => Project(
        id: m['id'] as String,
        title: m['title'] as String,
        genre: (m['genre'] as String?) ?? '',
        theme: (m['theme'] as String?) ?? '',
        language: (m['language'] as String?) ?? 'id',
        durationMinutes: (m['duration_minutes'] as int?) ?? 10,
        status: (m['status'] as String?) ?? 'draft',
        storyText: m['story_text'] as String?,
        outputPath: m['output_path'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
        updatedAt: DateTime.parse(m['updated_at'] as String),
      );
}
