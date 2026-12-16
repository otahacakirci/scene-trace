import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/app_theme.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/journal_screen.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Collection links, counts, and deletion preserve scenes', (
    tester,
  ) async {
    final store = SceneTraceDatabase(
      filename: 'scene_trace_collections_qa_test.db',
    );
    final path = await store.filePath;
    await deleteDatabase(path);
    try {
      final repo = SceneRepository(await store.database);
      expect(await repo.collectionOverviews(), isEmpty);

      final collectionId = await repo.addCollection('Night shots');
      final filmId = (await repo.films()).first.id;
      final tagId = (await repo.tags()).first.id;
      final sceneId = await repo.addScene(
        filmId: filmId,
        timecode: '00:05:00',
        synopsis: 'A published scene for a collection',
        notes: '',
        tagIds: {tagId},
        primaryTagId: tagId,
      );
      final draftId = await repo.addScene(
        filmId: filmId,
        timecode: '00:01:00',
        synopsis: 'A draft for a collection',
        notes: '',
        tagIds: {},
        isDraft: true,
      );
      await expectLater(
        repo.addScenesToCollection(collectionId, {sceneId, draftId}),
        throwsStateError,
      );
      await repo.addScenesToCollection(collectionId, {sceneId});
      await repo.addScenesToCollection(collectionId, {sceneId});
      final overview = (await repo.collectionOverviews()).singleWhere(
        (item) => item.collection.id == collectionId,
      );
      expect(overview.sceneCount, 1);
      expect(overview.draftCount, 0);
      expect(overview.coverPosterPath, isNotNull);
      expect(await repo.collectionSceneIds(collectionId), {sceneId});
      expect(await repo.collectionScenes(collectionId), hasLength(1));

      // Preserve old links while hiding drafts from collection views.
      await (await store.database).insert('CollectionScene', {
        'collection_id': collectionId,
        'scene_id': draftId,
      });
      expect(await repo.collectionSceneIds(collectionId), {sceneId, draftId});
      expect(await repo.collectionScenes(collectionId), hasLength(1));

      await repo.removeSceneFromCollection(collectionId, sceneId);
      expect(await repo.collectionSceneIds(collectionId), {draftId});
      expect(await repo.collectionScenes(collectionId), isEmpty);
      expect(
        (await repo.collectionOverviews())
            .singleWhere((item) => item.collection.id == collectionId)
            .coverPosterPath,
        isNull,
      );

      await repo.updateScene(
        draftId,
        filmId: (await repo.sceneById(draftId))!.filmId,
        timecode: '00:01:00',
        synopsis: 'A completed scene for a collection',
        notes: '',
        tagIds: {tagId},
        primaryTagId: tagId,
        isDraft: false,
      );
      expect(await repo.collectionScenes(collectionId), hasLength(1));
      expect(
        (await repo.collectionOverviews())
            .singleWhere((item) => item.collection.id == collectionId)
            .sceneCount,
        1,
      );

      await expectLater(repo.addCollection('  '), throwsArgumentError);
      await expectLater(repo.addCollection('x' * 61), throwsArgumentError);
      await expectLater(repo.addCollection('night shots'), throwsArgumentError);
      await repo.renameCollection(collectionId, 'Rain and neon');
      expect(
        (await repo.collectionOverviews())
            .singleWhere((item) => item.collection.id == collectionId)
            .collection
            .name,
        'Rain and neon',
      );
      await repo.deleteCollection(collectionId);
      expect(await repo.sceneById(draftId), isNotNull);
      expect(await repo.sceneById(sceneId), isNotNull);
      expect(await repo.collectionOverviews(), isEmpty);
      expect(
        await (await store.database).rawQuery('PRAGMA foreign_key_check'),
        isEmpty,
      );
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });

  testWidgets('Collections Remove and Undo work through the QA UI', (
    tester,
  ) async {
    final store = SceneTraceDatabase(
      filename: 'scene_trace_collections_ui_qa_test.db',
    );
    final path = await store.filePath;
    await deleteDatabase(path);
    try {
      final repo = SceneRepository(await store.database);
      final collectionId = await repo.addCollection('AAA QA action collection');
      final filmId = (await repo.films()).first.id;
      final tagId = (await repo.tags()).first.id;
      final sceneId = await repo.addScene(
        filmId: filmId,
        timecode: '00:02:00',
        synopsis: 'QA collection scene',
        notes: '',
        tagIds: {tagId},
        primaryTagId: tagId,
      );
      await repo.addScenesToCollection(collectionId, {sceneId});
      await tester.pumpWidget(
        MaterialApp(
          theme: buildSceneTraceTheme(),
          home: JournalScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Collections').last);
      await tester.pumpAndSettle();
      final collection = find.byKey(Key('collection-$collectionId'));
      await tester.ensureVisible(collection);
      await tester.pumpAndSettle();
      await tester.tap(collection);
      await tester.pumpAndSettle();
      final remove = find.text('Remove from collection');
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(await repo.collectionSceneIds(collectionId), isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await repo.collectionSceneIds(collectionId), {sceneId});
      expect(tester.takeException(), isNull);
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });
}
