import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../data/scene_repository.dart';
import '../empty_state.dart';
import '../explore_screen.dart' show FilmPoster;
import 'compare_data.dart';
import 'compare_engine.dart';
import 'compare_story_screen.dart';

/// Pick 2 to 5 films, then play the comparison story.
class CompareSelectScreen extends StatefulWidget {
  const CompareSelectScreen({
    super.key,
    required this.repository,
    this.initialFilmId,
  });

  final SceneStore repository;

  /// Pre-selected when opened from a film's details.
  final int? initialFilmId;

  @override
  State<CompareSelectScreen> createState() => _CompareSelectScreenState();
}

class _CompareSelectScreenState extends State<CompareSelectScreen> {
  final _search = TextEditingController();
  final List<int> _selected = [];
  List<CompareFilm> _films = [];
  bool _mineOnly = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(initial: true);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final films = await loadCompareCatalog(widget.repository);
      if (!mounted) return;
      setState(() {
        _films = films;
        _loading = false;
        final ids = {
          for (final f in films)
            if (f.canCompare) f.id,
        };
        _selected.removeWhere((id) => !ids.contains(id));
        final first = widget.initialFilmId;
        if (initial && first != null && ids.contains(first)) {
          _selected.add(first);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your films.';
        _loading = false;
      });
    }
  }

  void _toggle(CompareFilm film) {
    if (!film.canCompare) return;
    setState(() {
      if (_selected.contains(film.id)) {
        _selected.remove(film.id);
      } else if (_selected.length >= maxCompareFilms) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('You can compare up to $maxCompareFilms films.'),
            ),
          );
      } else {
        _selected.add(film.id);
      }
    });
  }

  Future<void> _compare() async {
    // Drop the search focus, or the keyboard pops up again on return.
    FocusScope.of(context).unfocus();
    final byId = {for (final f in _films) f.id: f};
    await Navigator.of(context).push<void>(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, _, _) => CompareStoryScreen(
          repository: widget.repository,
          films: [for (final id in _selected) byId[id]!],
          catalog: _films,
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    // Scenes may have been logged from the story.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final mine = _films.where((f) => f.isYours).length;
    final visible = _films
        .where(
          (f) =>
              (!_mineOnly || f.isYours) &&
              (f.title.toLowerCase().contains(query) ||
                  f.director.toLowerCase().contains(query)),
        )
        .toList();
    final n = _selected.length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Compare films'),
      ),
      body: _loading && _films.isEmpty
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
          // One scroll view: with large text the search and filters scroll
          // away with the grid instead of squeezing it.
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 700 ? 4 : 2;
                final cardWidth =
                    (constraints.maxWidth - 32 - (columns - 1) * 12) / columns;
                final metaHeight =
                    MediaQuery.textScalerOf(context).scale(120) + 16;
                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search films or directors...',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('All films'),
                              selected: !_mineOnly,
                              onSelected: (_) =>
                                  setState(() => _mineOnly = false),
                            ),
                            ChoiceChip(
                              key: const Key('compare-mine-only'),
                              label: const Text('My scenes only'),
                              selected: _mineOnly,
                              onSelected: (_) =>
                                  setState(() => _mineOnly = true),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Text(
                          _mineOnly
                              ? '${visible.length} films with your scenes'
                              : '${visible.length} films · $mine with your scenes',
                          style: const TextStyle(color: SceneColors.muted),
                        ),
                      ),
                    ),
                    if (visible.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: _mineOnly && mine == 0
                              ? Icons.compare_arrows
                              : Icons.search_off_outlined,
                          title: _mineOnly && mine == 0
                              ? 'No personal scenes yet.'
                              : 'No matching films.',
                          subtitle: _mineOnly && mine == 0
                              ? 'Log a scene to compare your own feelings.'
                              : 'Try searching for another title or director.',
                          compact: true,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 12,
                                mainAxisExtent: cardWidth * 3 / 2 + metaHeight,
                              ),
                          itemCount: visible.length,
                          itemBuilder: (_, i) => _SelectableFilmCard(
                            film: visible[i],
                            selected: _selected.contains(visible[i].id),
                            onTap: () => _toggle(visible[i]),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: SceneColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  n == 0
                      ? 'Select 2 to $maxCompareFilms films'
                      : n == 1
                      ? '1 selected · pick 1 more'
                      : '$n selected',
                  style: const TextStyle(color: SceneColors.muted),
                ),
              ),
              FilledButton.icon(
                key: const Key('compare-go'),
                onPressed: n >= 2 ? _compare : null,
                icon: const Icon(Icons.compare_arrows),
                label: const Text('Compare'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableFilmCard extends StatelessWidget {
  const _SelectableFilmCard({
    required this.film,
    required this.selected,
    required this.onTap,
  });

  final CompareFilm film;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = film.canCompare;
    final status = film.isMine
        ? film.sceneLabel
        : enabled
        ? 'Reference profile'
        : 'No emotion data yet';
    final card = Card(
      color: SceneColors.surface,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: selected
            ? const BorderSide(color: SceneColors.amber, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        key: Key('compare-film-${film.id}'),
        onTap: enabled ? onTap : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FilmPoster(path: film.poster),
                  if (selected)
                    const Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: SceneColors.amberStrong,
                        child: Icon(
                          Icons.check,
                          size: 18,
                          color: Color(0xFF472A00),
                        ),
                      ),
                    ),
                ],
              ),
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
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: film.isYours
                            ? SceneColors.amber
                            : SceneColors.muted,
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
    return enabled ? card : Opacity(opacity: 0.4, child: card);
  }
}
