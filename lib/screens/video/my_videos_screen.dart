import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';

class MyVideosScreen extends StatelessWidget {
  const MyVideosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectProvider>().projects;
    final done = projects.where((p) => (p.outputPath ?? '').isNotEmpty).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Video Saya')),
      body: done.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Belum ada video yang diekspor.\nRender video dari Storyboard > Render Video.',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, height: 1.5)),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: done.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = done[i];
                final path = p.outputPath!;
                final exists = File(path).existsSync();
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                  child: Row(
                    children: [
                      Container(
                        width: 46, height: 46,
                        decoration: BoxDecoration(color: AppColors.purpleSoft, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.movie, color: AppColors.purple),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.title, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(exists ? path : 'File tidak ditemukan: $path',
                              maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: exists ? AppColors.textMuted : AppColors.danger, fontSize: 11)),
                        ]),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share_outlined, color: AppColors.purple),
                        onPressed: exists ? () => Share.shareXFiles([XFile(path)], text: p.title) : null,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
