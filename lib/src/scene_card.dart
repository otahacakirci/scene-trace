import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'cinematic_scene_image.dart';
import 'data/models.dart';

class SceneCard extends StatelessWidget {
  const SceneCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onFavorite,
    this.footer,
  });

  final JournalScene entry;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scene = entry.scene;
    final film = entry.film;
    return Card(
      color: SceneColors.surface,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CinematicSceneImage(
                    sceneImagePath: scene.imagePath,
                    posterPath: film.poster,
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: _Badge(scene.timecode, icon: Icons.play_arrow),
                  ),
                  if (film.format != null)
                    Positioned(left: 12, top: 12, child: _Badge(film.format!)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          film.title,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        onPressed: onFavorite,
                        tooltip: scene.isFavourite
                            ? 'Remove favorite'
                            : 'Add favorite',
                        icon: Icon(
                          scene.isFavourite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: scene.isFavourite
                              ? SceneColors.amber
                              : SceneColors.muted,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${film.director} • ${film.year}',
                    style: const TextStyle(
                      color: SceneColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  if (scene.isDraft) ...[
                    const SizedBox(height: 8),
                    const _Badge('DRAFT'),
                  ],
                  const SizedBox(height: 12),
                  Text(scene.synopsis),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in entry.tags)
                        Chip(
                          label: Text(tag.name),
                          backgroundColor: tag.id == scene.primaryTagId
                              ? SceneColors.amberStrong
                              : SceneColors.surfaceHigh,
                          labelStyle: TextStyle(
                            color: tag.id == scene.primaryTagId
                                ? const Color(0xFF472A00)
                                : SceneColors.text,
                            fontSize: 12,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  if (scene.displayNotes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SceneColors.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        scene.displayNotes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: SceneColors.muted),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (footer != null) ...[
              const Divider(height: 1),
              Align(alignment: Alignment.centerRight, child: footer!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: SceneColors.background.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: SceneColors.amber),
          const SizedBox(width: 3),
        ],
        Text(
          text,
          style: const TextStyle(
            color: SceneColors.amber,
            fontWeight: FontWeight.bold,
            fontFeatures: [FontFeature.tabularFigures()],
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}
