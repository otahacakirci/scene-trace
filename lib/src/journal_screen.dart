import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'collections_screen.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'explore_screen.dart';
import 'log_scene_screen.dart';
import 'scene_card.dart';
import 'scene_details_screen.dart';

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

  final _search = TextEditingController();
  final _selectedTags = <int>{};
  Timer? _debounce;
  int _selectedTab = 0;
  int _exploreRevision = 0;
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
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.repository.journal(
        query: _search.text,
        tagIds: _selectedTags,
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
      setState(() => _exploreRevision++);
      await _load();
    }
  }

  Future<void> _openDetails(JournalScene entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SceneDetailsScreen(
          repository: widget.repository,
          sceneId: entry.scene.id,
        ),
      ),
    );
    await _load();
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
            )
          : null,
      body: SafeArea(
        child: _selectedTab == 0
            ? _journalBody()
            : _selectedTab == 1
            ? ExploreScreen(
                key: ValueKey(_exploreRevision),
                repository: widget.repository,
              )
            : _selectedTab == 2
            ? CollectionsScreen(repository: widget.repository)
            : Center(
                child: Text(
                  _tabs[_selectedTab].$1,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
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
        onTap: (index) => setState(() => _selectedTab = index),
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
    if (_entries.isEmpty &&
        _search.text.isEmpty &&
        _selectedTags.isEmpty &&
        _counts.values.every((n) => n == 0)) {
      return _JournalEmptyState(onAddScene: _openLogScene);
    }
    final drafts = _entries.where((item) => item.scene.isDraft).toList();
    final published = _entries.where((item) => !item.scene.isDraft).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _search,
            decoration: const InputDecoration(
              hintText: 'Search your journal...',
              prefixIcon: Icon(Icons.search),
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
                  '${_entries.length} scene log${_entries.length == 1 ? '' : 's'}',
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
                  PopupMenuItem(
                    value: JournalSort.timecode,
                    child: Text('Timecode'),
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
          child: _entries.isEmpty
              ? const Center(
                  child: Text('No scenes match your search or filters.'),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    children: [
                      if (drafts.isNotEmpty) ...[
                        const _GroupTitle('Drafts'),
                        for (final entry in drafts)
                          SceneCard(
                            entry: entry,
                            onTap: () => _openDetails(entry),
                            onFavorite: () => _toggleFavourite(entry),
                          ),
                      ],
                      if (published.isNotEmpty) ...[
                        const _GroupTitle('Journal'),
                        for (final entry in published)
                          SceneCard(
                            entry: entry,
                            onTap: () => _openDetails(entry),
                            onFavorite: () => _toggleFavourite(entry),
                          ),
                      ],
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
