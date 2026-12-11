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
    this.image = true,
  });

  final String key;
  final String filmKey;
  final String timecode;
  final String synopsis;
  final String note;
  final List<String> tags;
  final List<String> collections;
  final bool favourite;

  /// False for scenes without a bundled still; the app shows the film poster.
  final bool image;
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

/// Second batch of sample scenes: two more for each demo film, so every
/// demo film has three and Film Comparison is not an "early read". They have
/// no bundled stills; the app shows the film poster instead. Added on create
/// and, for older installs, once by the version 2 migration.
const _moreScenes = <_DemoScene>[
  _DemoScene(
    'docking',
    'interstellar',
    '02:06:00',
    'Cooper spins the Ranger to dock with the damaged, spinning Endurance.',
    'The silence of space and the rising organ make every second of the manoeuvre count.',
    ['Goosebumps', 'Tense'],
    [],
    image: false,
  ),
  _DemoScene(
    'wave',
    'interstellar',
    '00:58:00',
    'On Miller\'s planet, what look like distant mountains turn out to be a giant wave.',
    'The scale is revealed slowly, and the ticking clock turns wonder into dread.',
    ['Awe', 'Fear'],
    [],
    image: false,
  ),
  _DemoScene(
    'paris_fold',
    'inception',
    '00:28:00',
    'Ariadne folds the streets of Paris up and over their heads.',
    'The city bends without a cut, so the rules of the dream feel real.',
    ['Mind-blowing', 'Awe'],
    [],
    image: false,
  ),
  _DemoScene(
    'spinning_top',
    'inception',
    '02:20:00',
    'Back home, Cobb spins the top and walks away before it falls.',
    'Cutting away at the wobble leaves the question with the audience.',
    ['Mind-blowing', 'Bittersweet'],
    [],
    image: false,
  ),
  _DemoScene(
    'chemical_burn',
    'fight_club',
    '01:00:00',
    'Tyler gives the narrator a chemical burn and will not let him look away.',
    'Flash cuts to escape the pain make the moment harder, not easier, to watch.',
    ['Shocking', 'Unsettling'],
    [],
    image: false,
  ),
  _DemoScene(
    'skyline',
    'fight_club',
    '02:15:00',
    'The narrator and Marla hold hands as the buildings outside begin to fall.',
    'A calm song over total collapse leaves an uneasy, strange calm.',
    ['Mind-blowing', 'Unsettling'],
    [],
    image: false,
  ),
  _DemoScene(
    'rooftop_rain',
    'blade_runner_2049',
    '00:50:00',
    'Joi steps onto the rooftop and feels the rain for the first time.',
    'A small, ordinary sensation becomes the most human moment in the film.',
    ['Bittersweet', 'Romantic'],
    [],
    image: false,
  ),
  _DemoScene(
    'hologram',
    'blade_runner_2049',
    '02:10:00',
    'A giant hologram of Joi leans down from an advert to speak to K.',
    'The same words he once believed now sound hollow, and he simply walks on.',
    ['Melancholic', 'Unsettling'],
    [],
    image: false,
  ),
  _DemoScene(
    'storm',
    'truman_show',
    '01:28:00',
    'Truman sails on into a storm the producers create to stop him.',
    'Every wave the control room adds makes his refusal to turn back bigger.',
    ['Tense', 'Inspiring'],
    [],
    image: false,
  ),
  _DemoScene(
    'exit',
    'truman_show',
    '01:36:00',
    'Truman climbs the steps to the exit door and takes a final bow.',
    'The painted sky and the open door turn a goodbye into a release.',
    ['Inspiring', 'Bittersweet'],
    [],
    image: false,
  ),
  _DemoScene(
    'rooftop_beer',
    'shawshank',
    '00:40:00',
    'Andy earns cold beer for the crew tarring the prison roof.',
    'For a few minutes the yard feels like an ordinary summer afternoon.',
    ['Peaceful', 'Joyful'],
    [],
    image: false,
  ),
  _DemoScene(
    'opera',
    'shawshank',
    '01:15:00',
    'Andy locks the office door and plays an opera record over the speakers.',
    'The whole yard stops; the music says what the men cannot.',
    ['Goosebumps', 'Inspiring'],
    [],
    image: false,
  ),
  _DemoScene(
    'sled_chase',
    'grand_budapest',
    '01:20:00',
    'Gustave and Zero chase a killer down a snowy slope on a sled.',
    'Toy-like miniatures keep a deadly chase light and absurd.',
    ['Joyful', 'Tense'],
    [],
    image: false,
  ),
  _DemoScene(
    'old_hotel',
    'grand_budapest',
    '01:35:00',
    'Zero explains why he keeps the old hotel as it is.',
    'The faded rooms hold a world, and a friend, that no longer exist.',
    ['Nostalgic', 'Bittersweet'],
    [],
    image: false,
  ),
  _DemoScene(
    'ghetto_wall',
    'the_pianist',
    '00:40:00',
    'Szpilman watches a wall rise around the Warsaw ghetto.',
    'Ordinary streets closing in, brick by brick, feel worse than any battle.',
    ['Heartbreaking', 'Melancholic'],
    [],
    image: false,
  ),
  _DemoScene(
    'trains',
    'the_pianist',
    '01:00:00',
    'His family is taken to the trains while he is pulled out of the line.',
    'He walks away through an empty square; surviving looks like losing everything.',
    ['Heartbreaking', 'Fear'],
    [],
    image: false,
  ),
  _DemoScene(
    'interrogation',
    'dark_knight',
    '01:30:00',
    'Batman interrogates the Joker in a police station room.',
    'The harder Batman hits, the more control the Joker seems to have.',
    ['Tense', 'Unsettling'],
    [],
    image: false,
  ),
  _DemoScene(
    'hospital',
    'dark_knight',
    '01:50:00',
    'The Joker walks away as the hospital behind him explodes.',
    'A pause in the blasts turns the spectacle into something darkly comic.',
    ['Shocking', 'Unsettling'],
    [],
    image: false,
  ),
  _DemoScene(
    'tempo',
    'whiplash',
    '00:30:00',
    'Fletcher stops rehearsal again and again over a single tempo.',
    'Every count-in becomes a threat; the room holds its breath with Andrew.',
    ['Tense', 'Fear'],
    [],
    image: false,
  ),
  _DemoScene(
    'crash',
    'whiplash',
    '01:20:00',
    'Andrew crashes his car and still runs, bleeding, to the stage.',
    'Ambition stops looking heroic and starts to look frightening.',
    ['Shocking', 'Tense'],
    [],
    image: false,
  ),
  _DemoScene(
    'peach',
    'parasite',
    '00:40:00',
    'The family uses peach fuzz to get the housekeeper fired.',
    'The plan plays like a heist comedy, which makes it more uncomfortable.',
    ['Tense', 'Joyful'],
    [],
    image: false,
  ),
  _DemoScene(
    'flood',
    'parasite',
    '01:35:00',
    'Rain floods the family\'s semi-basement home overnight.',
    'The same storm that ruins them is a pleasant evening up the hill.',
    ['Heartbreaking', 'Melancholic'],
    [],
    image: false,
  ),
  _DemoScene(
    'frozen_river',
    'eternal_sunshine',
    '00:25:00',
    'Joel and Clementine lie on the frozen Charles River at night.',
    'Lying on the ice, the night feels open and safe for once.',
    ['Romantic', 'Peaceful'],
    [],
    image: false,
  ),
  _DemoScene(
    'tapes',
    'eternal_sunshine',
    '01:42:00',
    'After hearing each other\'s tapes, they decide to try again anyway.',
    'Knowing how it might end makes choosing each other quieter and braver.',
    ['Bittersweet', 'Romantic'],
    [],
    image: false,
  ),
];

/// Number of sample scenes a new install starts with.
int get demoSceneCount => _scenes.length + _moreScenes.length;

/// Sample scenes that ship without a still; the film poster is shown instead.
final demoScenesWithoutImage = {
  for (final scene in [..._scenes, ..._moreScenes])
    if (!scene.image) scene.key,
};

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
/// Seeds only the film catalog and default emotion tags; fresh installs start
/// with an empty journal and no sample collections.
Future<void> seedDatabase(DatabaseExecutor db) async {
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
  }

  for (final name in _tags) {
    await db.insert('Tag', {
      'name': name,
      'is_custom': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}

/// Inserts the bundled sample collections and scenes on demand.
/// Not called during normal app startup; kept for legacy migration tests.
Future<void> seedDemoData(DatabaseExecutor db) async {
  await seedDatabase(db);

  final filmIds = <String, int>{};
  for (final (key, _, _, _, _, _) in _films) {
    filmIds[key] = await _idFor(db, 'Film', key);
  }

  final tagIds = <String, int>{};
  for (final name in _tags) {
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

  await _insertScenes(db, _scenes, filmIds, tagIds, collectionIds, 0);
  await _insertScenes(
    db,
    _moreScenes,
    filmIds,
    tagIds,
    collectionIds,
    _scenes.length,
  );
}

Future<void> _insertScenes(
  DatabaseExecutor db,
  List<_DemoScene> scenes,
  Map<String, int> filmIds,
  Map<String, int> tagIds,
  Map<String, int> collectionIds,
  int firstIndex,
) async {
  for (var i = 0; i < scenes.length; i++) {
    final scene = scenes[i];
    final index = firstIndex + i;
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
      'image_path': scene.image ? seededScenePath(scene.key) : null,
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

/// Version 2 migration: adds the second batch of sample scenes to an older
/// install, once. A sample scene the user deletes later is not added back.
Future<void> addMoreDemoScenes(DatabaseExecutor db) async {
  Future<Map<String, int>> ids(String table, String column) async => {
    for (final row in await db.query(table, columns: ['id', column]))
      if (row[column] != null) row[column]! as String: row['id']! as int,
  };
  final filmIds = await ids('Film', 'seed_key');
  final tagIds = await ids('Tag', 'name');
  final scenes = [
    for (final scene in _moreScenes)
      if (filmIds.containsKey(scene.filmKey)) scene,
  ];
  await _insertScenes(db, scenes, filmIds, tagIds, const {}, _scenes.length);
}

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

/// Refreshes only unchanged demo placeholder paths in databases created
/// before the local image assets were added. User records and edits are kept.
Future<void> updateDemoImagePaths(DatabaseExecutor db) async {
  for (final (key, _, _, _, _, _) in catalogFilms) {
    await db.update(
      'Film',
      {'poster': seededPosterPath(key)},
      where: 'seed_key = ? AND poster = ?',
      whereArgs: [key, posterPlaceholder],
    );
  }
  for (final scene in _scenes.where((scene) => scene.image)) {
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
