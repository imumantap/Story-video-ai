# StoryToVideo AI (Free-First)

Aplikasi Android Flutter untuk membuat video cerita animasi 3D (target 10-15 menit) dengan narasi, karakter konsisten, storyboard, subtitle, dan ekspor MP4.

## Prinsip FREE-FIRST
- Tidak mewajibkan API berbayar.
- Tidak ada langganan.
- Provider AI eksternal bersifat opsional (belum wajib dikonfigurasi).
- Narasi menggunakan **Android Text-to-Speech (TTS)** lokal.
- Render video menggunakan **FFmpeg** (paket `ffmpeg_kit_flutter_new`, fork maintained dari ffmpeg-kit).

## Fitur (fondasi kode)
- Dashboard dark theme (hitam/ungu): Proyek Baru, Karakter, Storyboard, Video Saya.
- Story Creator: judul, genre, tema, bahasa, durasi 10-15 menit; generator cerita lokal; pecah ke segmen narasi/shot.
- Character Studio: profil karakter (nama, wajah, rambut, pakaian, ciri khas), impor gambar referensi.
- Storyboard: 80-120 shot (berdasarkan durasi), narasi/dialog/lokasi/prompt gambar 3D/gerakan kamera/efek/subtitle, impor gambar per shot.
- TTS per shot (`flutter_tts` / Android TTS).
- Render MP4 (`ffmpeg_kit_flutter_new`) dengan zoom/pan, background fallback, subtitle drawtext, gabung segmen.

## Struktur
- `lib/models` — model Project/Character/Shot
- `lib/services` — SQLite, generator cerita, TTS, render FFmpeg
- `lib/providers` — state proyek
- `lib/screens` — UI dashboard/story/character/storyboard/video
- `.github/workflows/build-apk.yml` — CI build APK debug

## Status penting (jujur)
- Kode sumber disiapkan di lingkungan Termux, **tetapi tidak dikompilasi/diuji di perangkat ini** (Flutter SDK tidak terpasang di Termux ini).
- Workflow GitHub Actions disiapkan untuk build APK debug, tetapi **APK tidak diklaim berhasil sebelum workflow benar-benar hijau**.
- Perilaku `synthesizeToFile` TTS dapat berbeda antar perangkat/engine Android; perlu uji nyata.
- Render 80-120 shot (10-15 menit) belum diuji performa pada perangkat nyata.
- Provider AI gambar opsional belum diintegrasikan (tanpa API key palsu, tanpa kewajiban berbayar).

## Build APK via GitHub Actions (disarankan)

1. Push repo ini ke GitHub (branch `main` atau `master`).
2. Buka tab **Actions** di repo GitHub.
3. Pilih workflow **Build Android APK**.
4. Jalankan via **Run workflow** (workflow_dispatch) atau push commit.
5. Tunggu job selesai.
6. Jika sukses, unduh artifact **`storytovideo-ai-debug-apk`** dari halaman run workflow.
7. File APK ada di dalam artifact: `app-debug.apk`.

> Workflow akan menjalankan: `flutter create` (generate platform Android), `flutter pub get`, `flutter analyze`, `flutter build apk --debug`, lalu upload artifact.

## Build lokal (jika Flutter sudah terpasang)

```bash
cd storyto-video-ai
flutter create . --platforms=android --project-name storyto_video_ai --org com.storyto --overwrite
# lalu restore lib/, pubspec.yaml, README.md, analysis_options.yaml, test/, AndroidManifest, MainActivity jika tertimpa
flutter pub get
flutter analyze
flutter build apk --debug
```

APK debug: `build/app/outputs/flutter-apk/app-debug.apk`

## Instalasi APK di Android
1. Unduh `app-debug.apk` dari artifact GitHub Actions.
2. Aktifkan instalasi dari sumber tidak dikenal (jika diminta).
3. Install APK.
4. Buka aplikasi **StoryToVideo AI**.
5. Beri izin akses media/gambar saat diminta (untuk impor gambar).

## Catatan teknis
- `minSdkVersion` diset ke 24 (dibutuhkan oleh `ffmpeg_kit_flutter_new`).
- FFmpeg package: `ffmpeg_kit_flutter_new` (full-gpl, maintained fork). Jika build gagal karena dependency native, cek log workflow dan sesuaikan versi package.
- TTS memakai engine bawaan perangkat Android.
- Shot tanpa gambar akan dirender dengan background gelap.
- Shot tanpa audio akan dicoba disintesis TTS saat render.
