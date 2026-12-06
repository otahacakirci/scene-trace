import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'cinematic_scene_image.dart';
import 'collection_details_screen.dart';
import 'collection_name_dialog.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key, required this.repository});

  final SceneStore repository;

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  List<CollectionOverview> _collections = [];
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
      final collections = await widget.repository.collectionOverviews();
      if (!mounted) return;
      setState(() {
        _collections = collections;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load collections.';
        _loading = false;
      });
    }
  }

  Future<void> _open(int id) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CollectionDetailsScreen(
          repository: widget.repository,
          collectionId: id,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _create() async {
    final name = await showCollectionNameDialog(
      context,
      existingNames: _collections.map((item) => item.collection.name),
    );
    if (name == null) return;
    try {
      final id = await widget.repository.addCollection(name);
      if (!mounted) return;
      await _load();
      if (mounted) await _open(id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create collection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _collections.isEmpty) {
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
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'Collections',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_collections.length} collection${_collections.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: SceneColors.muted),
                ),
              ),
              FilledButton.icon(
                key: const Key('new-collection'),
                onPressed: _create,
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_collections.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Column(
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    size: 56,
                    color: SceneColors.amber,
                  ),
                  SizedBox(height: 16),
                  Text('No collections yet.'),
                  SizedBox(height: 8),
                  Text(
                    'Create one to keep related scenes together.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: SceneColors.muted),
                  ),
                ],
              ),
            ),
          for (final item in _collections)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _CollectionCard(
                overview: item,
                onTap: () => _open(item.collection.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.overview, required this.onTap});

  final CollectionOverview overview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final collection = overview.collection;
    return Card(
      margin: EdgeInsets.zero,
      color: SceneColors.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('collection-${collection.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: overview.coverPosterPath == null
                  ? const ColoredBox(
                      color: SceneColors.surfaceHigh,
                      child: Center(
                        child: Icon(
                          Icons.video_library_outlined,
                          size: 60,
                          color: SceneColors.amber,
                        ),
                      ),
                    )
                  : CinematicSceneImage(
                      sceneImagePath: overview.coverScenePath,
                      posterPath: overview.coverPosterPath!,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          collection.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${overview.sceneCount} scene${overview.sceneCount == 1 ? '' : 's'}'
                          '${overview.draftCount == 0 ? '' : ' · ${overview.draftCount} draft${overview.draftCount == 1 ? '' : 's'}'}',
                          style: const TextStyle(color: SceneColors.amber),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: SceneColors.muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
