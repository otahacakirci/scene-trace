import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/app_theme.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/profile_screen.dart';

class ProfileStore extends Fake implements SceneStore {
  List<JournalScene> entries = [];
  List<CollectionOverview> collections = [];
  bool fail = false;

  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async {
    if (fail) throw StateError('database error');
    return entries;
  }

  @override
  Future<List<CollectionOverview>> collectionOverviews() async => collections;

  @override
  Future<SceneEntry?> sceneById(int id) async =>
      entries.where((entry) => entry.scene.id == id).firstOrNull?.scene;

  @override
  Future<Film?> filmById(int id) async =>
      entries.where((entry) => entry.film.id == id).firstOrNull?.film;

  @override
  Future<List<EmotionTag>> tagsForScene(int id) async =>
      entries.where((entry) => entry.scene.id == id).firstOrNull?.tags ?? [];
}

JournalScene sample(
  int id, {
  bool demo = false,
  bool draft = false,
  bool favorite = false,
  int filmId = 1,
  List<EmotionTag> tags = const [],
}) {
  return JournalScene(
    scene: SceneEntry(
      id: id,
      filmId: filmId,
      timecode: '00:01:00',
      synopsis: 'Scene $id',
      notes: '',
      primaryTagId: null,
      isFavourite: favorite,
      isDraft: draft,
      createdAt: DateTime(2026),
      imagePath: null,
      isDemo: demo,
      seedKey: null,
    ),
    film: Film(
      id: filmId,
      title: 'Film $filmId',
      director: 'Director',
      year: 2026,
      runtimeMinutes: null,
      format: null,
      poster: '',
      seedKey: null,
    ),
    tags: tags,
  );
}

void main() {
  testWidgets('Profile excludes demo rows and opens personal scene lists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = ProfileStore();
    const melancholy = EmotionTag(id: 1, name: 'Melancholic', isCustom: false);
    const tense = EmotionTag(id: 2, name: 'Tense', isCustom: false);
    store.entries = [
      sample(1, favorite: true, tags: [melancholy]),
      sample(2, draft: true, favorite: true, tags: [melancholy, tense]),
      sample(3, demo: true, favorite: true, tags: [tense]),
    ];
    store.collections = [
      const CollectionOverview(
        collection: SceneCollection(
          id: 1,
          name: 'Mine',
          isDemo: false,
          seedKey: null,
        ),
        sceneCount: 0,
        draftCount: 0,
        coverScenePath: null,
        coverPosterPath: null,
      ),
      const CollectionOverview(
        collection: SceneCollection(
          id: 2,
          name: 'Sample',
          isDemo: true,
          seedKey: null,
        ),
        sceneCount: 0,
        draftCount: 0,
        coverScenePath: null,
        coverPosterPath: null,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSceneTraceTheme(),
        home: Scaffold(body: ProfileScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in [
      'Published scenes',
      'Drafts',
      'Films with scenes',
      'Favorite scenes',
      'Collections',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(Key('profile-stat-$label')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    }
    await tester.scrollUntilVisible(find.text('Melancholic  1'), 250);
    expect(find.text('Tense  1'), findsNothing);
    await tester.scrollUntilVisible(
      find.text(
        '1 sample scene is available in Journal. Sample scenes and collections are excluded from your activity.',
      ),
      250,
    );
    expect(
      find.text('1 sample collection is available in Collections.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('profile-stat-Drafts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-stat-Drafts')));
    await tester.pumpAndSettle();
    expect(find.text('Scene 2'), findsOneWidget);
    expect(find.text('Scene 3'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Scene 1').last, 250);
    await tester.tap(find.text('Scene 1').last);
    await tester.pumpAndSettle();
    expect(find.text('Scene Details'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('DRAFTS'), findsNothing);
    await tester.ensureVisible(find.text('View all'));
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.text('Scene 1'), findsOneWidget);
    expect(find.text('Scene 2'), findsNothing);
    expect(find.text('Scene Details'), findsNothing);
  });

  testWidgets('Profile empty and error states', (tester) async {
    final store = ProfileStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSceneTraceTheme(),
        home: Scaffold(body: ProfileScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your story starts with a scene.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No emotion tags in your scenes yet.'),
      250,
    );
    store.fail = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSceneTraceTheme(),
        home: Scaffold(
          body: ProfileScreen(key: const ValueKey('reload'), repository: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load Profile.'), findsOneWidget);
    store.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Your story starts with a scene.'), findsOneWidget);
  });

  testWidgets(
    'Draft-only Profile keeps published stats at zero on small screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final store = ProfileStore()
        ..entries = [
          sample(
            10,
            draft: true,
            favorite: true,
            tags: [const EmotionTag(id: 1, name: 'Tense', isCustom: false)],
          ),
        ];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildSceneTraceTheme(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(body: ProfileScreen(repository: store)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Published scenes',
        'Films with scenes',
        'Favorite scenes',
      ]) {
        expect(
          find.descendant(
            of: find.byKey(Key('profile-stat-$label')),
            matching: find.text('0'),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-stat-Drafts')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.text('Tense  1'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
