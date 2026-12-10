import 'package:sqflite/sqflite.dart';

import 'models.dart';
import 'seed_data.dart';

class FilmAlreadyExists implements Exception {
  const FilmAlreadyExists();
}

abstract class SceneStore {
  Future<List<Film>> films();
  Future<List<FilmSummary>> filmSummaries();
  Future<List<JournalScene>> scenesForFilm(int filmId);
  Future<Film?> filmById(int id);
  Future<bool> deleteUnusedFilm(int id);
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
  Future<List<CollectionOverview>> collectionOverviews();
  Future<SceneCollection?> collectionById(int id);
  Future<List<JournalScene>> collectionScenes(int collectionId);
  Future<Set<int>> collectionSceneIds(int collectionId);
  Future<int> addCollection(String name);
  Future<void> renameCollection(int id, String name);
  Future<void> deleteCollection(int id);
  Future<void> addScenesToCollection(int collectionId, Set<int> sceneIds);
  Future<void> removeSceneFromCollection(int collectionId, int sceneId);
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
  Future<List<FilmSummary>> filmSummaries() async {
    final rows = await db.rawQuery('''
      SELECT Film.*,
        COUNT(CASE WHEN Scene.is_draft = 0 THEN 1 END) AS scene_count,
        COUNT(CASE WHEN Scene.is_draft = 1 THEN 1 END) AS draft_count
      FROM Film LEFT JOIN Scene ON Scene.film_id = Film.id
      GROUP BY Film.id
      ORDER BY Film.title COLLATE NOCASE, Film.id
    ''');
    return [
      for (final row in rows)
        FilmSummary(
          film: Film.fromMap(row),
          sceneCount: row['scene_count']! as int,
          draftCount: row['draft_count']! as int,
        ),
    ];
  }

  @override
  Future<List<JournalScene>> scenesForFilm(int filmId) =>
      _journal(filmId: filmId);

  @override
  Future<bool> deleteUnusedFilm(int id) async {
    final deleted = await db.delete(
      'Film',
      where: '''id = ? AND seed_key IS NULL AND NOT EXISTS (
        SELECT 1 FROM Scene WHERE Scene.film_id = Film.id
      )''',
      whereArgs: [id],
    );
    return deleted == 1;
  }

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
  }) => db.transaction((txn) async {
    String normalize(String value) =>
        value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    final sameYear = await txn.query(
      'Film',
      columns: ['title', 'director'],
      where: 'year = ?',
      whereArgs: [year],
    );
    final normalizedTitle = normalize(title);
    final normalizedDirector = normalize(director);
    if (sameYear.any(
      (film) =>
          normalize(film['title']! as String) == normalizedTitle &&
          normalize(film['director']! as String) == normalizedDirector,
    )) {
      throw const FilmAlreadyExists();
    }

    return txn.insert('Film', {
      'title': title.trim(),
      'director': director.trim(),
      'year': year,
      'runtime': runtimeMinutes,
      'format': format,
      'poster': poster,
    });
  });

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
  }) => _journal(query: query, tagIds: tagIds, sort: sort);

  Future<List<JournalScene>> _journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
    int? filmId,
    int? collectionId,
    bool publishedOnly = false,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    final searchTerm = query.trim();
    String? titleMatch;
    if (filmId != null) {
      where.add('Scene.film_id = ?');
      args.add(filmId);
    }
    if (collectionId != null) {
      where.add('''EXISTS (SELECT 1 FROM CollectionScene link
        WHERE link.collection_id = ? AND link.scene_id = Scene.id)''');
      args.add(collectionId);
    }
    if (publishedOnly) where.add('Scene.is_draft = 0');
    if (searchTerm.isNotEmpty) {
      titleMatch = '%$searchTerm%';
      where.add('''(Film.title LIKE ? OR Film.director LIKE ? OR
        Scene.synopsis LIKE ? OR Scene.notes LIKE ?)''');
      args.addAll([titleMatch, titleMatch, titleMatch, titleMatch]);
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
    if (titleMatch != null) {
      args.addAll(['$searchTerm%', '% $searchTerm%', titleMatch]);
    }
    final rows = await db.rawQuery('''
      SELECT Scene.*, Film.title AS film_title,
        Film.director AS film_director, Film.year AS film_year,
        Film.runtime AS film_runtime, Film.format AS film_format,
        Film.poster AS film_poster, Film.seed_key AS film_seed_key
      FROM Scene JOIN Film ON Film.id = Scene.film_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY ${titleMatch == null ? '' : '''CASE
        WHEN Film.title LIKE ? THEN 0
        WHEN Film.title LIKE ? THEN 1
        WHEN Film.title LIKE ? THEN 2
        ELSE 3
      END, '''}$order
    ''', args);
    final tagsByScene = <int, List<EmotionTag>>{};
    // Keep each IN query below SQLite's common 999-parameter limit.
    for (var offset = 0; offset < rows.length; offset += 900) {
      final ids = rows
          .skip(offset)
          .take(900)
          .map((row) => row['id']! as int)
          .toList();
      final tagRows = await db.rawQuery('''
        SELECT SceneTag.scene_id, Tag.* FROM SceneTag
        JOIN Tag ON Tag.id = SceneTag.tag_id
        JOIN Scene ON Scene.id = SceneTag.scene_id
        WHERE SceneTag.scene_id IN (${List.filled(ids.length, '?').join(',')})
        ORDER BY SceneTag.scene_id,
          CASE WHEN Tag.id = Scene.primary_tag_id THEN 0 ELSE 1 END,
          Tag.name COLLATE NOCASE
      ''', ids);
      for (final tagRow in tagRows) {
        (tagsByScene[tagRow['scene_id']! as int] ??= []).add(
          EmotionTag.fromMap(tagRow),
        );
      }
    }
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
          tags: tagsByScene[scene.id] ?? [],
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

  @override
  Future<List<CollectionOverview>> collectionOverviews() async {
    final rows = await db.rawQuery('''
      SELECT "Collection".*,
        COUNT(Scene.id) AS scene_count,
        (SELECT preview.image_path FROM CollectionScene cover_link
          JOIN Scene preview ON preview.id = cover_link.scene_id
          WHERE cover_link.collection_id = "Collection".id AND preview.is_draft = 0
          ORDER BY preview.created_at DESC, preview.id DESC LIMIT 1
        ) AS cover_scene_path,
        (SELECT Film.poster FROM CollectionScene cover_link
          JOIN Scene preview ON preview.id = cover_link.scene_id
          JOIN Film ON Film.id = preview.film_id
          WHERE cover_link.collection_id = "Collection".id AND preview.is_draft = 0
          ORDER BY preview.created_at DESC, preview.id DESC LIMIT 1
        ) AS cover_poster_path
      FROM "Collection"
      LEFT JOIN CollectionScene ON CollectionScene.collection_id = "Collection".id
       LEFT JOIN Scene ON Scene.id = CollectionScene.scene_id AND Scene.is_draft = 0
      GROUP BY "Collection".id
      ORDER BY "Collection".name COLLATE NOCASE, "Collection".id
    ''');
    return [
      for (final row in rows)
        CollectionOverview(
          collection: SceneCollection.fromMap(row),
          sceneCount: row['scene_count']! as int,
          draftCount: 0,
          coverScenePath: row['cover_scene_path'] as String?,
          coverPosterPath: row['cover_poster_path'] as String?,
        ),
    ];
  }

  @override
  Future<SceneCollection?> collectionById(int id) async {
    final rows = await db.query(
      'Collection',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SceneCollection.fromMap(rows.single);
  }

  @override
  Future<List<JournalScene>> collectionScenes(int collectionId) =>
      _journal(collectionId: collectionId, publishedOnly: true);

  @override
  Future<Set<int>> collectionSceneIds(int collectionId) async => {
    for (final row in await db.query(
      'CollectionScene',
      columns: ['scene_id'],
      where: 'collection_id = ?',
      whereArgs: [collectionId],
    ))
      row['scene_id']! as int,
  };

  @override
  Future<int> addCollection(String name) async {
    final validName = await _validCollectionName(name);
    return db.insert('Collection', {'name': validName, 'is_demo': 0});
  }

  @override
  Future<void> renameCollection(int id, String name) async {
    final validName = await _validCollectionName(name, exceptId: id);
    final changed = await db.update(
      'Collection',
      {'name': validName},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Collection no longer exists');
  }

  Future<String> _validCollectionName(String name, {int? exceptId}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 60) {
      throw ArgumentError.value(name, 'name', 'Use 1–60 characters');
    }
    final duplicates = await db.rawQuery(
      'SELECT id FROM "Collection" WHERE name = ? COLLATE NOCASE'
      '${exceptId == null ? '' : ' AND id != ?'} LIMIT 1',
      [trimmed, ?exceptId],
    );
    if (duplicates.isNotEmpty) {
      throw ArgumentError('Collection name already exists');
    }
    return trimmed;
  }

  @override
  Future<void> deleteCollection(int id) async {
    await db.delete('Collection', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addSceneToCollection(int collectionId, int sceneId) async {
    await addScenesToCollection(collectionId, {sceneId});
  }

  @override
  Future<void> addScenesToCollection(int collectionId, Set<int> sceneIds) =>
      db.transaction((txn) async {
        if (sceneIds.isEmpty) return;
        final collection = await txn.query(
          'Collection',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [collectionId],
          limit: 1,
        );
        if (collection.isEmpty) throw StateError('Collection no longer exists');
        final ids = sceneIds.toList();
        for (var offset = 0; offset < ids.length; offset += 900) {
          final chunk = ids.skip(offset).take(900).toList();
          final scenes = await txn.query(
            'Scene',
            columns: ['id', 'is_draft'],
            where: 'id IN (${List.filled(chunk.length, '?').join(',')})',
            whereArgs: chunk,
          );
          if (scenes.length != chunk.length ||
              scenes.any((scene) => scene['is_draft'] != 0)) {
            throw StateError('Only existing published scenes can be added');
          }
        }
        for (final sceneId in sceneIds) {
          await txn.insert('CollectionScene', {
            'collection_id': collectionId,
            'scene_id': sceneId,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      });

  @override
  Future<void> removeSceneFromCollection(int collectionId, int sceneId) async {
    await db.delete(
      'CollectionScene',
      where: 'collection_id = ? AND scene_id = ?',
      whereArgs: [collectionId, sceneId],
    );
  }

  Future<void> reseed() => db.transaction(seedDatabase);

  /// Removes sample scenes and collections only; the film catalog stays intact.
  Future<void> removeDemoData() => db.transaction((txn) async {
    await txn.delete('Scene', where: 'is_demo = 1');
    await txn.delete('Collection', where: 'is_demo = 1');
  });
}
