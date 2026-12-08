import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/scene_shot.dart';

class RenderProgress {
  final int current;
  final int total;
  final String message;
  final double percent;
  const RenderProgress(this.current, this.total, this.message)
      : percent = total == 0 ? 0 : current / total;
}

class RenderService {
  static const _w = 1920;
  static const _h = 1080;
  static const _fps = 30;

  Future<String> renderProject({
    required String projectId,
    required String title,
    required List<SceneShot> shots,
    required void Function(RenderProgress) onProgress,
  }) async {
    if (shots.isEmpty) {
      throw Exception('Tidak ada shot untuk dirender.');
    }
    final docs = await getApplicationDocumentsDirectory();
    final workDir = Directory(p.join(docs.path, 'storyto_video_ai', projectId, 'render'));
    if (!await workDir.exists()) await workDir.create(recursive: true);
    final segmentsDir = Directory(p.join(workDir.path, 'segments'));
    if (!await segmentsDir.exists()) await segmentsDir.create(recursive: true);

    final segmentPaths = <String>[];
    for (var i = 0; i < shots.length; i++) {
      final shot = shots[i];
      onProgress(RenderProgress(i, shots.length, 'Render shot ${shot.shotNumber}/${shots.length}...'));
      final segPath = p.join(segmentsDir.path, 'seg_${shot.shotNumber.toString().padLeft(4, '0')}.mp4');
      await _renderShot(shot, segPath);
      segmentPaths.add(segPath);
    }

    onProgress(RenderProgress(shots.length, shots.length + 1, 'Menggabungkan semua shot...'));
    final concatList = p.join(workDir.path, 'concat.txt');
    final sb = StringBuffer();
    for (final seg in segmentPaths) {
      sb.writeln("file '${seg.replaceAll("'", "'\\''")}'");
    }
    await File(concatList).writeAsString(sb.toString());

    final outDir = Directory(p.join(docs.path, 'storyto_video_ai', projectId, 'output'));
    if (!await outDir.exists()) await outDir.create(recursive: true);
    final safeTitle = title.replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '_').trim();
    final outPath = p.join(outDir.path, '${safeTitle.isEmpty ? "video" : safeTitle}.mp4');

    final concatCmd = "-y -f concat -safe 0 -i '${_esc(concatList)}' -c:v libx264 -preset veryfast -crf 23 -c:a aac -b:a 128k -movflags +faststart '${_esc(outPath)}'";
    final session = await FFmpegKit.execute(concatCmd);
    final rc = await session.getReturnCode();
    if (!ReturnCode.isSuccess(rc)) {
      final logs = await session.getAllLogsAsString();
      throw Exception('Gagal menggabungkan video. FFmpeg rc=$rc\n${logs ?? ""}');
    }

    onProgress(RenderProgress(shots.length + 1, shots.length + 1, 'Selesai'));
    return outPath;
  }

  Future<void> _renderShot(SceneShot shot, String outPath) async {
    final dur = shot.durationSeconds.clamp(2, 60);
    final hasImage = shot.imagePath != null && File(shot.imagePath!).existsSync();
    final hasAudio = shot.audioPath != null && File(shot.audioPath!).existsSync();
    final vf = _buildVideoFilter(shot, dur, hasImage);
    final subtitle = _escapeDrawText((shot.subtitle.isNotEmpty ? shot.subtitle : shot.narration).trim());
    final fontPath = _findFont();
    final drawText = fontPath == null
        ? ''
        : ",drawtext=fontfile='${_esc(fontPath)}':text='${subtitle}':fontcolor=white:fontsize=36:borderw=2:bordercolor=black:x=(w-text_w)/2:y=h-(text_h*2):box=1:boxcolor=black@0.35:boxborderw=12";

    String cmd;
    if (hasImage) {
      final img = _esc(shot.imagePath!);
      if (hasAudio) {
        final aud = _esc(shot.audioPath!);
        cmd = "-y -loop 1 -i '$img' -i '$aud' -vf \"$vf$drawText\" -t $dur -r $_fps -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -shortest -movflags +faststart '${_esc(outPath)}'";
      } else {
        cmd = "-y -loop 1 -i '$img' -f lavfi -i anullsrc=r=44100:cl=stereo -vf \"$vf$drawText\" -t $dur -r $_fps -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -shortest -movflags +faststart '${_esc(outPath)}'";
      }
    } else {
      // No image: dark purple background
      final color = "color=c=0x14141C:s=${_w}x${_h}:d=$dur:r=$_fps";
      if (hasAudio) {
        final aud = _esc(shot.audioPath!);
        cmd = "-y -f lavfi -i \"$color\" -i '$aud' -vf \"format=yuv420p$drawText\" -t $dur -c:v libx264 -preset veryfast -crf 23 -c:a aac -b:a 128k -shortest -movflags +faststart '${_esc(outPath)}'";
      } else {
        cmd = "-y -f lavfi -i \"$color\" -f lavfi -i anullsrc=r=44100:cl=stereo -vf \"format=yuv420p$drawText\" -t $dur -c:v libx264 -preset veryfast -crf 23 -c:a aac -b:a 128k -shortest -movflags +faststart '${_esc(outPath)}'";
      }
    }

    final session = await FFmpegKit.execute(cmd);
    final rc = await session.getReturnCode();
    if (!ReturnCode.isSuccess(rc)) {
      final logs = await session.getAllLogsAsString();
      // Retry with a simpler command (no drawtext) for robustness
      final simple = await _renderShotSimple(shot, outPath);
      if (!simple) {
                final logStr = logs ?? '';
        final lines = logStr.split('\n');
        final tail = lines.length > 20 ? lines.sublist(lines.length - 20).join('\n') : logStr;
        throw Exception('Gagal render shot ${shot.shotNumber} (rc=$rc).\n$tail');
      }
    }
  }

  Future<bool> _renderShotSimple(SceneShot shot, String outPath) async {
    final dur = shot.durationSeconds.clamp(2, 60);
    final hasImage = shot.imagePath != null && File(shot.imagePath!).existsSync();
    final hasAudio = shot.audioPath != null && File(shot.audioPath!).existsSync();
    final vf = _buildVideoFilter(shot, dur, hasImage);
    String cmd;
    if (hasImage) {
      final img = _esc(shot.imagePath!);
      if (hasAudio) {
        final aud = _esc(shot.audioPath!);
        cmd = "-y -loop 1 -i '$img' -i '$aud' -vf \"$vf\" -t $dur -r $_fps -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart '${_esc(outPath)}'";
      } else {
        cmd = "-y -loop 1 -i '$img' -f lavfi -i anullsrc=r=44100:cl=stereo -vf \"$vf\" -t $dur -r $_fps -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart '${_esc(outPath)}'";
      }
    } else {
      final color = "color=c=0x14141C:s=${_w}x${_h}:d=$dur:r=$_fps";
      if (hasAudio) {
        final aud = _esc(shot.audioPath!);
        cmd = "-y -f lavfi -i \"$color\" -i '$aud' -t $dur -c:v libx264 -preset veryfast -crf 23 -c:a aac -shortest -movflags +faststart '${_esc(outPath)}'";
      } else {
        cmd = "-y -f lavfi -i \"$color\" -f lavfi -i anullsrc=r=44100:cl=stereo -t $dur -c:v libx264 -preset veryfast -crf 23 -c:a aac -shortest -movflags +faststart '${_esc(outPath)}'";
      }
    }
    final session = await FFmpegKit.execute(cmd);
    final rc = await session.getReturnCode();
    return ReturnCode.isSuccess(rc);
  }

  String _buildVideoFilter(SceneShot shot, int dur, bool hasImage) {
    if (!hasImage) return 'format=yuv420p';
    final totalFrames = dur * _fps;
    // Ken Burns / camera movements via zoompan
    String motion;
    switch (shot.cameraMovement) {
      case 'slow_zoom_out':
        motion = "zoompan=z='if(lte(zoom,1.0),1.1,max(1.001,zoom-0.0008))':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$totalFrames:s=${_w}x${_h}:fps=$_fps";
        break;
      case 'pan_left':
        motion = "zoompan=z='1.08':x='if(lte(on,1),iw-iw/zoom,max(0,x-2))':y='ih/2-(ih/zoom/2)':d=$totalFrames:s=${_w}x${_h}:fps=$_fps";
        break;
      case 'pan_right':
        motion = "zoompan=z='1.08':x='min(iw-iw/zoom,x+2)':y='ih/2-(ih/zoom/2)':d=$totalFrames:s=${_w}x${_h}:fps=$_fps";
        break;
      case 'static':
        motion = "scale=${_w}:${_h}:force_original_aspect_ratio=decrease,pad=${_w}:${_h}:(ow-iw)/2:(oh-ih)/2, fps=$_fps";
        return motion;
      case 'slow_zoom_in':
      default:
        motion = "zoompan=z='min(zoom+0.0008,1.15)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$totalFrames:s=${_w}x${_h}:fps=$_fps";
        break;
    }
    // base scale before zoompan for stability
    final base = "scale=${_w * 2}:${_h * 2}:force_original_aspect_ratio=increase,crop=${_w * 2}:${_h * 2},$motion,format=yuv420p";
    return base;
  }

  String? _findFont() {
    const candidates = [
      '/system/fonts/Roboto-Regular.ttf',
      '/system/fonts/NotoSans-Regular.ttf',
      '/system/fonts/DroidSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  String _escapeDrawText(String text) {
    // drawtext escaping: backslash, colon, single quote, percent
    var t = text.replaceAll('\\', '\\\\');
    t = t.replaceAll("'", "\u2019"); // avoid shell quoting hell
    t = t.replaceAll(':', '\\:');
    t = t.replaceAll('%', '\\%');
    t = t.replaceAll('\n', ' ');
    // limit length for drawtext
    if (t.length > 180) t = '${t.substring(0, 177)}...';
    return t;
  }

  String _esc(String path) => path.replaceAll("'", "'\\''");
}
