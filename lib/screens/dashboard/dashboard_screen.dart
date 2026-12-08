import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';
import '../character/character_studio_screen.dart';
import '../story/story_creator_screen.dart';
import '../storyboard/storyboard_screen.dart';
import '../video/my_videos_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProjectProvider>();
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverToBoxAdapter(child: _menuGrid(context, provider)),
            SliverToBoxAdapter(child: _sectionTitle(context, 'Proyek Terbaru')),
            if (provider.loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (provider.projects.isEmpty)
              SliverToBoxAdapter(child: _emptyState(context))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: provider.projects.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _projectCard(context, provider.projects[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.purple, AppColors.purpleDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.movie_filter_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('StoryToVideo AI',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text)),
                    SizedBox(height: 2),
                    Text('Buat video cerita animasi 3D, gratis & lokal',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2A1F45), Color(0xFF151520)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF3D2B66)),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FREE-FIRST', style: TextStyle(color: AppColors.purple, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.2)),
                      SizedBox(height: 6),
                      Text('Cerita 10-15 menit, narasi TTS, animasi FFmpeg, ekspor MP4.',
                          style: TextStyle(color: AppColors.text, fontSize: 14, height: 1.4)),
                      SizedBox(height: 6),
                      Text('Tanpa API berbayar. Provider AI opsional.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Icon(Icons.auto_awesome, color: AppColors.purple, size: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuGrid(BuildContext context, ProjectProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.25,
        children: [
          _MenuCard(
            icon: Icons.add_circle_outline_rounded,
            title: 'Proyek Baru',
            subtitle: 'Mulai cerita baru',
            accent: AppColors.purple,
            onTap: () => _openNewProject(context),
          ),
          _MenuCard(
            icon: Icons.person_outline_rounded,
            title: 'Karakter',
            subtitle: 'Studio karakter',
            accent: const Color(0xFFA78BFA),
            onTap: () => _openWithProject(context, provider, (p) => CharacterStudioScreen(project: p)),
          ),
          _MenuCard(
            icon: Icons.view_timeline_outlined,
            title: 'Storyboard',
            subtitle: 'Shot & adegan',
            accent: const Color(0xFFC084FC),
            onTap: () => _openWithProject(context, provider, (p) => StoryboardScreen(project: p)),
          ),
          _MenuCard(
            icon: Icons.video_library_outlined,
            title: 'Video Saya',
            subtitle: 'Hasil ekspor',
            accent: const Color(0xFF7C3AED),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyVideosScreen())),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.movie_creation_outlined, size: 56, color: AppColors.textMuted.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          const Text('Belum ada proyek', style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
          const SizedBox(height: 6),
          const Text('Ketuk "Proyek Baru" untuk mulai membuat video cerita.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _projectCard(BuildContext context, Project p) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryCreatorScreen(project: p))),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.purpleSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.movie_outlined, color: AppColors.purple),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('${p.genre.isEmpty ? "Genre" : p.genre} • ${p.durationMinutes} menit • ${p.language.toUpperCase()}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            _statusChip(p.status),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final label = switch (status) {
      'done' => 'Selesai',
      'rendering' => 'Render',
      'storyboard' => 'Storyboard',
      _ => 'Draft',
    };
    final color = switch (status) {
      'done' => AppColors.success,
      'rendering' => const Color(0xFFF59E0B),
      _ => AppColors.purple,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Future<void> _openNewProject(BuildContext context) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const StoryCreatorScreen()));
  }

  Future<void> _openWithProject(BuildContext context, ProjectProvider provider, Widget Function(Project) builder) async {
    if (provider.projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Buat proyek dulu dari menu "Proyek Baru".')));
      return;
    }
    final project = await _pickProject(context, provider.projects);
    if (project == null || !context.mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => builder(project)));
  }

  Future<Project?> _pickProject(BuildContext context, List<Project> projects) {
    return showModalBottomSheet<Project>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Align(alignment: Alignment.centerLeft, child: Text('Pilih Proyek', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: projects.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final p = projects[i];
                  return ListTile(
                    leading: const Icon(Icons.movie_outlined, color: AppColors.purple),
                    title: Text(p.title),
                    subtitle: Text('${p.durationMinutes} menit • ${p.status}'),
                    onTap: () => Navigator.pop(ctx, p),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;
  const _MenuCard({required this.icon, required this.title, required this.subtitle, required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: accent),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
