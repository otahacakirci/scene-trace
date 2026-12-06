import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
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
      final initial = await repo.collectionOverviews();
      expect(initial, hasLength(3));
      expect(
        initial.map((item) => item.sceneCount).reduce((a, b) => a + b),
        15,
      );

      final collectionId = await repo.addCollection('Night shots');
      final sceneId = (await repo.journal()).first.scene.id;
      final draftId = await repo.addScene(
        filmId: (await repo.films()).first.id,
        timecode: '00:01:00',
        synopsis: 'A draft for a collection',
        notes: '',
        tagIds: {},
        isDraft: true,
      );
      await repo.addScenesToCollection(collectionId, {sceneId, draftId});
      await repo.addScenesToCollection(collectionId, {sceneId});
      final overview = (await repo.collectionOverviews()).singleWhere(
        (item) => item.collection.id == collectionId,
      );
      expect(overview.sceneCount, 1);
      expect(overview.draftCount, 1);
      expect(overview.coverPosterPath, isNotNull);
      expect(await repo.collectionSceneIds(collectionId), {sceneId, draftId});
      expect(await repo.collectionScenes(collectionId), hasLength(2));

      await repo.removeSceneFromCollection(collectionId, sceneId);
      expect(await repo.collectionSceneIds(collectionId), {draftId});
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
      expect(await repo.collectionOverviews(), hasLength(3));
      expect(
        await (await store.database).rawQuery('PRAGMA foreign_key_check'),
        isEmpty,
      );
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });
}
