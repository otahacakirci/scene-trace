import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'seed_data.dart';

class SceneTraceDatabase {
  SceneTraceDatabase({this.filename = 'scene_trace.db'});

  static const schemaVersion = 2;
  final String filename;
  Future<Database>? _databaseFuture;

  Future<String> get filePath async =>
      path.join(await getDatabasesPath(), filename);

  Future<Database> get database => _databaseFuture ??= _open();

  Future<Database> _open() async {
    return openDatabase(
      await filePath,
      version: schemaVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createSchema(db);
        await seedDatabase(db);
      },
      onOpen: (db) async {
        await db.transaction((txn) async {
          await addMissingCatalogFilms(txn);
          await updateDemoImagePaths(txn);
          await separateDemoNoteDisclaimer(txn);
        });
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Add explicit migrations here before increasing schemaVersion.
        if (oldVersion < 2) {
          // Two more sample scenes for each demo film, added once.
          await addMoreDemoScenes(db);
        }
        if (newVersion > 2) {
          throw StateError('No migration from $oldVersion to $newVersion');
        }
      },
    );
  }

  Future<void> close() async {
    final pending = _databaseFuture;
    _databaseFuture = null;
    if (pending != null) await (await pending).close();
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE Film (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        director TEXT NOT NULL,
        year INTEGER NOT NULL,
        runtime INTEGER CHECK (runtime IS NULL OR runtime > 0),
        format TEXT,
        poster TEXT NOT NULL,
        seed_key TEXT UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE Tag (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL COLLATE NOCASE UNIQUE,
        is_custom INTEGER NOT NULL DEFAULT 0 CHECK (is_custom IN (0, 1))
      )
    ''');
    await db.execute('''
      CREATE TABLE Scene (
        id INTEGER PRIMARY KEY,
        film_id INTEGER NOT NULL REFERENCES Film(id) ON DELETE RESTRICT,
        timecode TEXT NOT NULL CHECK (length(timecode) = 8),
        synopsis TEXT NOT NULL CHECK (length(synopsis) BETWEEN 1 AND 200),
        notes TEXT NOT NULL DEFAULT '',
        primary_tag_id INTEGER,
        is_favourite INTEGER NOT NULL DEFAULT 0 CHECK (is_favourite IN (0, 1)),
        is_draft INTEGER NOT NULL DEFAULT 0 CHECK (is_draft IN (0, 1)),
        created_at TEXT NOT NULL,
        image_path TEXT,
        is_demo INTEGER NOT NULL DEFAULT 0 CHECK (is_demo IN (0, 1)),
        seed_key TEXT UNIQUE,
        CHECK (is_draft = 1 OR primary_tag_id IS NOT NULL),
        FOREIGN KEY (id, primary_tag_id)
          REFERENCES SceneTag(scene_id, tag_id) DEFERRABLE INITIALLY DEFERRED
      )
    ''');
    await db.execute('''
      CREATE TABLE SceneTag (
        scene_id INTEGER NOT NULL REFERENCES Scene(id) ON DELETE CASCADE,
        tag_id INTEGER NOT NULL REFERENCES Tag(id) ON DELETE RESTRICT,
        PRIMARY KEY (scene_id, tag_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE "Collection" (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0 CHECK (is_demo IN (0, 1)),
        seed_key TEXT UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE CollectionScene (
        collection_id INTEGER NOT NULL REFERENCES "Collection"(id) ON DELETE CASCADE,
        scene_id INTEGER NOT NULL REFERENCES Scene(id) ON DELETE CASCADE,
        PRIMARY KEY (collection_id, scene_id)
      )
    ''');
    await db.execute('CREATE INDEX idx_scene_film ON Scene(film_id)');
    await db.execute(
      'CREATE INDEX idx_scene_created ON Scene(created_at DESC)',
    );
    await db.execute('CREATE INDEX idx_scenetag_tag ON SceneTag(tag_id)');
    await db.execute(
      'CREATE INDEX idx_collectionscene_scene ON CollectionScene(scene_id)',
    );
  }
}
