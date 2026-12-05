import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'cinematic_scene_image.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'data/seed_data.dart';
import 'log_scene_screen.dart';

class SceneDetailsScreen extends StatefulWidget {
  const SceneDetailsScreen({
    super.key,
    required this.repository,
    required this.sceneId,
  });
  final SceneStore repository;
  final int sceneId;
  @override
  State<SceneDetailsScreen> createState() => _SceneDetailsScreenState();
}

class _SceneDetailsScreenState extends State<SceneDetailsScreen> {
  SceneEntry? _scene;
  Film? _film;
  List<EmotionTag> _tags = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final scene = await widget.repository.sceneById(widget.sceneId);
      if (scene == null) throw StateError('Scene no longer exists');
      final film = await widget.repository.filmById(scene.filmId);
      final tags = await widget.repository.tagsForScene(scene.id);
      if (mounted) {
        setState(() {
          _scene = scene;
          _film = film;
          _tags = tags;
          _error = null;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _favorite() async {
    try {
      await widget.repository.setFavourite(_scene!.id, !_scene!.isFavourite);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update favorite: $error')),
        );
      }
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            LogSceneScreen(repository: widget.repository, existing: _scene),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete scene?'),
        content: const Text('This scene will be removed from your journal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.deleteScene(widget.sceneId);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete scene: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scene;
    final film = _film;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scene Details'),
        actions: [
          if (scene != null) ...[
            IconButton(
              onPressed: _favorite,
              tooltip: scene.isFavourite ? 'Remove favorite' : 'Add favorite',
              icon: Icon(
                scene.isFavourite ? Icons.favorite : Icons.favorite_border,
                color: scene.isFavourite
                    ? SceneColors.amber
                    : SceneColors.muted,
              ),
            ),
            IconButton(
              onPressed: _edit,
              tooltip: 'Edit scene',
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: _delete,
              tooltip: 'Delete scene',
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Could not load scene: $_error'))
          : SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: CinematicSceneImage(
                        sceneImagePath: scene!.imagePath,
                        posterPath: film!.poster,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 72,
                                height: 108,
                                child: Image.asset(
                                  film.poster,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    posterPlaceholder,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const Icon(Icons.movie),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      film.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${film.director} • ${film.year}',
                                      style: const TextStyle(
                                        color: SceneColors.muted,
                                      ),
                                    ),
                                    if (film.format != null)
                                      Text(
                                        film.format!,
                                        style: const TextStyle(
                                          color: SceneColors.amber,
                                        ),
                                      ),
                                    if (scene.isDraft)
                                      const Text(
                                        'DRAFT',
                                        style: TextStyle(
                                          color: SceneColors.amber,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            scene.timecode,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: SceneColors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (scene.isDemo) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Sample entry · Illustrative timecode',
                              style: TextStyle(
                                color: SceneColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            scene.synopsis,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final tag in _tags)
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
                          const SizedBox(height: 16),
                          Text(
                            'Cinematography & personal notes',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            scene.displayNotes.isEmpty
                                ? 'No notes yet.'
                                : scene.displayNotes,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            formatLoggedDate(scene.createdAt),
                            style: const TextStyle(color: SceneColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

String formatLoggedDate(DateTime timestamp) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final date = timestamp.toLocal();
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return 'Logged on ${months[date.month - 1]} ${date.day}, ${date.year} · $hour:$minute';
}
