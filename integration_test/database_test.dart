import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:scene_trace/src/data/catalog_films.dart';
import 'package:scene_trace/main.dart';
import 'package:scene_trace/src/compare/compare_data.dart';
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
        SceneTraceDatabase.schemaVersion,
      );
      expect(
        (await db.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'],
        1,
      );
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(await repo.films(), hasLength(catalogFilms.length));
      expect(await repo.tags(), hasLength(15));
      expect(await repo.scenes(), hasLength(demoSceneCount));
      expect(await repo.collections(), hasLength(3));
      expect(await db.query('SceneTag'), hasLength(demoSceneCount * 2));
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
      expect(scenes.where((scene) => scene.isDemo), hasLength(demoSceneCount));
      expect(scenes.where((scene) => scene.isFavourite), hasLength(4));
      for (final scene in scenes) {
        final tags = await repo.tagsForScene(scene.id);
        expect(tags, hasLength(2));
        expect(tags.first.id, scene.primaryTagId);
        expect(
          scene.imagePath,
          demoScenesWithoutImage.contains(scene.seedKey)
              ? isNull
              : seededScenePath(scene.seedKey!),
        );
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
      expect(await repo.films(), hasLength(catalogFilms.length + 1));
      expect(await repo.tags(), hasLength(16));
      expect(await repo.scenes(), hasLength(demoSceneCount + 1));
      expect(await repo.collections(), hasLength(4));
      expect(await db.query('SceneTag'), hasLength(demoSceneCount * 2 + 1));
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
        expect(await repo.films(), hasLength(catalogFilms.length + 1));
        expect(await repo.scenes(includeDemo: false), hasLength(1));
        expect((await repo.scenes(includeDemo: false)).single.id, userSceneId);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);

        await repo.removeDemoData();
        expect(await repo.scenes(), hasLength(1));
        expect(await repo.collections(), hasLength(1));
        expect(await repo.films(), hasLength(catalogFilms.length + 1));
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

  testWidgets('Catalog sync adds missing films and links hand-added ones', (
    tester,
  ) async {
    final store = SceneTraceDatabase(filename: 'scene_trace_catalog_test.db');
    final filePath = await store.filePath;
    await deleteDatabase(filePath);
    try {
      var db = await store.database;
      // Simulate an older install: only the first 20 films exist. The user
      // added Zodiac by hand (no poster) with a scene, and Arrival with a
      // poster of their own, before both joined the catalog.
      final older = catalogFilms.take(20).map((film) => film.$1).toList();
      await db.delete(
        'Film',
        where: 'seed_key NOT IN (${List.filled(older.length, '?').join(',')})',
        whereArgs: older,
      );
      var repo = SceneRepository(db);
      final zodiacId = await repo.addFilm(
        title: ' zodiac ',
        director: 'David  Fincher',
        year: 2007,
      );
      final arrivalId = await repo.addFilm(
        title: 'Arrival',
        director: 'Denis Villeneuve',
        year: 2016,
        poster: 'assets/my-arrival.webp',
      );
      final tags = await repo.tags();
      final tense = tags.firstWhere((t) => t.name == 'Tense');
      final sceneId = await repo.addScene(
        filmId: zodiacId,
        timecode: '00:10:00',
        synopsis: 'Basement call',
        notes: 'My own note',
        tagIds: {tense.id},
        primaryTagId: tense.id,
      );
      await store.close();

      db = await store.database;
      repo = SceneRepository(db);
      final films = await repo.films();
      expect(films, hasLength(catalogFilms.length));
      expect(films.every((f) => f.seedKey != null), isTrue);

      // Same rows, now linked: reference profile and poster are found.
      final zodiac = films.singleWhere((f) => f.id == zodiacId);
      expect(zodiac.seedKey, 'zodiac');
      expect(zodiac.poster, seededPosterPath('zodiac'));
      final arrival = films.singleWhere((f) => f.id == arrivalId);
      expect(arrival.seedKey, 'arrival');
      expect(arrival.poster, 'assets/my-arrival.webp');

      // The user's scene is untouched and Compare sees both films.
      final scenes = await repo.scenesForFilm(zodiacId);
      expect(scenes.single.scene.id, sceneId);
      expect(scenes.single.scene.notes, 'My own note');
      final catalog = await loadCompareCatalog(repo);
      final compareZodiac = catalog.singleWhere((f) => f.id == zodiacId);
      expect(compareZodiac.isYours, isTrue);
      expect(compareZodiac.reference, isNotNull);
      final compareArrival = catalog.singleWhere((f) => f.id == arrivalId);
      expect(compareArrival.canCompare, isTrue);

      // Opening again changes nothing.
      await store.close();
      db = await store.database;
      expect(await SceneRepository(db).films(), hasLength(catalogFilms.length));
    } finally {
      await store.close();
      await deleteDatabase(filePath);
    }
  });

  testWidgets('Older installs get the new sample scenes once', (tester) async {
    final store = SceneTraceDatabase(filename: 'scene_trace_v1_test.db');
    final filePath = await store.filePath;
    await deleteDatabase(filePath);
    try {
      // Make a version 1 database: only the first 12 sample scenes, plus a
      // scene the user logged.
      var db = await store.database;
      var repo = SceneRepository(db);
      for (final key in demoScenesWithoutImage) {
        final id =
            (await db.query(
                  'Scene',
                  columns: ['id'],
                  where: 'seed_key = ?',
                  whereArgs: [key],
                )).single['id']!
                as int;
        await repo.deleteScene(id);
      }
      expect(await repo.scenes(), hasLength(12));
      final tense = (await repo.tags()).firstWhere((t) => t.name == 'Tense');
      final film = (await repo.films()).firstWhere(
        (f) => f.seedKey == 'matrix',
      );
      final mineId = await repo.addScene(
        filmId: film.id,
        timecode: '00:05:00',
        synopsis: 'My own scene',
        notes: 'Keep me',
        tagIds: {tense.id},
        primaryTagId: tense.id,
      );
      await db.execute('PRAGMA user_version = 1');
      await store.close();

      // Upgrade to version 2: the new sample scenes arrive once.
      db = await store.database;
      repo = SceneRepository(db);
      expect(await db.getVersion(), SceneTraceDatabase.schemaVersion);
      var scenes = await repo.scenes();
      expect(scenes.where((s) => s.isDemo), hasLength(demoSceneCount));
      expect((await repo.sceneById(mineId))!.notes, 'Keep me');
      for (final scene in scenes.where(
        (s) => demoScenesWithoutImage.contains(s.seedKey),
      )) {
        expect(scene.imagePath, isNull);
        expect(await repo.tagsForScene(scene.id), hasLength(2));
      }
      // Every demo film now has three sample scenes for Film Comparison.
      final catalog = await loadCompareCatalog(repo);
      final samples = catalog.where((f) => f.isSample).toList();
      expect(samples, hasLength(12));
      expect(samples.every((f) => f.scenes.length == 3), isTrue);

      // A sample scene the user deletes does not come back.
      final dropped = scenes.firstWhere(
        (s) => demoScenesWithoutImage.contains(s.seedKey),
      );
      await repo.deleteScene(dropped.id);
      await store.close();
      db = await store.database;
      scenes = await SceneRepository(db).scenes();
      expect(scenes.where((s) => s.isDemo), hasLength(demoSceneCount - 1));
      expect(scenes.any((s) => s.seedKey == dropped.seedKey), isFalse);
    } finally {
      await store.close();
      await deleteDatabase(filePath);
    }
  });
}
