import '../models/character.dart';
import '../models/scene_shot.dart';
import 'package:uuid/uuid.dart';

/// Free-first local story generator.
/// Produces a structured story and storyboard shots without any paid API.
/// Output is deterministic-ish but varied by inputs.
class StoryGeneratorService {
  static const _uuid = Uuid();

  static List<String> _splitParagraphs(String text) {
    return text
        .split(RegExp(r'\n\s*\n+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Generate a long-form story (~10-15 min narration) as structured segments.
  /// Each segment becomes narration for one or more shots.
  static String generateStory({
    required String title,
    required String genre,
    required String theme,
    required String language,
    required int durationMinutes,
    required List<CharacterProfile> characters,
  }) {
    final mins = durationMinutes.clamp(10, 15);
    final charNames = characters.isNotEmpty
        ? characters.map((c) => c.name).toList()
        : ['Arka', 'Nara'];
    final hero = charNames.first;
    final partner = charNames.length > 1 ? charNames[1] : 'sahabatnya';
    final isId = language.toLowerCase().startsWith('id');

    // We target ~130 words per minute for narration; 10-15 min => 1300-1950 words.
    // Build 12 beats, each expanded into a paragraph.
    final beats = isId ? _beatsId(title, genre, theme, hero, partner, charNames)
                       : _beatsEn(title, genre, theme, hero, partner, charNames);

    // Expand beats to reach target word count by adding detail sentences.
    final targetWords = mins * 130;
    final expanded = <String>[];
    var total = 0;
    var i = 0;
    while (total < targetWords) {
      final base = beats[i % beats.length];
      final extra = _expansion(isId, i, hero, partner, theme, genre);
      final para = '$base $extra';
      expanded.add(para.trim());
      total += para.split(RegExp(r'\s+')).length;
      i++;
      if (i > 200) break; // safety
    }
    return expanded.join('\n\n');
  }

  static List<String> _beatsId(String title, String genre, String theme, String hero, String partner, List<String> chars) {
    final cast = chars.join(', ');
    return [
      'Di dunia $genre yang dipenuhi nuansa $theme, $hero memulai hari dengan perasaan gelisah. Nama kisah ini adalah "$title", sebuah perjalanan yang akan mengubah hidupnya selamanya.',
      '$hero bertemu $partner di sebuah tempat yang sunyi. Mereka berbicara pelan tentang tanda-tanda aneh yang muncul belakangan ini, dan keduanya merasa ada sesuatu yang besar sedang mendekat.',
      'Sebuah peristiwa mendadak memaksa $hero mengambil keputusan. Bersama $partner, ia melangkah meninggalkan zona nyaman, membawa harapan kecil yang nyaris padam.',
      'Perjalanan membawa mereka melewati lanskap luas yang indah namun berbahaya. $hero mulai meragukan dirinya, tetapi ingatan tentang $theme memberinya kekuatan.',
      'Di tengah jalan, konflik muncul antara $hero dan $partner. Perbedaan pendapat hampir memisahkan mereka, namun bahaya yang lebih besar memaksa mereka bersatu kembali.',
      'Mereka menemukan petunjuk penting yang mengubah arah perjalanan. $hero menyadari bahwa musuh sebenarnya bukan hanya di luar, tetapi juga ketakutan di dalam dirinya sendiri.',
      'Malam turun. $hero dan $partner beristirahat di bawah langit berbintang. Dalam keheningan, $hero menceritakan alasan ia tidak bisa menyerah pada $theme yang ia perjuangkan.',
      'Tantangan terbesar datang tanpa peringatan. $hero harus bertindak cepat untuk melindungi $partner dan semua yang ia sayangi. Jantungnya berdebar, tetapi tekadnya bulat.',
      'Dengan keberanian yang tumbuh perlahan, $hero menghadapi inti masalah. Setiap langkah terasa berat, namun setiap langkah juga membawa mereka lebih dekat pada jawaban.',
      'Pengorbanan kecil membuat perbedaan besar. $partner menunjukkan kesetiaan yang tulus, dan $hero akhirnya memahami arti sebenarnya dari $theme dalam kisah $genre ini.',
      'Klimaks tiba. $hero mengambil keputusan paling berani dalam hidupnya. Cahaya harapan muncul di saat paling gelap, dan dunia seakan menahan napas menyaksikan.',
      'Setelah badai reda, $hero dan $partner melihat hasil dari perjuangan mereka. "$title" ditutup dengan pelajaran hangat: bahwa $theme selalu layak diperjuangkan, apa pun risikonya. $cast melangkah menuju hari esok dengan hati yang lebih kuat.',
    ];
  }

  static List<String> _beatsEn(String title, String genre, String theme, String hero, String partner, List<String> chars) {
    final cast = chars.join(', ');
    return [
      'In a $genre world shaped by $theme, $hero begins the day with a restless heart. This story, "$title", is about a journey that will change everything.',
      '$hero meets $partner in a quiet place. They speak softly about strange signs that have appeared lately, both sensing something big approaching.',
      'A sudden event forces $hero to decide. Together with $partner, they leave their comfort zone, carrying a small hope that refuses to die.',
      'The journey crosses wide, beautiful, dangerous landscapes. $hero doubts himself, but memories of $theme give strength.',
      'Conflict rises between $hero and $partner. Disagreement nearly separates them, but a greater danger forces them back together.',
      'They discover an important clue that changes their direction. $hero realizes the real enemy is not only outside, but also the fear within.',
      'Night falls. $hero and $partner rest under a starry sky. In the silence, $hero shares why he cannot give up on $theme.',
      'The greatest challenge arrives without warning. $hero must act fast to protect $partner and everything they love.',
      'With courage growing slowly, $hero faces the core of the problem. Every step is heavy, but every step brings them closer to the answer.',
      'A small sacrifice makes a big difference. $partner shows true loyalty, and $hero finally understands the real meaning of $theme.',
      'The climax arrives. $hero makes the bravest decision of their life. Light appears in the darkest moment.',
      'After the storm, $hero and $partner see the result of their struggle. "$title" ends with a warm lesson: $theme is always worth fighting for. $cast walks into tomorrow stronger.',
    ];
  }

  static String _expansion(bool isId, int i, String hero, String partner, String theme, String genre) {
    final idExtras = [
      'Angin berhembus pelan membawa suara jauh yang sulit dijelaskan. $hero memandang cakrawala dan mencoba memahami arti semua ini.',
      'Setiap detail di sekelilingnya terasa hidup, seolah dunia sedang mendengarkan keputusan yang akan ia ambil.',
      'Ada keheningan yang hangat di antara mereka, jenis keheningan yang hanya dimiliki dua orang yang saling percaya.',
      'Langkah demi langkah, mereka belajar bahwa keberanian bukan berarti tidak takut, melainkan tetap berjalan meski takut.',
      'Kenangan lama muncul di benak $hero, mengingatkannya mengapa $theme begitu penting sejak awal.',
      '$partner menatap $hero dengan yakin, memberi kekuatan tanpa harus banyak bicara.',
      'Cahaya berubah perlahan, menciptakan bayangan panjang yang menambah suasana $genre dalam perjalanan ini.',
      'Mereka tahu jalan pulang tidak akan sama, karena mereka sendiri sudah berubah.',
    ];
    final enExtras = [
      'The wind carries distant sounds that are hard to explain. $hero looks at the horizon, trying to understand it all.',
      'Every detail around them feels alive, as if the world is listening to the choice they are about to make.',
      'There is a warm silence between them, the kind only two people who trust each other can share.',
      'Step by step, they learn courage is not the absence of fear, but walking on despite it.',
      'Old memories surface in $hero\'s mind, reminding them why $theme mattered from the start.',
      '$partner looks at $hero with confidence, giving strength without many words.',
      'The light shifts slowly, casting long shadows that deepen the $genre mood of the journey.',
      'They know the way home will not be the same, because they themselves have changed.',
    ];
    final list = isId ? idExtras : enExtras;
    return list[i % list.length];
  }

  /// Split story into narration segments (one per shot) targeting 80-120 shots.
  static List<String> splitIntoNarrationSegments(String story, int targetShots) {
    // First split by paragraphs/sentences.
    final raw = story
        .replaceAll('\r', '')
        .split(RegExp(r'(?<=[.!?])\s+|\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (raw.isEmpty) return ['Cerita belum tersedia.'];
    if (raw.length >= targetShots) {
      // Merge down to targetShots
      return _mergeToCount(raw, targetShots);
    }
    // Split long sentences further to reach target
    final expanded = <String>[];
    for (final s in raw) {
      final words = s.split(RegExp(r'\s+'));
      if (words.length > 28 && expanded.length < targetShots + 20) {
        final mid = words.length ~/ 2;
        expanded.add(words.sublist(0, mid).join(' '));
        expanded.add(words.sublist(mid).join(' '));
      } else {
        expanded.add(s);
      }
    }
    if (expanded.length >= targetShots) return _mergeToCount(expanded, targetShots);
    // Still short: pad by cycling with slight variant markers
    final out = List<String>.from(expanded);
    var idx = 0;
    while (out.length < targetShots) {
      out.add(expanded[idx % expanded.length]);
      idx++;
    }
    return out.take(targetShots).toList();
  }

  static List<String> _mergeToCount(List<String> items, int target) {
    if (items.length <= target) return items;
    final out = <String>[];
    final bucket = (items.length / target);
    var acc = <String>[];
    var threshold = bucket;
    for (var i = 0; i < items.length; i++) {
      acc.add(items[i]);
      if ((i + 1) >= threshold.round() && out.length < target - 1) {
        out.add(acc.join(' '));
        acc = [];
        threshold += bucket;
      }
    }
    if (acc.isNotEmpty) out.add(acc.join(' '));
    // if somehow over/under
    if (out.length > target) {
      final merged = out.sublist(0, target - 1);
      merged.add(out.sublist(target - 1).join(' '));
      return merged;
    }
    return out;
  }

  static List<SceneShot> buildShots({
    required String projectId,
    required String story,
    required int durationMinutes,
    required List<CharacterProfile> characters,
  }) {
    final mins = durationMinutes.clamp(10, 15);
    final totalSeconds = mins * 60;
    // Target 80-120 shots depending on duration
    final targetShots = (mins * 8).clamp(80, 120); // 10->80, 15->120
    final segments = splitIntoNarrationSegments(story, targetShots);
    final baseDur = totalSeconds ~/ segments.length;
    var remainder = totalSeconds - (baseDur * segments.length);

    final charNames = characters.map((c) => c.name).toList();
    final movements = ['slow_zoom_in', 'slow_zoom_out', 'pan_left', 'pan_right'];
    final effects = ['none', 'none', 'none', 'light', 'fog', 'rain'];

    final shots = <SceneShot>[];
    for (var i = 0; i < segments.length; i++) {
      final dur = baseDur + (remainder > 0 ? 1 : 0);
      if (remainder > 0) remainder--;
      final narrator = segments[i];
      final speaker = charNames.isEmpty ? '' : charNames[i % charNames.length];
      final dialogue = _makeDialogue(narrator, speaker, i);
      final location = _pickLocation(i);
      final prompt = _buildPrompt(narrator, location, characters, speaker);
      shots.add(SceneShot(
        id: _uuid.v4(),
        projectId: projectId,
        shotNumber: i + 1,
        durationSeconds: dur.clamp(4, 20),
        narration: narrator,
        dialogue: dialogue,
        characters: charNames.isEmpty ? '' : charNames.take(2).join(', '),
        location: location,
        imagePrompt: prompt,
        cameraMovement: movements[i % movements.length],
        visualEffect: effects[i % effects.length],
        subtitle: narrator,
        status: 'pending',
      ));
    }
    return shots;
  }

  static String _makeDialogue(String narration, String speaker, int i) {
    if (speaker.isEmpty) return '';
    // Simple: turn a short slice of narration into a dialogue line for some shots
    if (i % 3 != 0) return '';
    final words = narration.split(RegExp(r'\s+'));
    final take = words.length > 14 ? 14 : words.length;
    final line = words.take(take).join(' ');
    return '$speaker: "$line"';
  }

  static String _pickLocation(int i) {
    const locs = [
      'desa saat fajar',
      'hutan berkabut',
      'tebing dengan langit luas',
      'ruang batu kuno',
      'sungai di bawah cahaya bulan',
      'kota tua saat senja',
      'padang rumput berangin',
      'puncak bukit malam hari',
    ];
    return locs[i % locs.length];
  }

  static String _buildPrompt(String narration, String location, List<CharacterProfile> characters, String focus) {
    final charDesc = characters.isEmpty
        ? 'karakter 3D original'
        : characters.map((c) => '${c.name} (${c.appearanceSummary.isEmpty ? "karakter 3D konsisten" : c.appearanceSummary})').join('; ');
    final focusLine = focus.isEmpty ? '' : 'Fokus pada $focus. ';
    final shortNarr = narration.length > 160 ? '${narration.substring(0, 160)}...' : narration;
    return 'Gaya animasi 3D sinematik, pencahayaan dramatis, kualitas tinggi, 16:9. '
        'Lokasi: $location. $focusLine'
        'Karakter konsisten: $charDesc. '
        'Adegan: $shortNarr';
  }
}
