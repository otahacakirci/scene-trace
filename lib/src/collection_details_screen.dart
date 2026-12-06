import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'cinematic_scene_image.dart';
import 'collection_name_dialog.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'scene_card.dart';
import 'scene_details_screen.dart';

class CollectionDetailsScreen extends StatefulWidget {
  const CollectionDetailsScreen({
    super.key,
    required this.repository,
    required this.collectionId,
  });

  final SceneStore repository;
  final int collectionId;

  @override
  State<CollectionDetailsScreen> createState() =>
      _CollectionDetailsScreenState();
}

class _CollectionDetailsScreenState extends State<CollectionDetailsScreen> {
  CollectionOverview? _overview;
  List<JournalScene> _entries = [];
  bool _loading = true;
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
      final overviews = await widget.repository.collectionOverviews();
      final overview = overviews.firstWhere(
        (item) => item.collection.id == widget.collectionId,
      );
      final entries = await widget.repository.collectionScenes(
        widget.collectionId,
      );
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this collection.';
        _loading = false;
      });
    }
  }

  Future<void> _addScenes() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _CollectionScenePicker(
          repository: widget.repository,
          collectionId: widget.collectionId,
        ),
      ),
    );
    if (added == true && mounted) await _load();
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

  Future<void> _removeScene(JournalScene entry) async {
    try {
      await widget.repository.removeSceneFromCollection(
        widget.collectionId,
        entry.scene.id,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Scene removed from collection.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await widget.repository.addScenesToCollection(
                widget.collectionId,
                {entry.scene.id},
              );
              if (mounted) await _load();
            },
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not remove scene.')));
    }
  }

  Future<void> _rename() async {
    final overview = _overview;
    if (overview == null) return;
    final overviews = await widget.repository.collectionOverviews();
    if (!mounted) return;
    final name = await showCollectionNameDialog(
      context,
      initialName: overview.collection.name,
      existingNames: overviews.map((item) => item.collection.name),
    );
    if (name == null || name == overview.collection.name) return;
    try {
      await widget.repository.renameCollection(widget.collectionId, name);
      if (mounted) await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not rename collection.')),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete collection?'),
        content: const Text(
          'Scenes will stay in your journal. Only this collection will be removed.',
        ),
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
    if (confirmed != true) return;
    try {
      await widget.repository.deleteCollection(widget.collectionId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete collection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final published = _entries.where((entry) => !entry.scene.isDraft).toList();
    final drafts = _entries.where((entry) => entry.scene.isDraft).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _overview?.collection.name ?? 'Collection',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_overview != null)
            PopupMenuButton<String>(
              tooltip: 'Collection options',
              onSelected: (action) =>
                  action == 'rename' ? _rename() : _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
      body: _loading && _overview == null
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Text(
                    '${published.length} scene${published.length == 1 ? '' : 's'}'
                    '${drafts.isEmpty ? '' : ' · ${drafts.length} draft${drafts.length == 1 ? '' : 's'}'}',
                    style: const TextStyle(color: SceneColors.muted),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('add-collection-scenes'),
                      onPressed: _addScenes,
                      icon: const Icon(Icons.add),
                      label: const Text('Add scenes'),
                    ),
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  const SizedBox(height: 24),
                  if (_entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(
                        child: Text('No scenes in this collection yet.'),
                      ),
                    ),
                  if (published.isNotEmpty) ...[
                    _SectionHeading('Scenes'),
                    for (final entry in published) _sceneItem(entry),
                  ],
                  if (drafts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _SectionHeading('Drafts'),
                    for (final entry in drafts) _sceneItem(entry),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _sceneItem(JournalScene entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      SceneCard(
        entry: entry,
        onTap: () => _openScene(entry),
        onFavorite: () => _toggleFavourite(entry),
      ),
      TextButton.icon(
        onPressed: () => _removeScene(entry),
        icon: const Icon(Icons.remove_circle_outline, size: 18),
        label: const Text('Remove from collection'),
      ),
      const SizedBox(height: 16),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(color: SceneColors.amber, fontWeight: FontWeight.bold),
    ),
  );
}

class _CollectionScenePicker extends StatefulWidget {
  const _CollectionScenePicker({
    required this.repository,
    required this.collectionId,
  });

  final SceneStore repository;
  final int collectionId;

  @override
  State<_CollectionScenePicker> createState() => _CollectionScenePickerState();
}

class _CollectionScenePickerState extends State<_CollectionScenePicker> {
  final _search = TextEditingController();
  final _selected = <int>{};
  List<JournalScene> _available = [];
  bool _loading = true;
  bool _saving = false;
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
      final entries = await widget.repository.journal();
      final currentIds = await widget.repository.collectionSceneIds(
        widget.collectionId,
      );
      if (!mounted) return;
      setState(() {
        _available = entries
            .where((entry) => !currentIds.contains(entry.scene.id))
            .toList();
        _selected.removeWhere(
          (sceneId) => !_available.any((entry) => entry.scene.id == sceneId),
        );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load scenes.';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_selected.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.repository.addScenesToCollection(
        widget.collectionId,
        _selected,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not add scenes.')));
      setState(() => _saving = false);
    }
  }

  List<JournalScene> get _visible {
    final query = _search.text.trim().toLowerCase();
    return _available
        .where(
          (entry) =>
              entry.film.title.toLowerCase().contains(query) ||
              entry.film.director.toLowerCase().contains(query) ||
              entry.scene.synopsis.toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(title: const Text('Add scenes')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                key: const Key('collection-scene-search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search your scenes...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : visible.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _available.isEmpty
                              ? 'All journal scenes are already here. Log a new scene to add more.'
                              : 'No scenes match your search.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final entry = visible[index];
                        final selected = _selected.contains(entry.scene.id);
                        return ListTile(
                          key: Key('pick-scene-${entry.scene.id}'),
                          onTap: () => setState(() {
                            selected
                                ? _selected.remove(entry.scene.id)
                                : _selected.add(entry.scene.id);
                          }),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              width: 56,
                              height: 56,
                              child: CinematicSceneImage(
                                sceneImagePath: entry.scene.imagePath,
                                posterPath: entry.film.poster,
                              ),
                            ),
                          ),
                          title: Text(
                            entry.film.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${entry.scene.isDraft ? 'DRAFT · ' : ''}${entry.scene.timecode} · ${entry.scene.synopsis}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Checkbox(
                            value: selected,
                            onChanged: (_) => setState(() {
                              selected
                                  ? _selected.remove(entry.scene.id)
                                  : _selected.add(entry.scene.id);
                            }),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('confirm-collection-scenes'),
                  onPressed: _selected.isEmpty || _saving ? null : _save,
                  child: Text(
                    _saving
                        ? 'Adding...'
                        : 'Add ${_selected.length} scene${_selected.length == 1 ? '' : 's'}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
