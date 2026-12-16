import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'empty_state.dart';
import 'scene_details_screen.dart';

enum _ProfileSceneFilter { drafts, favorites }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.repository});

  final SceneStore repository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<JournalScene> _personal = [];
  List<CollectionOverview> _collections = [];
  int _demoScenes = 0;
  int _demoCollections = 0;
  bool _loading = true;
  bool _loaded = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final entries = await widget.repository.journal();
      final collections = await widget.repository.collectionOverviews();
      if (!mounted) return;
      setState(() {
        _personal = entries.where((entry) => !entry.scene.isDemo).toList();
        _demoScenes = entries.length - _personal.length;
        _demoCollections = collections
            .where((item) => item.collection.isDemo)
            .length;
        _collections = collections
            .where((item) => !item.collection.isDemo)
            .toList();
        _loaded = true;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<void> _openScenes(
    String title,
    List<JournalScene> scenes,
    _ProfileSceneFilter filter,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ProfileSceneList(
          title: title,
          scenes: scenes,
          filter: filter,
          repository: widget.repository,
        ),
      ),
    );
    if (mounted) await _load();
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

  @override
  Widget build(BuildContext context) {
    if (_loading && !_loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load Profile.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }

    final published = _personal.where((e) => !e.scene.isDraft).toList();
    final drafts = _personal.where((e) => e.scene.isDraft).toList();
    final favorites = published.where((e) => e.scene.isFavourite).toList();
    final filmCount = published.map((e) => e.film.id).toSet().length;
    final tagCounts = <String, int>{};
    for (final entry in published) {
      for (final tag in entry.tags) {
        tagCounts.update(tag.name, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final topTags = tagCounts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'Profile',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          if (_personal.isEmpty && _collections.isEmpty)
            _panel(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.movie_outlined,
                    color: SceneColors.amber,
                    size: 36,
                  ),
                  SizedBox(height: 12),
                  Text('Your story starts with a scene.'),
                  SizedBox(height: 6),
                  Text(
                    'Save a scene in Journal to see your activity here.',
                    style: TextStyle(color: SceneColors.muted),
                  ),
                ],
              ),
            ),
          if (_personal.isEmpty && _collections.isEmpty)
            const SizedBox(height: 20),
          _sectionTitle('YOUR ACTIVITY'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final statWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _stat(
                    'Published scenes',
                    published.length,
                    Icons.movie_outlined,
                    width: statWidth,
                  ),
                  _stat(
                    'Drafts',
                    drafts.length,
                    Icons.edit_note_outlined,
                    width: statWidth,
                    onTap: drafts.isEmpty
                        ? null
                        : () => _openScenes(
                            'Drafts',
                            drafts,
                            _ProfileSceneFilter.drafts,
                          ),
                  ),
                  _stat(
                    'Films with scenes',
                    filmCount,
                    Icons.local_movies_outlined,
                    width: statWidth,
                  ),
                  _stat(
                    'Favorite scenes',
                    favorites.length,
                    Icons.favorite_border,
                    width: statWidth,
                    onTap: favorites.isEmpty
                        ? null
                        : () => _openScenes(
                            'Favorite scenes',
                            favorites,
                            _ProfileSceneFilter.favorites,
                          ),
                  ),
                  _stat(
                    'Collections',
                    _collections.length,
                    Icons.video_library_outlined,
                    width: statWidth,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          _sectionTitle('MOST USED EMOTIONS'),
          const SizedBox(height: 12),
          if (topTags.isEmpty)
            const Text(
              'No emotion tags in your scenes yet.',
              style: TextStyle(color: SceneColors.muted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in topTags.take(5))
                  Chip(label: Text('${tag.key}  ${tag.value}')),
              ],
            ),
          const SizedBox(height: 28),
          if (favorites.isNotEmpty) ...[
            _sceneSection(
              'Favorite scenes',
              favorites,
              _ProfileSceneFilter.favorites,
            ),
            const SizedBox(height: 24),
          ],
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.phonelink_lock_outlined,
                      color: SceneColors.amber,
                    ),
                    SizedBox(width: 10),
                    Text('Stored on this device'),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your scenes and collections are saved locally and work offline.',
                  style: TextStyle(color: SceneColors.muted),
                ),
                if (_demoScenes > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    '$_demoScenes sample scene${_demoScenes == 1 ? '' : 's'} '
                    '${_demoScenes == 1 ? 'is' : 'are'} available in Journal. '
                    'Sample scenes and collections are excluded from your activity.',
                    style: const TextStyle(color: SceneColors.muted),
                  ),
                ],
                if (_demoCollections > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    '$_demoCollections sample collection${_demoCollections == 1 ? '' : 's'} '
                    '${_demoCollections == 1 ? 'is' : 'are'} available in Collections.',
                    style: const TextStyle(color: SceneColors.muted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String label) => Text(
    label,
    style: const TextStyle(
      color: SceneColors.amber,
      fontSize: 12,
      fontWeight: FontWeight.bold,
      letterSpacing: 1.2,
    ),
  );

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: SceneColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    child: child,
  );

  Widget _stat(
    String label,
    int count,
    IconData icon, {
    required double width,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      width: width,
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          key: Key('profile-stat-$label'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: SceneColors.amber, size: 22),
                    const Spacer(),
                    if (onTap != null)
                      const Icon(
                        Icons.chevron_right,
                        color: SceneColors.amber,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '$count',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: SceneColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(color: SceneColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sceneSection(
    String title,
    List<JournalScene> scenes,
    _ProfileSceneFilter filter,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: _sectionTitle(title.toUpperCase())),
          TextButton(
            onPressed: () => _openScenes(title, scenes, filter),
            child: const Text('View all'),
          ),
        ],
      ),
      for (final entry in scenes.take(2))
        _sceneTile(entry, () => _openScene(entry)),
    ],
  );
}

Widget _sceneTile(JournalScene entry, VoidCallback onTap) => Card(
  color: SceneColors.surface,
  child: ListTile(
    onTap: onTap,
    title: Text(entry.film.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      entry.scene.synopsis,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: const Icon(Icons.chevron_right, color: SceneColors.amber),
  ),
);

class _ProfileSceneList extends StatefulWidget {
  const _ProfileSceneList({
    required this.title,
    required this.scenes,
    required this.filter,
    required this.repository,
  });
  final String title;
  final List<JournalScene> scenes;
  final _ProfileSceneFilter filter;
  final SceneStore repository;

  @override
  State<_ProfileSceneList> createState() => _ProfileSceneListState();
}

class _ProfileSceneListState extends State<_ProfileSceneList> {
  late List<JournalScene> _scenes = widget.scenes;

  Future<void> _open(JournalScene entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SceneDetailsScreen(
          repository: widget.repository,
          sceneId: entry.scene.id,
        ),
      ),
    );
    if (!mounted) return;
    try {
      final all = await widget.repository.journal();
      if (!mounted) return;
      setState(
        () => _scenes = all
            .where(
              (item) =>
                  !item.scene.isDemo &&
                  (widget.filter == _ProfileSceneFilter.drafts
                      ? item.scene.isDraft
                      : !item.scene.isDraft && item.scene.isFavourite),
            )
            .toList(),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not refresh scenes.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: _scenes.isEmpty
        ? const EmptyState(
            icon: Icons.movie_filter_outlined,
            title: 'No scenes here yet.',
            subtitle: 'Scenes you log or favorite will show up here.',
            compact: true,
          )
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _scenes.length,
            itemBuilder: (_, index) {
              final entry = _scenes[index];
              return _sceneTile(entry, () => _open(entry));
            },
          ),
  );
}
