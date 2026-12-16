import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'compare/compare_select_screen.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'empty_state.dart';
import 'explore_screen.dart';
import 'log_scene_screen.dart';
import 'scene_card.dart';
import 'scene_details_screen.dart';

class FilmDetailsScreen extends StatefulWidget {
  const FilmDetailsScreen({
    super.key,
    required this.repository,
    required this.filmId,
    this.drafts = false,
  });

  final SceneStore repository;
  final int filmId;
  final bool drafts;

  @override
  State<FilmDetailsScreen> createState() => _FilmDetailsScreenState();
}

class _FilmDetailsScreenState extends State<FilmDetailsScreen> {
  Film? _film;
  List<JournalScene> _scenes = [];
  bool _loading = true;
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final film = await widget.repository.filmById(widget.filmId);
      if (film == null) throw StateError('Film no longer exists');
      final scenes = await widget.repository.scenesForFilm(widget.filmId);
      if (!mounted) return;
      setState(() {
        _film = film;
        _scenes = scenes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this film.';
        _loading = false;
      });
    }
  }

  Future<void> _openScene(JournalScene entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SceneDetailsScreen(
          repository: widget.repository,
          sceneId: entry.scene.id,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _logScene(Film film) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LogSceneScreen(repository: widget.repository, initialFilm: film),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _toggleFavourite(JournalScene entry) async {
    try {
      await widget.repository.setFavourite(
        entry.scene.id,
        !entry.scene.isFavourite,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update favorite.')),
      );
    }
  }

  Future<void> _deleteFilm(Film film) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete film?'),
        content: Text('Remove ${film.title} from your film library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      final deleted = await widget.repository.deleteUnusedFilm(film.id);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (deleted) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This film could not be removed.')),
        );
        await _load();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this film.')),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final film = _film;
    final entries = _scenes
        .where((entry) => entry.scene.isDraft == widget.drafts)
        .toList();
    final entryLabel = widget.drafts ? 'draft' : 'scene';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Film Details'),
        actions: [
          if (film != null && !widget.drafts && _error == null)
            IconButton(
              key: const Key('film-compare'),
              tooltip: 'Compare with other films',
              icon: const Icon(Icons.compare_arrows),
              onPressed: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CompareSelectScreen(
                      repository: widget.repository,
                      initialFilmId: film.id,
                    ),
                  ),
                );
                if (mounted) await _load();
              },
            ),
          if (film != null &&
              film.seedKey == null &&
              _scenes.isEmpty &&
              !_loading &&
              _error == null)
            IconButton(
              tooltip: 'Delete film',
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleting ? null : () => _deleteFilm(film),
            ),
        ],
      ),
      body: _loading && film == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: SceneColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 116,
                            height: 174,
                            child: FilmPoster(path: film!.poster),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                film.title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              Text('${film.year} · ${film.director}'),
                              if (film.runtimeMinutes != null) ...[
                                const SizedBox(height: 8),
                                Text('${film.runtimeMinutes} min'),
                              ],
                              if (film.format != null) ...[
                                const SizedBox(height: 8),
                                Text(film.format!),
                              ],
                              const SizedBox(height: 12),
                              Text(
                                '${entries.length} $entryLabel${entries.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: SceneColors.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_loading) const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _deleting ? null : () => _logScene(film),
                      icon: const Icon(Icons.add),
                      label: const Text('Log a scene for this film'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (entries.isEmpty)
                    EmptyState(
                      icon: widget.drafts
                          ? Icons.edit_note_outlined
                          : Icons.movie_filter_outlined,
                      title: widget.drafts
                          ? 'No drafts for this film.'
                          : 'No scenes logged for this film yet.',
                      subtitle: widget.drafts
                          ? 'Draft scenes saved for this film will appear here.'
                          : 'Tap above to log a memorable moment from this film.',
                      compact: true,
                    ),
                  if (entries.isNotEmpty) ...[
                    Text(
                      widget.drafts ? 'Drafts' : 'Scenes',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: SceneColors.amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final entry in entries)
                      SceneCard(
                        key: Key('film-scene-${entry.scene.id}'),
                        entry: entry,
                        onTap: () => _openScene(entry),
                        onFavorite: () => _toggleFavourite(entry),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}
