import 'package:sqflite/sqflite.dart';

import 'catalog_films.dart';

const posterPlaceholder = 'assets/images/posters/placeholder_poster.png';
const scenePlaceholder = 'assets/images/scenes/placeholder_scene.png';

String seededPosterPath(String filmKey) =>
    'assets/images/posters/$filmKey.webp';
String seededScenePath(String sceneKey) =>
    'assets/images/scenes/$sceneKey.webp';

// Format means theatrical aspect ratio. Null means no single ratio was verified.
const _films = <(String, String, String, int, int, String?)>[
  ('interstellar', 'Interstellar', 'Christopher Nolan', 2014, 169, null),
  ('inception', 'Inception', 'Christopher Nolan', 2010, 148, '2.39:1'),
  ('fight_club', 'Fight Club', 'David Fincher', 1999, 139, '2.39:1'),
  (
    'blade_runner_2049',
    'Blade Runner 2049',
    'Denis Villeneuve',
    2017,
    164,
    '2.39:1',
  ),
  ('truman_show', 'The Truman Show', 'Peter Weir', 1998, 103, '1.66:1'),
  (
    'shawshank',
    'The Shawshank Redemption',
    'Frank Darabont',
    1994,
    142,
    '1.85:1',
  ),
  (
    'grand_budapest',
    'The Grand Budapest Hotel',
    'Wes Anderson',
    2014,
    99,
    null,
  ),
  ('the_pianist', 'The Pianist', 'Roman Polanski', 2002, 150, null),
  ('dark_knight', 'The Dark Knight', 'Christopher Nolan', 2008, 152, null),
  ('whiplash', 'Whiplash', 'Damien Chazelle', 2014, 106, '2.39:1'),
  ('se7en', 'Se7en', 'David Fincher', 1995, 127, '2.39:1'),
  ('pulp_fiction', 'Pulp Fiction', 'Quentin Tarantino', 1994, 154, '2.39:1'),
  ('prestige', 'The Prestige', 'Christopher Nolan', 2006, 130, '2.39:1'),
  ('parasite', 'Parasite', 'Bong Joon Ho', 2019, 132, null),
  ('lilya', 'Lilya 4-ever', 'Lukas Moodysson', 2002, 109, '1.85:1'),
  (
    'eternal_sunshine',
    'Eternal Sunshine of the Spotless Mind',
    'Michel Gondry',
    2004,
    108,
    '1.85:1',
  ),
  (
    'matrix',
    'The Matrix',
    'Lana Wachowski & Lilly Wachowski',
    1999,
    136,
    '2.39:1',
  ),
  (
    'good_will_hunting',
    'Good Will Hunting',
    'Gus Van Sant',
    1997,
    126,
    '1.85:1',
  ),
  ('green_mile', 'The Green Mile', 'Frank Darabont', 1999, 189, '1.85:1'),
  ('taxi_driver', 'Taxi Driver', 'Martin Scorsese', 1976, 114, '1.85:1'),
];

const _tags = [
  'Goosebumps',
  'Melancholic',
  'Heartbreaking',
  'Shocking',
  'Nostalgic',
  'Tense',
  'Mind-blowing',
  'Bittersweet',
  'Inspiring',
  'Joyful',
  'Romantic',
  'Unsettling',
  'Peaceful',
  'Awe',
  'Fear',
];

const _collections = <(String, String)>[
  ('unforgettable', 'Unforgettable Moments'),
  ('cinematic', 'Cinematic Masterpieces'),
  ('heartbreaking', 'Heartbreaking Scenes'),
];

class _DemoScene {
  const _DemoScene(
    this.key,
    this.filmKey,
    this.timecode,
    this.synopsis,
    this.note,
    this.tags,
    this.collections, {
    this.favourite = false,
  });

  final String key;
  final String filmKey;
  final String timecode;
  final String synopsis;
  final String note;
  final List<String> tags;
  final List<String> collections;
  final bool favourite;
}

// All timecodes are illustrative demo values, not verified positions in a cut.
const _scenes = <_DemoScene>[
  _DemoScene(
    'messages',
    'interstellar',
    '01:18:30',
    'A father faces years of messages that arrived while he was away.',
    'The static camera gives the emotions room to unfold; the quiet makes each pause heavier.',
    ['Heartbreaking', 'Goosebumps'],
    ['unforgettable', 'heartbreaking'],
    favourite: true,
  ),
  _DemoScene(
    'corridor',
    'inception',
    '00:54:20',
    'A corridor seems to rotate while the fight keeps moving.',
    'The shifting horizon turns a familiar hallway into a physical puzzle.',
    ['Awe', 'Tense'],
    ['cinematic'],
  ),
  _DemoScene(
    'split',
    'fight_club',
    '01:35:10',
    'The narrator begins to question the gap between memory and action.',
    'Abrupt edits make the uncertainty feel immediate rather than explained.',
    ['Unsettling', 'Shocking'],
    ['unforgettable'],
  ),
  _DemoScene(
    'snow',
    'blade_runner_2049',
    '02:31:00',
    'K rests in the snow as the city continues beyond him.',
    'Cool light and a restrained score let a small gesture feel enormous.',
    ['Melancholic', 'Awe'],
    ['cinematic', 'heartbreaking'],
    favourite: true,
  ),
  _DemoScene(
    'boundary',
    'truman_show',
    '00:44:30',
    'Truman tests a routine that suddenly feels too carefully arranged.',
    'Bright surfaces become uneasy once every reaction starts to look rehearsed.',
    ['Unsettling', 'Goosebumps'],
    ['unforgettable'],
  ),
  _DemoScene(
    'rain',
    'shawshank',
    '02:08:45',
    'A figure stands in the rain after a long passage through darkness.',
    'The open frame makes relief feel almost physical.',
    ['Inspiring', 'Peaceful'],
    ['unforgettable'],
    favourite: true,
  ),
  _DemoScene(
    'lobby',
    'grand_budapest',
    '00:31:00',
    'Gustave and Zero cross the hotel lobby in perfect rhythm.',
    'Symmetry and quick movement turn a busy space into a precise little dance.',
    ['Nostalgic', 'Joyful'],
    ['cinematic'],
  ),
  _DemoScene(
    'piano',
    'the_pianist',
    '01:50:00',
    'A quiet performance interrupts an otherwise tense encounter.',
    'The room stays still while the music carries the weight of what cannot be said.',
    ['Heartbreaking', 'Awe'],
    ['heartbreaking'],
  ),
  _DemoScene(
    'ferries',
    'dark_knight',
    '02:03:00',
    'Two groups wait as a terrible choice hangs between them.',
    'Cutting between separate spaces keeps the pressure rising without spectacle.',
    ['Tense', 'Fear'],
    ['unforgettable'],
  ),
  _DemoScene(
    'finale',
    'whiplash',
    '01:36:00',
    'A performance grows from confrontation into a fierce exchange.',
    'Rhythm, close framing, and breathless edits make the music feel like a contest.',
    ['Goosebumps', 'Tense'],
    ['cinematic'],
    favourite: true,
  ),
  _DemoScene(
    'basement',
    'parasite',
    '01:28:00',
    'A hidden part of the house changes the meaning of its familiar rooms.',
    'The descent turns the architecture itself into a source of dread.',
    ['Shocking', 'Unsettling'],
    ['unforgettable'],
  ),
  _DemoScene(
    'memory',
    'eternal_sunshine',
    '01:12:00',
    'A cherished place begins to fade around two people.',
    'The dissolving space makes a private loss visible without spelling it out.',
    ['Bittersweet', 'Melancholic'],
    ['heartbreaking', 'cinematic'],
  ),
];

Future<int> _idFor(DatabaseExecutor db, String table, String key) async {
  final rows = await db.query(
    table,
    columns: ['id'],
    where: 'seed_key = ?',
    whereArgs: [key],
  );
  return rows.single['id']! as int;
}

/// Call inside a transaction (including sqflite's onCreate transaction).
/// Stable seed keys and INSERT OR IGNORE preserve existing user and demo edits.
Future<void> seedDatabase(DatabaseExecutor db) async {
  final filmIds = <String, int>{};
  for (final (key, title, director, year, runtime, format) in _films) {
    await db.insert('Film', {
      'seed_key': key,
      'title': title,
      'director': director,
      'year': year,
      'runtime': runtime,
      'format': format,
      'poster': seededPosterPath(key),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    filmIds[key] = await _idFor(db, 'Film', key);
  }

  final tagIds = <String, int>{};
  for (final name in _tags) {
    await db.insert('Tag', {
      'name': name,
      'is_custom': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final rows = await db.query(
      'Tag',
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
    );
    tagIds[name] = rows.single['id']! as int;
  }

  final collectionIds = <String, int>{};
  for (final (key, name) in _collections) {
    await db.insert('Collection', {
      'seed_key': key,
      'name': name,
      'is_demo': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    collectionIds[key] = await _idFor(db, 'Collection', key);
  }

  for (var index = 0; index < _scenes.length; index++) {
    final scene = _scenes[index];
    await db.insert('Scene', {
      'seed_key': scene.key,
      'film_id': filmIds[scene.filmKey],
      'timecode': scene.timecode,
      'synopsis': scene.synopsis,
      'notes': scene.note,
      'primary_tag_id': tagIds[scene.tags.first],
      'is_favourite': scene.favourite ? 1 : 0,
      'is_draft': 0,
      'created_at': DateTime.utc(2026, 1, 1, 12, index).toIso8601String(),
      'image_path': seededScenePath(scene.key),
      'is_demo': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final sceneId = await _idFor(db, 'Scene', scene.key);
    for (final tag in scene.tags) {
      await db.insert('SceneTag', {
        'scene_id': sceneId,
        'tag_id': tagIds[tag],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final collection in scene.collections) {
      await db.insert('CollectionScene', {
        'collection_id': collectionIds[collection],
        'scene_id': sceneId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }
}

/// Refreshes only unchanged demo placeholder paths in databases created
/// before the local image assets were added. User records and edits are kept.
/// Adds catalog films the database does not have yet, on every open, so
/// existing installs get new films without losing anything. A film the user
/// already added by hand (same title, director and year) is left alone.
Future<void> addMissingCatalogFilms(DatabaseExecutor db) async {
  String normalize(Object? value) =>
      (value! as String).trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final rows = await db.query(
    'Film',
    columns: ['id', 'seed_key', 'title', 'director', 'year', 'poster'],
    orderBy: 'id',
  );
  final keys = {for (final row in rows) row['seed_key']};
  // Films the user added by hand, by title|director|year (oldest first).
  final manual = <String, Map<String, Object?>>{};
  for (final row in rows) {
    if (row['seed_key'] != null) continue;
    manual.putIfAbsent(
      '${normalize(row['title'])}|${normalize(row['director'])}|${row['year']}',
      () => row,
    );
  }
  for (final (key, title, director, year, runtime, format) in catalogFilms) {
    if (keys.contains(key)) continue;
    final own = manual['${normalize(title)}|${normalize(director)}|$year'];
    if (own != null) {
      // The user already has this film: link their row to the catalog so it
      // gets the reference profile, and the catalog poster unless they set
      // their own. Their scenes and text stay as they are.
      final poster = own['poster'] as String?;
      await db.update(
        'Film',
        {
          'seed_key': key,
          if (poster == null || poster.isEmpty || poster == posterPlaceholder)
            'poster': seededPosterPath(key),
        },
        where: 'id = ? AND seed_key IS NULL',
        whereArgs: [own['id']],
      );
      continue;
    }
    await db.insert('Film', {
      'seed_key': key,
      'title': title,
      'director': director,
      'year': year,
      'runtime': runtime,
      'format': format,
      'poster': seededPosterPath(key),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}

Future<void> updateDemoImagePaths(DatabaseExecutor db) async {
  for (final (key, _, _, _, _, _) in catalogFilms) {
    await db.update(
      'Film',
      {'poster': seededPosterPath(key)},
      where: 'seed_key = ? AND poster = ?',
      whereArgs: [key, posterPlaceholder],
    );
  }
  for (final scene in _scenes) {
    await db.update(
      'Scene',
      {'image_path': seededScenePath(scene.key)},
      where: 'is_demo = 1 AND seed_key = ? AND (image_path IS NULL OR image_path = ?)',
      whereArgs: [scene.key, scenePlaceholder],
    );
  }
}

/// Removes an old UI disclaimer from demo notes without changing the note text
/// that follows it. Personal scenes and already edited demo notes are untouched.
Future<void> separateDemoNoteDisclaimer(DatabaseExecutor db) async {
  const prefix = 'Demo entry; timecode is illustrative. ';
  final rows = await db.query(
    'Scene',
    columns: ['id', 'notes'],
    where: 'is_demo = 1 AND seed_key IS NOT NULL',
  );
  for (final row in rows) {
    final notes = row['notes']! as String;
    if (notes.startsWith(prefix)) {
      await db.update(
        'Scene',
        {'notes': notes.substring(prefix.length)},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }
}
