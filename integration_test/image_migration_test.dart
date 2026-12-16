import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:scene_trace/src/data/catalog_films.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/data/seed_data.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Existing placeholder paths update without touching user data', (
    tester,
  ) async {
    const filename = 'scene_trace_phase05_test.db';
    final store = SceneTraceDatabase(filename: filename);
    final path = await store.filePath;
    await deleteDatabase(path);
    try {
      var db = await store.database;
      await db.transaction(seedDemoData);
      var repo = SceneRepository(db);
      final films = await repo.films();
      final scenes = await repo.scenes();
      expect(
        films.where((film) => film.seedKey != null),
        hasLength(catalogFilms.length),
      );
      expect(scenes.where((scene) => scene.isDemo), hasLength(demoSceneCount));

      final userFilmId = await repo.addFilm(
        title: 'Personal Film',
        director: 'Student',
        year: 2026,
      );
      final userSceneId = await repo.addScene(
        filmId: userFilmId,
        timecode: '00:01:00',
        synopsis: 'Keep this personal draft',
        notes: 'Never replace this image',
        tagIds: {},
        isDraft: true,
        isFavourite: true,
        imagePath: scenePlaceholder,
      );
      final collectionId = await repo.addCollection('Personal Collection');
      // Model a link created by an older app version; current writes reject drafts.
      await db.insert('CollectionScene', {
        'collection_id': collectionId,
        'scene_id': userSceneId,
      });

      await db.update('Film', {
        'poster': posterPlaceholder,
      }, where: 'seed_key IS NOT NULL');
      await db.update('Scene', {
        'image_path': scenePlaceholder,
      }, where: 'is_demo = 1');
      await db.update(
        'Film',
        {'poster': 'assets/custom-poster.webp'},
        where: 'seed_key = ?',
        whereArgs: ['interstellar'],
      );
      await db.update(
        'Scene',
        {'image_path': 'assets/custom-scene.webp'},
        where: 'seed_key = ?',
        whereArgs: ['messages'],
      );
      await db.update(
        'Scene',
        {'notes': 'Edited demo note', 'is_favourite': 1},
        where: 'seed_key = ?',
        whereArgs: ['corridor'],
      );
      await db.update(
        'Scene',
        {
          'notes': 'Demo entry; timecode is illustrative. Student-added observation.',
        },
        where: 'seed_key = ?',
        whereArgs: ['messages'],
      );
      await store.close();

      final reopened = SceneTraceDatabase(filename: filename);
      try {
        db = await reopened.database;
        repo = SceneRepository(db);
        for (final film in await repo.films()) {
          if (film.seedKey == null) {
            expect(film.id, userFilmId);
            expect(film.poster, posterPlaceholder);
          } else if (film.seedKey == 'interstellar') {
            expect(film.poster, 'assets/custom-poster.webp');
          } else {
            expect(film.poster, seededPosterPath(film.seedKey!));
          }
        }
        for (final scene in await repo.scenes()) {
          if (!scene.isDemo) {
            expect(scene.id, userSceneId);
            expect(scene.imagePath, scenePlaceholder);
            expect(scene.isDraft, isTrue);
            expect(scene.isFavourite, isTrue);
          } else if (scene.seedKey == 'messages') {
            expect(scene.imagePath, 'assets/custom-scene.webp');
          } else if (demoScenesWithoutImage.contains(scene.seedKey)) {
            // No bundled still: left as it was, the poster is shown.
            expect(scene.imagePath, scenePlaceholder);
          } else {
            expect(scene.imagePath, seededScenePath(scene.seedKey!));
          }
        }
        final corridor = (await db.query(
          'Scene',
          where: 'seed_key = ?',
          whereArgs: ['corridor'],
        )).single;
        expect(corridor['notes'], 'Edited demo note');
        expect(corridor['is_favourite'], 1);
        expect(
          (await db.query(
            'Scene',
            where: 'seed_key = ?',
            whereArgs: ['messages'],
          )).single['notes'],
          'Student-added observation.',
        );
        expect(
          (await db.query(
            'Scene',
            where: 'id = ?',
            whereArgs: [userSceneId],
          )).single['notes'],
          'Never replace this image',
        );
        expect(
          (await repo.collections()).any((c) => c.id == collectionId),
          isTrue,
        );
        expect(
          await db.query(
            'CollectionScene',
            where: 'collection_id = ?',
            whereArgs: [collectionId],
          ),
          hasLength(1),
        );
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        for (final film in films) {
          final data = await rootBundle.load(seededPosterPath(film.seedKey!));
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          expect(frame.image.width, 480);
          expect(frame.image.height, 720);
          frame.image.dispose();
          codec.dispose();
        }
        for (final scene in scenes.where(
          (scene) => !demoScenesWithoutImage.contains(scene.seedKey),
        )) {
          final data = await rootBundle.load(seededScenePath(scene.seedKey!));
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          expect(frame.image.width, 800);
          expect(frame.image.height, 450);
          frame.image.dispose();
          codec.dispose();
        }
      } finally {
        await reopened.close();
      }

      final twice = SceneTraceDatabase(filename: filename);
      try {
        db = await twice.database;
        expect(
          (await db.query(
            'Scene',
            where: 'id = ?',
            whereArgs: [userSceneId],
          )).single['synopsis'],
          'Keep this personal draft',
        );
        expect(
          (await db.query(
            'Film',
            where: 'seed_key = ?',
            whereArgs: ['interstellar'],
          )).single['poster'],
          'assets/custom-poster.webp',
        );
        expect(
          (await db.query(
            'Scene',
            where: 'seed_key = ?',
            whereArgs: ['messages'],
          )).single['notes'],
          'Student-added observation.',
        );
      } finally {
        await twice.close();
      }
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });
}
