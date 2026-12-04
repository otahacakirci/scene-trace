import 'package:sqflite/sqflite.dart';

import 'models.dart';
import 'seed_data.dart';

abstract class SceneStore {
  Future<List<Film>> films();
  Future<Film?> filmById(int id);
  Future<int> addFilm({
    required String title,
    required String director,
    required int year,
    int? runtimeMinutes,
    String? format,
    String poster,
  });
  Future<List<EmotionTag>> tags();
  Future<int> addCustomTag(String name);
  Future<List<JournalScene>> journal({
    String query,
    Set<int> tagIds,
    JournalSort sort,
  });
  Future<Map<int, int>> tagCounts();
  Future<SceneEntry?> sceneById(int id);
  Future<List<EmotionTag>> tagsForScene(int sceneId);
  Future<int> addScene({
    required int filmId,
    required String timecode,
    required String synopsis,
    required String notes,
    required Set<int> tagIds,
    int? primaryTagId,
    bool isFavourite,
    bool isDraft,
    String? imagePath,
  });
  Future<void> updateScene(
    int id, {
    required int filmId,
    required String timecode,
    required String synopsis,
    required String notes,
    required Set<int> tagIds,
    int? primaryTagId,
    required bool isDraft,
  });
  Future<void> setFavourite(int id, bool value);
  Future<void> deleteScene(int id);
}

class SceneRepository implements SceneStore {
  const SceneRepository(this.db);

  final Database db;

  @override
  Future<List<Film>> films() async => (await db.query(
    'Film',
    orderBy: 'title COLLATE NOCASE',
  )).map(Film.fromMap).toList();

  @override
  Future<Film?> filmById(int id) async {
    final rows = await db.query(
      'Film',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Film.fromMap(rows.single);
  }

  @override
  Future<SceneEntry?> sceneById(int id) async {
    final rows = await db.query(
      'Scene',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SceneEntry.fromMap(rows.single);
  }

  @override
  Future<int> addFilm({
    required String title,
    required String director,
    required int year,
    int? runtimeMinutes,
    String? format,
    String poster = posterPlaceholder,
  }) {
    return db.insert('Film', {
      'title': title.trim(),
      'director': director.trim(),
      'year': year,
      'runtime': runtimeMinutes,
      'format': format,
      'poster': poster,
    });
  }

  @override
  Future<List<EmotionTag>> tags() async => (await db.query(
    'Tag',
    orderBy: 'name COLLATE NOCASE',
  )).map(EmotionTag.fromMap).toList();

  @override
  Future<int> addCustomTag(String name) =>
      db.insert('Tag', {'name': name.trim(), 'is_custom': 1});

  @override
  Future<Map<int, int>> tagCounts() async {
    final rows = await db.rawQuery('''
      SELECT Tag.id, COUNT(SceneTag.scene_id) AS scene_count
      FROM Tag LEFT JOIN SceneTag ON SceneTag.tag_id = Tag.id
      GROUP BY Tag.id
    ''');
    return {
      for (final row in rows) row['id']! as int: row['scene_count']! as int,
    };
  }

  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      where.add('''(Film.title LIKE ? OR Film.director LIKE ? OR
        Scene.synopsis LIKE ? OR Scene.notes LIKE ?)''');
      final term = '%${query.trim()}%';
      args.addAll([term, term, term, term]);
    }
    if (tagIds.isNotEmpty) {
      where.add(
        '''EXISTS (SELECT 1 FROM SceneTag filter_tag
        WHERE filter_tag.scene_id = Scene.id AND
        filter_tag.tag_id IN (${List.filled(tagIds.length, '?').join(',')}))''',
      );
      args.addAll(tagIds);
    }
    final order = switch (sort) {
      JournalSort.recent => 'Scene.created_at DESC, Scene.id DESC',
      JournalSort.film => 'Film.title COLLATE NOCASE ASC, Scene.timecode ASC',
      JournalSort.timecode =>
        'Scene.timecode ASC, Film.title COLLATE NOCASE ASC',
    };
    final rows = await db.rawQuery('''
      SELECT Scene.*, Film.title AS film_title,
        Film.director AS film_director, Film.year AS film_year,
        Film.runtime AS film_runtime, Film.format AS film_format,
        Film.poster AS film_poster, Film.seed_key AS film_seed_key
      FROM Scene JOIN Film ON Film.id = Scene.film_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY $order
    ''', args);
    final result = <JournalScene>[];
    for (final row in rows) {
      final scene = SceneEntry.fromMap(row);
      result.add(
        JournalScene(
          scene: scene,
          film: Film.fromMap({
            'id': scene.filmId,
            'title': row['film_title'],
            'director': row['film_director'],
            'year': row['film_year'],
            'runtime': row['film_runtime'],
            'format': row['film_format'],
            'poster': row['film_poster'],
            'seed_key': row['film_seed_key'],
          }),
          tags: await tagsForScene(scene.id),
        ),
      );
    }
    return result;
  }

  Future<List<SceneEntry>> scenes({bool includeDemo = true}) async =>
      (await db.query(
        'Scene',
        where: includeDemo ? null : 'is_demo = 0',
        orderBy: 'created_at DESC, id DESC',
      )).map(SceneEntry.fromMap).toList();

  @override
  Future<List<EmotionTag>> tagsForScene(int sceneId) async =>
      (await db.rawQuery(
        '''
        SELECT Tag.* FROM Tag
        JOIN SceneTag ON SceneTag.tag_id = Tag.id
        WHERE SceneTag.scene_id = ?
        ORDER BY CASE WHEN Tag.id =
          (SELECT primary_tag_id FROM Scene WHERE id = ?) THEN 0 ELSE 1 END,
          Tag.name COLLATE NOCASE
      ''',
        [sceneId, sceneId],
      )).map(EmotionTag.fromMap).toList();

  @override
  Future<int> addScene({
    required int filmId,
    required String timecode,
    required String synopsis,
    required String notes,
    required Set<int> tagIds,
    int? primaryTagId,
    bool isFavourite = false,
    bool isDraft = false,
    String? imagePath,
  }) async {
    await _validateScene(
      filmId,
      timecode,
      synopsis,
      tagIds,
      primaryTagId,
      isDraft,
    );

    return db.transaction((txn) async {
      final sceneId = await txn.insert('Scene', {
        'film_id': filmId,
        'timecode': timecode,
        'synopsis': synopsis.trim(),
        'notes': notes.trim(),
        'primary_tag_id': primaryTagId,
        'is_favourite': isFavourite ? 1 : 0,
        'is_draft': isDraft ? 1 : 0,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'image_path': imagePath,
        'is_demo': 0,
      });
      for (final tagId in tagIds) {
        await txn.insert('SceneTag', {'scene_id': sceneId, 'tag_id': tagId});
      }
      return sceneId;
    });
  }

  @override
  Future<void> updateScene(
    int id, {
    required int filmId,
    required String timecode,
    required String synopsis,
    required String notes,
    required Set<int> tagIds,
    int? primaryTagId,
    required bool isDraft,
  }) async {
    await _validateScene(
      filmId,
      timecode,
      synopsis,
      tagIds,
      primaryTagId,
      isDraft,
    );
    await db.transaction((txn) async {
      final changed = await txn.update(
        'Scene',
        {
          'film_id': filmId,
          'timecode': timecode,
          'synopsis': synopsis.trim(),
          'notes': notes.trim(),
          'primary_tag_id': primaryTagId,
          'is_draft': isDraft ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (changed != 1) {
        throw StateError('Scene no longer exists');
      }
      await txn.delete('SceneTag', where: 'scene_id = ?', whereArgs: [id]);
      for (final tagId in tagIds) {
        await txn.insert('SceneTag', {'scene_id': id, 'tag_id': tagId});
      }
    });
  }

  @override
  Future<void> setFavourite(int id, bool value) async {
    await db.update(
      'Scene',
      {'is_favourite': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteScene(int id) async {
    await db.delete('Scene', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _validateScene(
    int filmId,
    String timecode,
    String synopsis,
    Set<int> tagIds,
    int? primaryTagId,
    bool isDraft,
  ) async {
    final time = RegExp(r'^(\d{2}):(\d{2}):(\d{2})$').firstMatch(timecode);
    if (time == null || int.parse(time[2]!) > 59 || int.parse(time[3]!) > 59) {
      throw ArgumentError.value(timecode, 'timecode', 'Use HH:MM:SS');
    }
    final film = await filmById(filmId);
    if (film == null) {
      throw ArgumentError.value(filmId, 'filmId', 'Film not found');
    }
    final seconds =
        int.parse(time[1]!) * 3600 +
        int.parse(time[2]!) * 60 +
        int.parse(time[3]!);
    if (film.runtimeMinutes != null && seconds > film.runtimeMinutes! * 60) {
      throw ArgumentError.value(timecode, 'timecode', 'Beyond film runtime');
    }
    if (synopsis.trim().isEmpty || synopsis.trim().length > 200) {
      throw ArgumentError.value(
        synopsis,
        'synopsis',
        'Must contain 1–200 characters',
      );
    }
    if (!isDraft && primaryTagId == null) {
      throw ArgumentError('A published scene needs a primary emotion');
    }
    if (primaryTagId != null && !tagIds.contains(primaryTagId)) {
      throw ArgumentError('Primary emotion must be among scene tags');
    }
  }

  Future<List<SceneCollection>> collections() async => (await db.query(
    'Collection',
    orderBy: 'name COLLATE NOCASE',
  )).map(SceneCollection.fromMap).toList();

  Future<int> addCollection(String name) =>
      db.insert('Collection', {'name': name.trim(), 'is_demo': 0});

  Future<void> addSceneToCollection(int collectionId, int sceneId) async {
    await db.insert('CollectionScene', {
      'collection_id': collectionId,
      'scene_id': sceneId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> reseed() => db.transaction(seedDatabase);

  /// Removes sample scenes and collections only; the film catalog stays intact.
  Future<void> removeDemoData() => db.transaction((txn) async {
    await txn.delete('Scene', where: 'is_demo = 1');
    await txn.delete('Collection', where: 'is_demo = 1');
  });
}
