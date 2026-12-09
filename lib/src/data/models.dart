class Film {
  const Film({
    required this.id,
    required this.title,
    required this.director,
    required this.year,
    required this.runtimeMinutes,
    required this.format,
    required this.poster,
    required this.seedKey,
  });

  final int id;
  final String title;
  final String director;
  final int year;
  final int? runtimeMinutes;
  final String? format;
  final String poster;
  final String? seedKey;

  factory Film.fromMap(Map<String, Object?> map) => Film(
    id: map['id']! as int,
    title: map['title']! as String,
    director: map['director']! as String,
    year: map['year']! as int,
    runtimeMinutes: map['runtime'] as int?,
    format: map['format'] as String?,
    poster: map['poster']! as String,
    seedKey: map['seed_key'] as String?,
  );
}

class FilmSummary {
  const FilmSummary({
    required this.film,
    required this.sceneCount,
    required this.draftCount,
  });

  final Film film;
  final int sceneCount;
  final int draftCount;
}

class SceneEntry {
  const SceneEntry({
    required this.id,
    required this.filmId,
    required this.timecode,
    required this.synopsis,
    required this.notes,
    required this.primaryTagId,
    required this.isFavourite,
    required this.isDraft,
    required this.createdAt,
    required this.imagePath,
    required this.isDemo,
    required this.seedKey,
  });

  final int id;
  final int filmId;
  final String timecode;
  final String synopsis;
  final String notes;
  final int? primaryTagId;
  final bool isFavourite;
  final bool isDraft;
  final DateTime createdAt;
  final String? imagePath;
  final bool isDemo;
  final String? seedKey;

  /// Also handles old demo rows before their on-open cleanup has run.
  String get displayNotes {
    const demoPrefix = 'Demo entry; timecode is illustrative. ';
    if (isDemo && notes.startsWith(demoPrefix)) {
      return notes.substring(demoPrefix.length);
    }
    return notes;
  }

  factory SceneEntry.fromMap(Map<String, Object?> map) => SceneEntry(
    id: map['id']! as int,
    filmId: map['film_id']! as int,
    timecode: map['timecode']! as String,
    synopsis: map['synopsis']! as String,
    notes: map['notes']! as String,
    primaryTagId: map['primary_tag_id'] as int?,
    isFavourite: map['is_favourite'] == 1,
    isDraft: map['is_draft'] == 1,
    createdAt: DateTime.parse(map['created_at']! as String),
    imagePath: map['image_path'] as String?,
    isDemo: map['is_demo'] == 1,
    seedKey: map['seed_key'] as String?,
  );
}

enum JournalSort { recent, film, timecode }

class JournalScene {
  const JournalScene({
    required this.scene,
    required this.film,
    required this.tags,
  });

  final SceneEntry scene;
  final Film film;
  final List<EmotionTag> tags;
}

class EmotionTag {
  const EmotionTag({
    required this.id,
    required this.name,
    required this.isCustom,
  });

  final int id;
  final String name;
  final bool isCustom;

  factory EmotionTag.fromMap(Map<String, Object?> map) => EmotionTag(
    id: map['id']! as int,
    name: map['name']! as String,
    isCustom: map['is_custom'] == 1,
  );
}

class SceneTagLink {
  const SceneTagLink({required this.sceneId, required this.tagId});

  final int sceneId;
  final int tagId;

  factory SceneTagLink.fromMap(Map<String, Object?> map) => SceneTagLink(
    sceneId: map['scene_id']! as int,
    tagId: map['tag_id']! as int,
  );
}

class SceneCollection {
  const SceneCollection({
    required this.id,
    required this.name,
    required this.isDemo,
    required this.seedKey,
  });

  final int id;
  final String name;
  final bool isDemo;
  final String? seedKey;

  factory SceneCollection.fromMap(Map<String, Object?> map) => SceneCollection(
    id: map['id']! as int,
    name: map['name']! as String,
    isDemo: map['is_demo'] == 1,
    seedKey: map['seed_key'] as String?,
  );
}

class CollectionOverview {
  const CollectionOverview({
    required this.collection,
    required this.sceneCount,
    required this.draftCount,
    required this.coverScenePath,
    required this.coverPosterPath,
  });

  final SceneCollection collection;
  final int sceneCount;
  final int draftCount;
  final String? coverScenePath;
  final String? coverPosterPath;
}

class CollectionSceneLink {
  const CollectionSceneLink({
    required this.collectionId,
    required this.sceneId,
  });

  final int collectionId;
  final int sceneId;

  factory CollectionSceneLink.fromMap(Map<String, Object?> map) =>
      CollectionSceneLink(
        collectionId: map['collection_id']! as int,
        sceneId: map['scene_id']! as int,
      );
}
