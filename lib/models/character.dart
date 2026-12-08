class CharacterProfile {
  final String id;
  final String projectId;
  final String name;
  final String gender;
  final String age;
  final String face;
  final String hair;
  final String outfit;
  final String traits;
  final String voiceStyle;
  final String? referenceImagePath;

  const CharacterProfile({
    required this.id,
    required this.projectId,
    required this.name,
    this.gender = '',
    this.age = '',
    this.face = '',
    this.hair = '',
    this.outfit = '',
    this.traits = '',
    this.voiceStyle = '',
    this.referenceImagePath,
  });

  CharacterProfile copyWith({
    String? name,
    String? gender,
    String? age,
    String? face,
    String? hair,
    String? outfit,
    String? traits,
    String? voiceStyle,
    String? referenceImagePath,
  }) {
    return CharacterProfile(
      id: id,
      projectId: projectId,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      face: face ?? this.face,
      hair: hair ?? this.hair,
      outfit: outfit ?? this.outfit,
      traits: traits ?? this.traits,
      voiceStyle: voiceStyle ?? this.voiceStyle,
      referenceImagePath: referenceImagePath ?? this.referenceImagePath,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'project_id': projectId,
        'name': name,
        'gender': gender,
        'age': age,
        'face': face,
        'hair': hair,
        'outfit': outfit,
        'traits': traits,
        'voice_style': voiceStyle,
        'reference_image_path': referenceImagePath,
      };

  factory CharacterProfile.fromMap(Map<String, dynamic> m) => CharacterProfile(
        id: m['id'] as String,
        projectId: m['project_id'] as String,
        name: m['name'] as String,
        gender: (m['gender'] as String?) ?? '',
        age: (m['age'] as String?) ?? '',
        face: (m['face'] as String?) ?? '',
        hair: (m['hair'] as String?) ?? '',
        outfit: (m['outfit'] as String?) ?? '',
        traits: (m['traits'] as String?) ?? '',
        voiceStyle: (m['voice_style'] as String?) ?? '',
        referenceImagePath: m['reference_image_path'] as String?,
      );

  String get appearanceSummary {
    final parts = [
      if (gender.isNotEmpty) gender,
      if (age.isNotEmpty) 'usia $age',
      if (face.isNotEmpty) 'wajah: $face',
      if (hair.isNotEmpty) 'rambut: $hair',
      if (outfit.isNotEmpty) 'pakaian: $outfit',
      if (traits.isNotEmpty) 'ciri khas: $traits',
    ];
    return parts.join(', ');
  }
}
