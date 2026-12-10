import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/data/catalog_films.dart';
import 'package:scene_trace/src/app_theme.dart';
import 'package:scene_trace/src/cinematic_scene_image.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/journal_screen.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Explore counts and film detail refresh after scene CRUD', (
    tester,
  ) async {
    const filename = 'scene_trace_phase06_qa_test.db';
    final store = SceneTraceDatabase(filename: filename);
    final path = await store.filePath;
    await deleteDatabase(path);
    try {
      final repo = SceneRepository(await store.database);
      expect(await repo.filmSummaries(), hasLength(catalogFilms.length));
      final filmId = await repo.addFilm(
        title: 'Phase 06 Film',
        director: 'Explore Director',
        year: 2026,
      );
      final tagId = (await repo.tags()).first.id;
      final sceneId = await repo.addScene(
        filmId: filmId,
        timecode: '00:10:00',
        synopsis: 'Explore published scene',
        notes: 'A note',
        tagIds: {tagId},
        primaryTagId: tagId,
      );
      final draftId = await repo.addScene(
        filmId: filmId,
        timecode: '00:20:00',
        synopsis: 'Explore draft scene',
        notes: '',
        tagIds: {},
        isDraft: true,
      );
      final summary = (await repo.filmSummaries()).singleWhere(
        (item) => item.film.id == filmId,
      );
      expect(summary.sceneCount, 1);
      expect(summary.draftCount, 1);
      expect(await repo.scenesForFilm(filmId), hasLength(2));

      await tester.pumpWidget(
        MaterialApp(
          theme: buildSceneTraceTheme(),
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            overscroll: false,
          ),
          home: JournalScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explore').last);
      await tester.pumpAndSettle();
      expect(find.text('${catalogFilms.length + 1} films'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('explore-search')),
        'Explore Director',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 film'), findsOneWidget);
      expect(find.text('1 scene'), findsOneWidget);
      expect(find.text('1 draft'), findsOneWidget);
      await tester.tap(find.byKey(Key('film-$filmId')));
      await tester.pumpAndSettle();
      expect(find.text('Film Details'), findsOneWidget);
      expect(find.text('1 scene'), findsWidgets);
      final sceneFinder = find.text('Explore published scene').first;
      await tester.ensureVisible(sceneFinder);
      await tester.tap(sceneFinder);
      await tester.pumpAndSettle();
      expect(find.text('Scene Details'), findsOneWidget);

      await tester.tap(find.byTooltip('Add favorite').first);
      await tester.pumpAndSettle();
      expect((await repo.sceneById(sceneId))!.isFavourite, isTrue);
      await tester.tap(find.byTooltip('Edit scene'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Scene synopsis'),
        'Explore edited scene',
      );
      final save = find.text('Save Scene');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect((await repo.sceneById(sceneId))!.synopsis, 'Explore edited scene');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Explore edited scene'), findsOneWidget);
      expect(find.byTooltip('Remove favorite'), findsOneWidget);

      await tester.ensureVisible(find.text('Explore edited scene'));
      await tester.tap(find.text('Explore edited scene'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete scene'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(await repo.sceneById(sceneId), isNull);
      final remaining = await repo.scenesForFilm(filmId);
      final currentSummary = (await repo.filmSummaries()).singleWhere(
        (item) => item.film.id == filmId,
      );
      expect(remaining, hasLength(1));
      expect(remaining.single.scene.isDraft, isTrue);
      expect(currentSummary.sceneCount, 0);
      expect(currentSummary.draftCount, 1);
      expect(find.text('0 scenes'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 draft'), findsOneWidget);
      expect(find.text('0 scenes'), findsNothing);
      await tester.tap(find.text('Journal').last);
      await tester.pumpAndSettle();
      expect(find.text('Explore edited scene'), findsNothing);
      expect(find.text('Explore draft scene'), findsNothing);
      await tester.tap(find.byKey(const Key('journal-drafts-toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Explore draft scene'), findsOneWidget);
      final filmImage = find.descendant(
        of: find.byKey(Key('journal-film-$filmId')),
        matching: find.byType(CinematicSceneImage),
      );
      await tester.ensureVisible(filmImage);
      await tester.pumpAndSettle();
      await tester.tap(filmImage);
      await tester.pumpAndSettle();
      expect(find.text('Explore draft scene'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await repo.updateScene(
        draftId,
        filmId: filmId,
        timecode: '00:20:00',
        synopsis: 'Explore completed scene',
        notes: '',
        tagIds: {tagId},
        primaryTagId: tagId,
        isDraft: false,
      );
      expect(
        (await repo.filmSummaries())
            .singleWhere((item) => item.film.id == filmId)
            .sceneCount,
        1,
      );
      await tester.tap(find.text('Explore').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('explore-search')),
        'Phase 06 Film',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 scene'), findsOneWidget);
      expect(find.text('1 draft'), findsNothing);
      await tester.tap(find.byKey(Key('film-$filmId')));
      await tester.pumpAndSettle();
      expect(find.text('Explore completed scene'), findsOneWidget);
      expect(find.text('Drafts'), findsNothing);
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });
}
