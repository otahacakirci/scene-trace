import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/main.dart';
import 'package:scene_trace/src/cinematic_scene_image.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/data/seed_data.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Journal flow persists create, filter, edit, favorite, draft and delete',
    (tester) async {
      const filename = 'scene_trace_phase04_test.db';
      final store = SceneTraceDatabase(filename: filename);
      final path = await store.filePath;
      await deleteDatabase(path);
      try {
        var db = await store.database;
        var repo = SceneRepository(db);
        expect(await repo.journal(), hasLength(demoSceneCount));
        expect(
          (await repo.journal(query: 'fig')).first.film.title,
          'Fight Club',
        );
        expect((await repo.journal(query: 'f')).first.film.title, 'Fight Club');
        await tester.pumpWidget(SceneTraceApp(repository: repo));
        await tester.pumpAndSettle();
        expect(find.text('$demoSceneCount scene logs'), findsOneWidget);

        final film = (await repo.films()).first;
        final tags = await repo.tags();
        final first = tags.first.id;
        final second = tags.last.id;
        final id = await repo.addScene(
          filmId: film.id,
          timecode: '00:01:15',
          synopsis: 'Phase 04 unique scene',
          notes: 'A quiet close-up.',
          tagIds: {first, second},
          primaryTagId: first,
        );
        expect(
          (await repo.journal(query: 'Phase 04 unique')).single.scene.id,
          id,
        );
        expect(
          (await repo.journal(tagIds: {first}))
              .any((entry) => entry.scene.id == id),
          isTrue,
        );
        expect(
          (await repo.journal(sort: JournalSort.film)),
          hasLength(demoSceneCount + 1),
        );
        expect(
          (await repo.journal(sort: JournalSort.timecode)),
          hasLength(demoSceneCount + 1),
        );
        expect((await repo.tagCounts())[first], greaterThan(0));

        await repo.setFavourite(id, true);
        expect((await repo.sceneById(id))!.isFavourite, isTrue);
        await repo.updateScene(
          id,
          filmId: film.id,
          timecode: '00:01:16',
          synopsis: 'Phase 04 edited scene',
          notes: 'An updated note.',
          tagIds: {second},
          primaryTagId: second,
          isDraft: false,
        );
        expect((await repo.sceneById(id))!.synopsis, 'Phase 04 edited scene');
        expect((await repo.tagsForScene(id)).single.id, second);
        final draftId = await repo.addScene(
          filmId: film.id,
          timecode: '00:00:10',
          synopsis: 'Phase 04 draft',
          notes: '',
          tagIds: {},
          isDraft: true,
        );
        expect((await repo.sceneById(draftId))!.isDraft, isTrue);
        await expectLater(
          repo.addScene(
            filmId: film.id,
            timecode: '99:59:59',
            synopsis: 'Invalid time',
            notes: '',
            tagIds: {first},
            primaryTagId: first,
          ),
          throwsArgumentError,
        );
        await store.close();
        final reopened = SceneTraceDatabase(filename: filename);
        try {
          db = await reopened.database;
          repo = SceneRepository(db);
          expect((await repo.sceneById(id))!.isFavourite, isTrue);
          expect((await repo.sceneById(draftId))!.isDraft, isTrue);
          expect((await repo.journal(query: 'edited')).single.scene.id, id);
          await repo.deleteScene(id);
          await repo.deleteScene(draftId);
          expect(await repo.sceneById(id), isNull);
          expect(await repo.sceneById(draftId), isNull);
          expect(await repo.journal(), hasLength(demoSceneCount));
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          await rootBundle.load(film.poster);
        } finally {
          await reopened.close();
        }
      } finally {
        await store.close();
        await deleteDatabase(path);
      }
    },
  );

  testWidgets(
    'Film picker, form, Journal, details and delete work through UI',
    (tester) async {
      const filename = 'scene_trace_phase04_ui_test.db';
      final store = SceneTraceDatabase(filename: filename);
      final path = await store.filePath;
      await deleteDatabase(path);
      try {
        final repo = SceneRepository(await store.database);
        final film = (await repo.films()).first;
        final tag = (await repo.tags()).first;
        await tester.pumpWidget(SceneTraceApp(repository: repo));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Log a scene'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose a film'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(film.title).first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Scene synopsis'),
          'A scene created through the UI',
        );
        final tagFinder = find.text(tag.name);
        await tester.ensureVisible(tagFinder);
        await tester.tap(tagFinder);
        await tester.pumpAndSettle();
        final save = find.text('Save Scene');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.text('${demoSceneCount + 1} scene logs'), findsOneWidget);
        final created = (await repo.journal(query: 'created through the UI'))
            .single
            .scene;
        expect(created.isDraft, isFalse);
        expect((await repo.tagsForScene(created.id)).single.id, tag.id);

        await tester.enterText(
          find.byType(TextField).first,
          'created through the UI',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('1 scene log'), findsOneWidget);
        final filmImage = find.descendant(
          of: find.byKey(Key('journal-film-${film.id}')),
          matching: find.byType(CinematicSceneImage),
        );
        await tester.ensureVisible(filmImage);
        await tester.pumpAndSettle();
        await tester.tap(filmImage);
        await tester.pumpAndSettle();
        final sceneImage = find.descendant(
          of: find.byKey(Key('film-scene-${created.id}')),
          matching: find.byType(CinematicSceneImage),
        );
        await tester.scrollUntilVisible(sceneImage, 200);
        await tester.pumpAndSettle();
        await tester.tap(sceneImage);
        await tester.pumpAndSettle();
        expect(find.text('Scene Details'), findsOneWidget);
        await tester.tap(find.byTooltip('Add favorite'));
        await tester.pumpAndSettle();
        expect((await repo.sceneById(created.id))!.isFavourite, isTrue);
        await tester.tap(find.byTooltip('Edit scene'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Scene synopsis'),
          'A scene edited through the UI',
        );
        final editSave = find.text('Save Scene');
        await tester.ensureVisible(editSave);
        await tester.tap(editSave);
        await tester.pumpAndSettle();
        expect(
          (await repo.sceneById(created.id))!.synopsis,
          'A scene edited through the UI',
        );
        await tester.tap(find.byTooltip('Delete scene'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(await repo.sceneById(created.id), isNull);
      } finally {
        await store.close();
        await deleteDatabase(path);
      }
    },
  );

  testWidgets(
    'Manual film and custom emotion can be saved as draft then published',
    (tester) async {
      const filename = 'scene_trace_phase04_manual_test.db';
      final store = SceneTraceDatabase(filename: filename);
      final path = await store.filePath;
      await deleteDatabase(path);
      try {
        final repo = SceneRepository(await store.database);
        await tester.pumpWidget(SceneTraceApp(repository: repo));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Log a scene'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose a film'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add a film'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Title'),
          'Manual Phase 04 Film',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Director'),
          'Student Director',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Year'),
          '2026',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Runtime (minutes, optional)'),
          '90',
        );
        await tester.tap(find.text('Add').last);
        await tester.pumpAndSettle();
        expect(find.text('Manual Phase 04 Film'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Scene synopsis'),
          'A draft scene',
        );
        await tester.ensureVisible(find.text('Custom emotion'));
        await tester.tap(find.text('Custom emotion'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Emotion name'),
          'Thoughtful Phase 04',
        );
        await tester.tap(find.text('Add').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save Draft'));
        await tester.tap(find.text('Save Draft'));
        await tester.pumpAndSettle();
        final draft = (await repo.journal(query: 'A draft scene')).single.scene;
        expect(draft.isDraft, isTrue);
        expect(find.text('A draft scene'), findsNothing);
        expect(find.text('Drafts'), findsOneWidget);
        await tester.tap(find.byKey(const Key('journal-drafts-toggle')));
        await tester.pumpAndSettle();
        final filmImage = find.descendant(
          of: find.byKey(Key('journal-film-${draft.filmId}')),
          matching: find.byType(CinematicSceneImage),
        );
        await tester.ensureVisible(filmImage);
        await tester.pumpAndSettle();
        await tester.tap(filmImage);
        await tester.pumpAndSettle();
        final sceneImage = find.descendant(
          of: find.byKey(Key('film-scene-${draft.id}')),
          matching: find.byType(CinematicSceneImage),
        );
        await tester.scrollUntilVisible(sceneImage, 200);
        await tester.pumpAndSettle();
        await tester.tap(sceneImage);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Edit scene'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save Scene'));
        await tester.tap(find.text('Save Scene'));
        await tester.pumpAndSettle();
        expect((await repo.sceneById(draft.id))!.isDraft, isFalse);
        await tester.tap(find.byTooltip('Delete scene'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(await repo.sceneById(draft.id), isNull);
      } finally {
        await store.close();
        await deleteDatabase(path);
      }
    },
  );
}
