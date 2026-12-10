import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:scene_trace/main.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/data/seed_data.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SQLite seed, relations, persistence, and local assets', (
    tester,
  ) async {
    final store = SceneTraceDatabase(filename: 'scene_trace_phase03_test.db');
    final filePath = await store.filePath;
    await deleteDatabase(filePath);

    try {
      var db = await store.database;
      var repo = SceneRepository(db);

      expect(
        (await db.rawQuery('PRAGMA user_version')).single['user_version'],
        1,
      );
      expect(
        (await db.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'],
        1,
      );
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(await repo.films(), hasLength(20));
      expect(await repo.tags(), hasLength(15));
      expect(await repo.scenes(), hasLength(12));
      expect(await repo.collections(), hasLength(3));
      expect(await db.query('SceneTag'), hasLength(24));
      expect(await db.query('CollectionScene'), hasLength(15));

      final tables = (await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      )).map((row) => row['name']).toSet();
      expect(
        tables,
        containsAll([
          'Film',
          'Scene',
          'Tag',
          'SceneTag',
          'Collection',
          'CollectionScene',
        ]),
      );

      final scenes = await repo.scenes();
      expect(scenes.where((scene) => scene.isDemo), hasLength(12));
      expect(scenes.where((scene) => scene.isFavourite), hasLength(4));
      for (final scene in scenes) {
        final tags = await repo.tagsForScene(scene.id);
        expect(tags, hasLength(2));
        expect(tags.first.id, scene.primaryTagId);
        expect(scene.imagePath, seededScenePath(scene.seedKey!));
        expect(
          scene.notes,
          isNot(startsWith('Demo entry; timecode is illustrative. ')),
        );
      }

      await expectLater(
        db.insert('SceneTag', {'scene_id': 999999, 'tag_id': 999999}),
        throwsA(isA<DatabaseException>()),
      );
      final seededFilmId = (await repo.films()).first.id;
      final seededTagId = (await repo.tags()).first.id;
      await expectLater(
        db.transaction((txn) async {
          await txn.insert('Scene', {
            'film_id': seededFilmId,
            'timecode': '00:10:00',
            'synopsis': 'Primary tag without a SceneTag row',
            'primary_tag_id': seededTagId,
            'created_at': '2026-01-01T00:00:00Z',
          });
        }),
        throwsA(isA<DatabaseException>()),
      );

      final userFilmId = await repo.addFilm(
        title: 'My Own Film',
        director: 'A Student',
        year: 2026,
      );
      await expectLater(
        repo.addFilm(
          title: ' my  OWN film ',
          director: 'A STUDENT',
          year: 2026,
        ),
        throwsA(isA<FilmAlreadyExists>()),
      );
      final userTagId = await repo.addCustomTag('Reflective');
      final userSceneId = await repo.addScene(
        filmId: userFilmId,
        timecode: '00:12:34',
        synopsis: 'A user-written scene.',
        notes: 'This entry must survive reseeding and reopening.',
        tagIds: {userTagId},
        primaryTagId: userTagId,
      );
      final userCollectionId = await repo.addCollection('My Collection');
      await repo.addSceneToCollection(userCollectionId, userSceneId);
      await db.update(
        'Scene',
        {'notes': 'Edited demo note'},
        where: 'seed_key = ?',
        whereArgs: ['messages'],
      );

      await repo.reseed();
      await repo.reseed();
      expect(await repo.films(), hasLength(21));
      expect(await repo.tags(), hasLength(16));
      expect(await repo.scenes(), hasLength(13));
      expect(await repo.collections(), hasLength(4));
      expect(await db.query('SceneTag'), hasLength(25));
      expect(await db.query('CollectionScene'), hasLength(16));
      expect(
        (await db.query(
          'Scene',
          where: 'seed_key = ?',
          whereArgs: ['messages'],
        )).single['notes'],
        'Edited demo note',
      );

      await rootBundle.load(posterPlaceholder);
      await rootBundle.load(scenePlaceholder);
      await rootBundle.load(
        'assets/images/placeholders/placeholder_square.png',
      );

      await store.close();
      final reopened = SceneTraceDatabase(
        filename: 'scene_trace_phase03_test.db',
      );
      try {
        db = await reopened.database;
        repo = SceneRepository(db);
        expect(await repo.films(), hasLength(21));
        expect(await repo.scenes(includeDemo: false), hasLength(1));
        expect((await repo.scenes(includeDemo: false)).single.id, userSceneId);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);

        await repo.removeDemoData();
        expect(await repo.scenes(), hasLength(1));
        expect(await repo.collections(), hasLength(1));
        expect(await repo.films(), hasLength(21));
        await tester.pumpWidget(SceneTraceApp(repository: repo));
        await tester.pumpAndSettle();
        expect(find.text('My Own Film'), findsWidgets);
        await tester.tap(find.byTooltip('Log a scene'));
        await tester.pumpAndSettle();
        expect(find.text('Capture before it fades'), findsOneWidget);
      } finally {
        await reopened.close();
      }
    } finally {
      await store.close();
      await deleteDatabase(filePath);
    }
  });
}
