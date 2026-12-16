import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/collections_screen.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';

class CollectionStore extends Fake implements SceneStore {
  CollectionStore() {
    collectionNames[1] = 'Favorites';
  }

  final collectionNames = <int, String>{};
  final links = <int, Set<int>>{};
  int nextCollectionId = 2;
  bool sceneExists = true;
  bool draftExists = true;
  bool failOverviews = false;

  final film = const Film(
    id: 1,
    title: 'Blade Runner 2049',
    director: 'Denis Villeneuve',
    year: 2017,
    runtimeMinutes: 164,
    format: null,
    poster: 'assets/images/posters/blade_runner_2049.webp',
    seedKey: null,
  );

  late final entry = JournalScene(
    scene: SceneEntry(
      id: 1,
      filmId: 1,
      timecode: '01:00:00',
      synopsis: 'A quiet scene',
      notes: '',
      primaryTagId: null,
      isFavourite: false,
      isDraft: false,
      createdAt: DateTime(2026),
      imagePath: null,
      isDemo: false,
      seedKey: null,
    ),
    film: film,
    tags: const [],
  );

  late final draftEntry = JournalScene(
    scene: SceneEntry(
      id: 2,
      filmId: 1,
      timecode: '00:02:00',
      synopsis: 'Draft scene',
      notes: '',
      primaryTagId: null,
      isFavourite: false,
      isDraft: true,
      createdAt: DateTime(2026),
      imagePath: null,
      isDemo: false,
      seedKey: null,
    ),
    film: film,
    tags: const [],
  );

  @override
  Future<List<CollectionOverview>> collectionOverviews() async {
    if (failOverviews) throw StateError('database error');
    return [
      for (final id in collectionNames.keys)
        CollectionOverview(
          collection: SceneCollection(
            id: id,
            name: collectionNames[id]!,
            isDemo: false,
            seedKey: null,
          ),
          sceneCount: links[id]?.length ?? 0,
          draftCount: 0,
          coverScenePath: null,
          coverPosterPath: null,
        ),
    ];
  }

  @override
  Future<SceneCollection?> collectionById(int id) async =>
      collectionNames[id] == null
      ? null
      : SceneCollection(
          id: id,
          name: collectionNames[id]!,
          isDemo: false,
          seedKey: null,
        );

  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async => [if (sceneExists) entry, if (draftExists) draftEntry];

  @override
  Future<List<JournalScene>> collectionScenes(int collectionId) async =>
      links[collectionId]?.contains(1) == true ? [entry] : [];

  @override
  Future<Set<int>> collectionSceneIds(int collectionId) async => {
    ...?links[collectionId],
  };

  @override
  Future<int> addCollection(String name) async {
    final id = nextCollectionId++;
    collectionNames[id] = name;
    return id;
  }

  @override
  Future<void> renameCollection(int id, String name) async {
    collectionNames[id] = name;
  }

  @override
  Future<void> deleteCollection(int id) async {
    collectionNames.remove(id);
    links.remove(id);
  }

  @override
  Future<void> addScenesToCollection(
    int collectionId,
    Set<int> sceneIds,
  ) async {
    if (!collectionNames.containsKey(collectionId) || !sceneExists) {
      throw StateError('Collection or scene missing');
    }
    links.putIfAbsent(collectionId, () => {}).addAll(sceneIds);
  }

  @override
  Future<void> removeSceneFromCollection(int collectionId, int sceneId) async {
    links[collectionId]?.remove(sceneId);
  }
}

void main() {
  testWidgets('Create, rename, and delete a collection', (tester) async {
    final store = CollectionStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Favorites'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-collection')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('collection-name')),
      'Night shots',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Night shots'), findsOneWidget);
    expect(find.text('No scenes in this collection yet.'), findsOneWidget);

    await tester.tap(find.byTooltip('Collection options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('collection-name')),
      'Blue hour',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Blue hour'), findsOneWidget);

    await tester.tap(find.byTooltip('Collection options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Scenes will stay'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(store.collectionNames.values, isNot(contains('Blue hour')));
    expect(find.text('Favorites'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Add and remove a journal scene', (tester) async {
    final store = CollectionStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collection-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-collection-scenes')));
    await tester.pumpAndSettle();
    expect(find.text('Draft scene'), findsNothing);
    await tester.tap(find.byKey(const Key('pick-scene-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-collection-scenes')));
    await tester.pumpAndSettle();
    expect(store.links[1], contains(1));
    expect(find.text('A quiet scene'), findsOneWidget);

    final remove = find.text('Remove from collection');
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(store.links[1], isEmpty);
    expect(find.text('No scenes in this collection yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Undo handles a collection removed after the scene', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = CollectionStore()..links[1] = {1};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collection-1')));
    await tester.pumpAndSettle();
    final remove = find.text('Remove from collection');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pump();
    store.collectionNames.remove(1);
    tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Could not restore scene.'), findsOneWidget);
    expect(store.links[1], isEmpty);
  });

  testWidgets('Undo handles a scene deleted after removal', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = CollectionStore()..links[1] = {1};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collection-1')));
    await tester.pumpAndSettle();
    final remove = find.text('Remove from collection');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pump();
    store.sceneExists = false;
    tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Could not restore scene.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Rename query failure is shown without an uncaught error', (
    tester,
  ) async {
    final store = CollectionStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collection-1')));
    await tester.pumpAndSettle();
    store.failOverviews = true;
    await tester.tap(find.byTooltip('Collection options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pump();
    expect(find.text('Could not rename collection.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Empty Collections and empty scene picker show clear states', (
    tester,
  ) async {
    final store = CollectionStore()
      ..collectionNames.clear()
      ..sceneExists = false
      ..draftExists = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No collections yet.'), findsOneWidget);
    await tester.tap(find.text('Create collection'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('collection-name')),
      'First collection',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('No scenes in this collection yet.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-collection-scenes')));
    await tester.pumpAndSettle();
    expect(find.text('No published scenes yet.'), findsOneWidget);
    expect(
      find.text(
        'Log and publish a scene in Journal before adding it to a collection.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Scene picker shows empty state when journal only has drafts', (
    tester,
  ) async {
    final store = CollectionStore()
      ..sceneExists = false
      ..draftExists = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CollectionsScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collection-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-collection-scenes')));
    await tester.pumpAndSettle();
    expect(find.text('Draft scene'), findsNothing);
    expect(find.text('No published scenes yet.'), findsOneWidget);
    expect(
      find.text(
        'Log and publish a scene in Journal before adding it to a collection.',
      ),
      findsOneWidget,
    );
  });
}
