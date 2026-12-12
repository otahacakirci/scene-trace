import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/main.dart';
import 'package:scene_trace/src/cinematic_scene_image.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/log_scene_screen.dart';
import 'package:scene_trace/src/scene_details_screen.dart';

class EmptyStore extends Fake implements SceneStore {
  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async => [];
  @override
  Future<List<EmotionTag>> tags() async => [];
  @override
  Future<Map<int, int>> tagCounts() async => {};
}

class MixedStore extends EmptyStore {
  static const tense = EmotionTag(id: 1, name: 'Tense', isCustom: false);
  int journalCalls = 0;

  @override
  Future<List<EmotionTag>> tags() async => [tense];

  @override
  Future<Film?> filmById(int id) async => (await journal()).first.film;

  @override
  Future<List<JournalScene>> scenesForFilm(int filmId) async =>
      (await journal()).where((entry) => entry.film.id == filmId).toList();

  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async {
    journalCalls++;
    return [
      for (final item in [
        (1, false, 'Published moment'),
        (3, false, 'Another published moment'),
        (2, true, 'Unfinished moment'),
      ])
        if (item.$3.toLowerCase().contains(query.toLowerCase()) &&
            (tagIds.isEmpty || (!item.$2 && tagIds.contains(tense.id))))
          JournalScene(
            scene: SceneEntry(
              id: item.$1,
              filmId: 1,
              timecode: '00:01:00',
              synopsis: item.$3,
              notes: '',
              primaryTagId: null,
              isFavourite: false,
              isDraft: item.$2,
              createdAt: DateTime(2026),
              imagePath: null,
              isDemo: false,
              seedKey: null,
            ),
            film: const Film(
              id: 1,
              title: 'Film',
              director: 'Director',
              year: 2026,
              runtimeMinutes: null,
              format: null,
              poster: '',
              seedKey: null,
            ),
            tags: const [],
          ),
    ];
  }
}

class EditableStore extends MixedStore {
  @override
  Future<List<EmotionTag>> tagsForScene(int id) async => [];
}

void main() {
  testWidgets('Journal and Drafts keep their own search and emotions', (
    tester,
  ) async {
    await tester.pumpWidget(SceneTraceApp(repository: MixedStore()));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    final tense = find.widgetWithText(FilterChip, 'Tense 0');
    final toggle = find.byKey(const Key('journal-drafts-toggle'));

    await tester.enterText(search, 'published');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    await tester.tap(tense);
    await tester.pumpAndSettle();

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, isEmpty);
    expect(tester.widget<FilterChip>(tense).selected, isFalse);
    expect(find.text('Unfinished moment'), findsOneWidget);

    await tester.enterText(search, 'unfinished');
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'published');
    expect(tester.widget<FilterChip>(tense).selected, isTrue);
    expect(find.text('Published moment'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'unfinished');
    expect(find.text('Unfinished moment'), findsOneWidget);
  });

  testWidgets('Published scene edit hides Save Draft, draft edit keeps it', (
    tester,
  ) async {
    final store = EditableStore();
    final entries = await store.journal();

    await tester.pumpWidget(
      MaterialApp(
        home: LogSceneScreen(
          key: const ValueKey('published-edit'),
          repository: store,
          existing: entries.first.scene,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save Scene'), findsOneWidget);
    expect(find.text('Save Draft'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: LogSceneScreen(
          key: const ValueKey('draft-edit'),
          repository: store,
          existing: entries.last.scene,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save Scene'), findsOneWidget);
    expect(find.text('Save Draft'), findsOneWidget);
  });

  testWidgets('Journal and Drafts show separate scene lists', (tester) async {
    final store = MixedStore();
    await tester.pumpWidget(SceneTraceApp(repository: store));
    await tester.pumpAndSettle();
    expect(store.journalCalls, 1);
    expect(find.byKey(const Key('journal-film-1')), findsOneWidget);
    expect(find.text('2 scenes'), findsOneWidget);
    expect(find.text('Published moment'), findsOneWidget);
    expect(find.text('Another published moment'), findsNothing);
    expect(find.text('Unfinished moment'), findsNothing);

    final filmImage = find.descendant(
      of: find.byKey(const Key('journal-film-1')),
      matching: find.byType(CinematicSceneImage),
    );
    await tester.ensureVisible(filmImage);
    await tester.pumpAndSettle();
    await tester.tap(filmImage);
    await tester.pumpAndSettle();
    expect(find.text('Film Details'), findsOneWidget);
    expect(find.text('Log a scene for this film'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Published moment'), 250);
    expect(find.text('Published moment'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Another published moment'), 300);
    expect(find.text('Another published moment'), findsOneWidget);
    expect(find.text('Unfinished moment'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('journal-drafts-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Published moment'), findsNothing);
    expect(find.text('Unfinished moment'), findsOneWidget);
    expect(find.text('Another published moment'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.ensureVisible(filmImage);
    await tester.pumpAndSettle();
    await tester.tap(filmImage);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Unfinished moment'), 250);
    expect(find.text('Unfinished moment'), findsOneWidget);
    expect(find.text('Published moment'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('journal-drafts-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Published moment'), findsOneWidget);
    expect(find.text('Unfinished moment'), findsNothing);
    expect(find.byKey(const Key('journal-film-1')), findsOneWidget);
  });

  test('Logged date hides seconds and milliseconds', () {
    expect(
      formatLoggedDate(DateTime(2026, 1, 1, 12, 3, 45, 678)),
      'Logged on Jan 1, 2026 · 12:03',
    );
  });

  testWidgets('Empty Journal opens the scene form', (tester) async {
    await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
    await tester.pumpAndSettle();
    expect(find.text('Your journal starts here'), findsOneWidget);
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();
    expect(find.text('Capture before it fades'), findsOneWidget);
    final save = find.text('Save Scene');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Choose a film first.'), findsOneWidget);
  });

  testWidgets('Empty Drafts shows a dedicated empty state', (tester) async {
    await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('journal-drafts-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('No drafts yet.'), findsOneWidget);
    expect(
      find.text('Save an unfinished scene as a draft to pick it up later.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Log a scene'), findsOneWidget);
  });

  testWidgets('Time adjustments clamp at zero', (tester) async {
    await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('-10s'));
    await tester.pumpAndSettle();
    final hh = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'HH'),
    );
    expect(hh.controller!.text, '00');
  });

  testWidgets(
    'Scene form remains usable on a small screen with keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });
      await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Log a scene'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Scene synopsis'),
        'A short scene',
      );
      await tester.pumpAndSettle();
      final save = find.text('Save Scene');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
