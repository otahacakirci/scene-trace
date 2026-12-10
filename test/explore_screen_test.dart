import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/explore_screen.dart';
import 'package:scene_trace/src/film_picker_screen.dart';

class DuplicateFilmStore extends ExploreStore {
  DuplicateFilmStore() : super([], []);

  @override
  Future<List<Film>> films() async => [];

  @override
  Future<int> addFilm({
    required String title,
    required String director,
    required int year,
    int? runtimeMinutes,
    String? format,
    String? poster,
  }) async => throw const FilmAlreadyExists();
}

class ExploreStore extends Fake implements SceneStore {
  ExploreStore(this.summaries, this.scenes);

  final List<FilmSummary> summaries;
  List<JournalScene> scenes;
  bool favorite = false;

  @override
  Future<List<FilmSummary>> filmSummaries() async => summaries;

  @override
  Future<bool> deleteUnusedFilm(int id) async {
    final before = summaries.length;
    summaries.removeWhere((item) => item.film.id == id);
    return summaries.length < before;
  }

  @override
  Future<Film?> filmById(int id) async {
    for (final item in summaries) {
      if (item.film.id == id) return item.film;
    }
    return null;
  }

  @override
  Future<List<JournalScene>> scenesForFilm(int filmId) async =>
      scenes.where((item) => item.film.id == filmId).toList();

  @override
  Future<List<EmotionTag>> tags() async => [];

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
    final film = (await filmById(filmId))!;
    final id = scenes.length + 1;
    scenes.add(
      JournalScene(
        scene: SceneEntry(
          id: id,
          filmId: filmId,
          timecode: timecode,
          synopsis: synopsis,
          notes: notes,
          primaryTagId: primaryTagId,
          isFavourite: isFavourite,
          isDraft: isDraft,
          createdAt: DateTime(2026),
          imagePath: imagePath,
          isDemo: false,
          seedKey: null,
        ),
        film: film,
        tags: [],
      ),
    );
    return id;
  }

  @override
  Future<SceneEntry?> sceneById(int id) async {
    for (final item in scenes) {
      if (item.scene.id == id) return item.scene;
    }
    return null;
  }

  @override
  Future<List<EmotionTag>> tagsForScene(int sceneId) async => [];

  @override
  Future<void> setFavourite(int id, bool value) async {
    favorite = value;
  }
}

FilmSummary summary(int id, String title, String director, int year) =>
    FilmSummary(
      film: Film(
        id: id,
        title: title,
        director: director,
        year: year,
        runtimeMinutes: 120,
        format: null,
        poster: 'assets/images/posters/placeholder_poster.png',
        seedKey: null,
      ),
      sceneCount: id == 1 ? 1 : 0,
      draftCount: 0,
    );

void main() {
  testWidgets('Duplicate film warning keeps the form open', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: FilmPickerScreen(repository: DuplicateFilmStore())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a film'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Film');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Director'),
      'Director',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Year'), '2020');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('This film already exists.'), findsOneWidget);
    expect(find.text('Film'), findsOneWidget);
  });

  testWidgets('Deleting an empty manual film removes it from Explore', (
    tester,
  ) async {
    final store = ExploreStore([
      summary(2, 'Manual film', 'Director', 2020),
      summary(3, 'Other film', 'Director', 2021),
    ], []);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExploreScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('film-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete film'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Explore films'), findsOneWidget);
    expect(find.byKey(const Key('film-2')), findsNothing);
    expect(find.byKey(const Key('film-3')), findsOneWidget);
  });

  testWidgets('Explore filters by title or director and sorts by year', (
    tester,
  ) async {
    final store = ExploreStore([
      summary(1, 'Alpha', 'Jane Doe', 2010),
      summary(2, 'Beta', 'John Smith', 2020),
      summary(3, 'Gamma', 'Jane Doe', 2000),
    ], []);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExploreScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 films'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('explore-search')), 'jane');
    await tester.pumpAndSettle();
    expect(find.text('2 films'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
    await tester.enterText(find.byKey(const Key('explore-search')), 'zzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No films match your search.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('explore-search')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('explore-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Year: newest'));
    await tester.pumpAndSettle();
    expect(find.text('Sort: Newest ▾'), findsOneWidget);
    final beta = tester.getTopLeft(find.byKey(const Key('film-2')));
    final alpha = tester.getTopLeft(find.byKey(const Key('film-1')));
    final gamma = tester.getTopLeft(find.byKey(const Key('film-3')));
    expect(beta.dy, alpha.dy);
    expect(beta.dx, lessThan(alpha.dx));
    expect(alpha.dy, gamma.dy);
    expect(alpha.dx, lessThan(gamma.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Explore cards fit large text on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: ExploreScreen(
              repository: ExploreStore([
                summary(
                  1,
                  'A film with a long title',
                  'A long director name',
                  2020,
                ),
                summary(2, 'Another long film title', 'Director', 2021),
              ], []),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('film-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Film detail opens the existing Scene Details screen', (
    tester,
  ) async {
    final film = summary(1, 'Alpha', 'Jane Doe', 2010).film;
    final scene = SceneEntry(
      id: 7,
      filmId: 1,
      timecode: '01:02:03',
      synopsis: 'A memorable scene',
      notes: '',
      primaryTagId: null,
      isFavourite: false,
      isDraft: false,
      createdAt: DateTime(2026),
      imagePath: null,
      isDemo: false,
      seedKey: null,
    );
    final store = ExploreStore(
      [summary(1, 'Alpha', 'Jane Doe', 2010)],
      [JournalScene(scene: scene, film: film, tags: [])],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExploreScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('film-1')));
    await tester.pumpAndSettle();
    expect(find.text('Film Details'), findsOneWidget);
    expect(find.text('Scenes'), findsOneWidget);
    await tester.ensureVisible(find.text('A memorable scene').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('A memorable scene').first);
    await tester.pumpAndSettle();
    expect(find.text('Scene Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Empty film can log a draft with the film preselected', (
    tester,
  ) async {
    final store = ExploreStore([summary(1, 'Alpha', 'Jane Doe', 2010)], []);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExploreScreen(repository: store)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('film-1')));
    await tester.pumpAndSettle();
    expect(find.text('No scenes logged for this film yet.'), findsOneWidget);
    await tester.tap(find.text('Log a scene for this film'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Scene synopsis'),
      'A new moment',
    );
    final save = find.text('Save Draft');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Drafts'), findsNothing);
    expect(find.text('A new moment'), findsNothing);
    expect(find.text('No scenes logged for this film yet.'), findsOneWidget);
    expect(store.scenes.single.scene.filmId, 1);
  });
}
