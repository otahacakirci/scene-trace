import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/compare/compare_select_screen.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';

const _tense = EmotionTag(id: 6, name: 'Tense', isCustom: false);
const _awe = EmotionTag(id: 14, name: 'Awe', isCustom: false);
const _custom = EmotionTag(id: 99, name: 'Cozy', isCustom: true);

Film _film(int id, String title, String? seedKey) => Film(
  id: id,
  title: title,
  director: 'Director $id',
  year: 2000 + id,
  runtimeMinutes: 120,
  format: null,
  poster: 'assets/images/posters/placeholder_poster.png',
  seedKey: seedKey,
);

JournalScene _scene(
  int id,
  Film film,
  List<EmotionTag> tags, {
  bool draft = false,
}) => JournalScene(
  scene: SceneEntry(
    id: id,
    filmId: film.id,
    timecode: '00:00:00',
    synopsis: 'Scene $id',
    notes: '',
    primaryTagId: tags.first.id,
    isFavourite: false,
    isDraft: draft,
    createdAt: DateTime(2026),
    imagePath: null,
    isDemo: false,
    seedKey: null,
  ),
  film: film,
  tags: tags,
);

class CompareStore extends Fake implements SceneStore {
  final interstellar = _film(1, 'Interstellar', 'interstellar');
  final se7en = _film(2, 'Se7en', 'se7en');
  final homeMovie = _film(3, 'Home Movie', null);
  final zodiac = _film(4, 'Zodiac', 'zodiac');

  late final catalog = [interstellar, se7en, homeMovie, zodiac];
  late final scenes = [
    _scene(1, interstellar, [_awe, _tense]),
    _scene(2, interstellar, [_awe]),
    _scene(3, interstellar, [_tense, _awe]),
    _scene(4, interstellar, [_awe], draft: true),
    _scene(5, homeMovie, [_custom]),
  ];

  @override
  Future<List<FilmSummary>> filmSummaries() async => [
    for (final f in catalog)
      FilmSummary(
        film: f,
        sceneCount: scenes
            .where((s) => s.film.id == f.id && !s.scene.isDraft)
            .length,
        draftCount: scenes
            .where((s) => s.film.id == f.id && s.scene.isDraft)
            .length,
      ),
  ];

  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async => scenes;
}

Future<void> _open(
  WidgetTester tester,
  CompareStore store, {
  int? initial,
}) async {
  await tester.binding.setSurfaceSize(const Size(420, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => CompareSelectScreen(
                    repository: store,
                    initialFilmId: initial,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('selection shows data source and blocks films without data', (
    tester,
  ) async {
    final store = CompareStore();
    await _open(tester, store);

    expect(find.text('Compare films'), findsOneWidget);
    // Draft does not count: 3 scenes, not 4.
    expect(find.text('3 scenes'), findsOneWidget);
    expect(find.text('Reference profile'), findsNWidgets(2));
    // Only a custom tag and no reference profile: not comparable.
    expect(find.text('No emotion data yet'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('compare-film-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('compare-film-3')));
    await tester.pump();
    expect(find.text('Select 2 to 5 films'), findsOneWidget);

    await tester.tap(find.byKey(const Key('compare-mine-only')));
    await tester.pump();
    expect(find.text('1 films with your scenes'), findsOneWidget);
    expect(find.text('Se7en'), findsNothing);
  });

  testWidgets('story plays, shows similar films and closes on Done', (
    tester,
  ) async {
    final store = CompareStore();
    await _open(tester, store, initial: 1);
    expect(find.text('1 selected · pick 1 more'), findsOneWidget);

    await tester.tap(find.byKey(const Key('compare-film-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('compare-go')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('YOUR COMPARISON'), findsOneWidget);
    expect(
      find.text('How do these 2 films feel, to you and to others?'),
      findsOneWidget,
    );

    // Similar films for the group: Zodiac is the only film left that can match.
    await tester.tap(find.byKey(const Key('story-similar')));
    await tester.pumpAndSettle();
    expect(find.text('Films like this group'), findsOneWidget);
    expect(find.text('Home Movie'), findsNothing);
    Navigator.of(tester.element(find.text('Films like this group'))).pop();
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    // Tap through to the summary.
    for (
      var i = 0;
      i < 10 && find.byKey(const Key('story-done')).evaluate().isEmpty;
      i++
    ) {
      await tester.tapAt(const Offset(380, 450));
      await tester.pump(const Duration(seconds: 2));
    }
    expect(find.text('SUMMARY'), findsOneWidget);
    expect(find.text("Each film's main feeling"), findsOneWidget);

    await tester.tap(find.byKey(const Key('story-done')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Compare films'), findsOneWidget);
  });
}
