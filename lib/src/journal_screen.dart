import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'collections_screen.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'explore_screen.dart';
import 'film_details_screen.dart';
import 'log_scene_screen.dart';
import 'profile_screen.dart';
import 'scene_card.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.repository});

  final SceneStore repository;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  static const _tabs = [
    ('Journal', Icons.movie_outlined, Icons.movie),
    ('Explore', Icons.explore_outlined, Icons.explore),
    ('Collections', Icons.video_library_outlined, Icons.video_library),
    ('Profile', Icons.person_outline, Icons.person),
  ];

  final _journalSearch = TextEditingController();
  final _draftSearch = TextEditingController();
  final _journalTags = <int>{};
  final _draftTags = <int>{};
  TextEditingController get _search =>
      _showDrafts ? _draftSearch : _journalSearch;
  Set<int> get _selectedTags => _showDrafts ? _draftTags : _journalTags;
  String _requestedQuery = '';
  Set<int> _requestedTags = const {};
  Timer? _debounce;
  int _selectedTab = 0;
  bool _showDrafts = false;
  int _requestId = 0;
  bool _loading = true;
  String? _error;
  JournalSort _sort = JournalSort.recent;
  List<JournalScene> _entries = [];
  List<EmotionTag> _tags = [];
  Map<int, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _journalSearch.dispose();
    _draftSearch.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _debounce?.cancel();
    final requestId = ++_requestId;
    _requestedQuery = _search.text.trim();
    _requestedTags = Set.of(_selectedTags);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.repository.journal(
        query: _requestedQuery,
        tagIds: _requestedTags,
        sort: _sort,
      );
      final tags = await widget.repository.tags();
      final counts = await widget.repository.tagCounts();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _entries = entries;
        _tags = tags;
        _counts = counts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openLogScene() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogSceneScreen(repository: widget.repository),
      ),
    );
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _openFilm(Film film) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FilmDetailsScreen(
          repository: widget.repository,
          filmId: film.id,
          drafts: _showDrafts,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _toggleFavourite(JournalScene entry) async {
    try {
      await widget.repository.setFavourite(
        entry.scene.id,
        !entry.scene.isFavourite,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update favorite: $error')),
        );
      }
    }
  }

  void _switchJournalView() {
    _debounce?.cancel();
    var needsLoad = false;
    setState(() {
      _showDrafts = !_showDrafts;
      needsLoad =
          _search.text.trim() != _requestedQuery ||
          !setEquals(_selectedTags, _requestedTags);
      if (needsLoad) _entries = [];
    });
    if (needsLoad) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _selectedTab == 0
          ? AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SceneTrace',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'FILM SCENE JOURNAL',
                    style: TextStyle(
                      color: SceneColors.amber,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton.icon(
                  key: const Key('journal-drafts-toggle'),
                  onPressed: _switchJournalView,
                  icon: Icon(_showDrafts ? Icons.arrow_back : Icons.edit_note),
                  label: Text(_showDrafts ? 'Journal' : 'Drafts'),
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      body: SafeArea(
        child: _selectedTab == 0
            ? _journalBody()
            : _selectedTab == 1
            ? ExploreScreen(repository: widget.repository)
            : _selectedTab == 2
            ? CollectionsScreen(repository: widget.repository)
            : ProfileScreen(repository: widget.repository),
      ),
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton(
              onPressed: _openLogScene,
              tooltip: 'Log a scene',
              backgroundColor: SceneColors.amberStrong,
              foregroundColor: const Color(0xFF472A00),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (index) {
          if (index == _selectedTab) return;
          setState(() {
            _selectedTab = index;
            if (index != 0) _showDrafts = false;
          });
          if (index == 0) _load();
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: SceneColors.surface,
        selectedItemColor: SceneColors.amber,
        unselectedItemColor: SceneColors.muted,
        items: [
          for (final tab in _tabs)
            BottomNavigationBarItem(
              icon: Icon(tab.$2),
              activeIcon: Icon(tab.$3),
              label: tab.$1,
            ),
        ],
      ),
    );
  }

  Widget _journalBody() {
    if (_loading && _entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load your journal.'),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final visibleEntries = _entries
        .where((item) => item.scene.isDraft == _showDrafts)
        .toList();
    final films = <int, List<JournalScene>>{};
    for (final entry in visibleEntries) {
      films.putIfAbsent(entry.film.id, () => []).add(entry);
    }
    if (!_showDrafts &&
        _entries.isEmpty &&
        _search.text.isEmpty &&
        _selectedTags.isEmpty &&
        _counts.values.every((n) => n == 0)) {
      return _JournalEmptyState(onAddScene: _openLogScene);
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              hintText: _showDrafts
                  ? 'Search your drafts...'
                  : 'Search your journal...',
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 250), _load);
            },
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('All'),
                  selected: _selectedTags.isEmpty,
                  onSelected: (_) {
                    setState(_selectedTags.clear);
                    _load();
                  },
                ),
              ),
              for (final tag in _tags)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('${tag.name} ${_counts[tag.id] ?? 0}'),
                    selected: _selectedTags.contains(tag.id),
                    onSelected: (selected) {
                      setState(() {
                        selected
                            ? _selectedTags.add(tag.id)
                            : _selectedTags.remove(tag.id);
                      });
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${visibleEntries.length} ${_showDrafts ? 'draft' : 'scene log'}${visibleEntries.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: SceneColors.muted),
                ),
              ),
              PopupMenuButton<JournalSort>(
                initialValue: _sort,
                onSelected: (value) {
                  setState(() => _sort = value);
                  _load();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: JournalSort.recent,
                    child: Text('Date: recent'),
                  ),
                  PopupMenuItem(
                    value: JournalSort.film,
                    child: Text('Film name'),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Sort: ${switch (_sort) {
                      JournalSort.recent => 'Recent',
                      JournalSort.film => 'Film',
                      JournalSort.timecode => 'Timecode',
                    }} ▾',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: visibleEntries.isEmpty
              ? Center(
                  child: Text(
                    _search.text.isNotEmpty || _selectedTags.isNotEmpty
                        ? 'No scenes match your search or filters.'
                        : _showDrafts
                        ? 'No drafts yet.'
                        : 'No journal entries yet.',
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    children: [
                      _GroupTitle(_showDrafts ? 'Drafts' : 'Journal'),
                      for (final group in films.values)
                        SceneCard(
                          key: Key('journal-film-${group.first.film.id}'),
                          entry: group.first,
                          onTap: () => _openFilm(group.first.film),
                          onFavorite: () => _toggleFavourite(group.first),
                          footer: group.length > 1
                              ? Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${group.length} ${_showDrafts ? 'drafts' : 'scenes'}',
                                        style: const TextStyle(
                                          color: SceneColors.amber,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right,
                                        color: SceneColors.amber,
                                      ),
                                    ],
                                  ),
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: SceneColors.amber, fontWeight: FontWeight.bold),
    ),
  );
}

class _JournalEmptyState extends StatelessWidget {
  const _JournalEmptyState({required this.onAddScene});
  final VoidCallback onAddScene;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.movie_filter_outlined,
            size: 64,
            color: SceneColors.amber,
          ),
          const SizedBox(height: 24),
          Text(
            'Your journal starts here',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Keep the film moments that stay with you, one scene at a time.',
            textAlign: TextAlign.center,
            style: TextStyle(color: SceneColors.muted),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAddScene,
            icon: const Icon(Icons.add),
            label: const Text('Log a scene'),
          ),
        ],
      ),
    ),
  );
}
