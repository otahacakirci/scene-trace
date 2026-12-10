import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'compare/compare_select_screen.dart';
import 'cinematic_scene_image.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'data/seed_data.dart';
import 'film_details_screen.dart';

enum ExploreSort { title, yearNewest, yearOldest }

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.repository});

  final SceneStore repository;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  List<FilmSummary> _films = [];
  ExploreSort _sort = ExploreSort.title;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final films = await widget.repository.filmSummaries();
      if (!mounted) return;
      setState(() {
        _films = films;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load the film catalog.';
        _loading = false;
      });
    }
  }

  Future<void> _openFilm(FilmSummary summary) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FilmDetailsScreen(
          repository: widget.repository,
          filmId: summary.film.id,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openCompare() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CompareSelectScreen(repository: widget.repository),
      ),
    );
    if (mounted) await _load();
  }

  List<FilmSummary> get _visibleFilms {
    final query = _search.text.trim().toLowerCase();
    final result = _films.where((item) {
      final film = item.film;
      return film.title.toLowerCase().contains(query) ||
          film.director.toLowerCase().contains(query);
    }).toList();
    result.sort((a, b) {
      final titleOrder = a.film.title.toLowerCase().compareTo(
        b.film.title.toLowerCase(),
      );
      return switch (_sort) {
        ExploreSort.title => titleOrder,
        ExploreSort.yearNewest =>
          b.film.year.compareTo(a.film.year) == 0
              ? titleOrder
              : b.film.year.compareTo(a.film.year),
        ExploreSort.yearOldest =>
          a.film.year.compareTo(b.film.year) == 0
              ? titleOrder
              : a.film.year.compareTo(b.film.year),
      };
    });
    return result;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _films.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_films.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.movie_outlined,
              size: 56,
              color: SceneColors.amber,
            ),
            const SizedBox(height: 12),
            const Text('No films in the catalog yet.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }

    final visible = _visibleFilms;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // One line, shrunk if needed, so the header height never
                  // grows with large text next to the Compare button.
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Explore films',
                        maxLines: 1,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('explore-compare'),
                    onPressed: _openCompare,
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('Compare'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('explore-search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search films or directors...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${visible.length} film${visible.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: SceneColors.muted),
                    ),
                  ),
                  PopupMenuButton<ExploreSort>(
                    key: const Key('explore-sort'),
                    initialValue: _sort,
                    onSelected: (sort) => setState(() => _sort = sort),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: ExploreSort.title,
                        child: Text('Film name'),
                      ),
                      PopupMenuItem(
                        value: ExploreSort.yearNewest,
                        child: Text('Year: newest'),
                      ),
                      PopupMenuItem(
                        value: ExploreSort.yearOldest,
                        child: Text('Year: oldest'),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Sort: ${switch (_sort) {
                          ExploreSort.title => 'Name',
                          ExploreSort.yearNewest => 'Newest',
                          ExploreSort.yearOldest => 'Oldest',
                        }} ▾',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: visible.isEmpty
              ? const Center(child: Text('No films match your search.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 700 ? 4 : 2;
                      final cardWidth =
                          (constraints.maxWidth - 32 - (columns - 1) * 12) /
                          columns;
                      final metaHeight =
                          MediaQuery.textScalerOf(context).scale(120) + 16;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 12,
                          mainAxisExtent: cardWidth * 3 / 2 + metaHeight,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (_, index) => _FilmCard(
                          summary: visible[index],
                          onTap: () => _openFilm(visible[index]),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class FilmPoster extends StatelessWidget {
  const FilmPoster({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty || path == posterPlaceholder) return missingFilmArtwork;
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => missingFilmArtwork,
    );
  }
}

class _FilmCard extends StatelessWidget {
  const _FilmCard({required this.summary, required this.onTap});

  final FilmSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final film = summary.film;
    final counts = [
      if (summary.sceneCount > 0)
        '${summary.sceneCount} scene${summary.sceneCount == 1 ? '' : 's'}',
      if (summary.draftCount > 0)
        '${summary.draftCount} draft${summary.draftCount == 1 ? '' : 's'}',
    ];
    return Card(
      color: SceneColors.surface,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        key: Key('film-${film.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: FilmPoster(path: film.poster),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Text(
                        film.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${film.director} · ${film.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: SceneColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final count in counts)
                      Text(
                        count,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SceneColors.amber,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
