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
  bool demo = false,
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
    isDemo: demo,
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
    _scene(6, zodiac, [_tense], demo: true),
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
  Size size = const Size(420, 900),
}) async {
  await tester.binding.setSurfaceSize(size);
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

/// Scrolls the selection screen until [key] is on screen, then taps it.
Future<void> _tapKey(
  WidgetTester tester,
  String key, {
  double delta = 150,
}) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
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
    // A demo scene is labelled as a sample, never as the user's.
    expect(find.text('1 sample scene'), findsOneWidget);
    expect(find.text('Reference profile'), findsOneWidget);
    // Only a custom tag and no reference profile: not comparable.
    expect(find.text('No emotion data yet'), findsOneWidget);
    await _tapKey(tester, 'compare-film-3');
    expect(find.text('Select 2 to 5 films'), findsOneWidget);

    await _tapKey(tester, 'compare-mine-only', delta: -150);
    expect(find.text('1 films with your scenes'), findsOneWidget);
    expect(find.text('Se7en'), findsNothing);
  });

  testWidgets(
    'story plays, shows similar films and closes after the last card',
    (tester) async {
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
      // Not pumpAndSettle: the running story would play to its end and close.
      await tester.pump(const Duration(milliseconds: 400));

      // Tap through to the summary.
      for (var i = 0; i < 10 && find.text('SUMMARY').evaluate().isEmpty; i++) {
        await tester.tapAt(const Offset(380, 450));
        await tester.pump(const Duration(seconds: 2));
      }
      expect(find.text('SUMMARY'), findsOneWidget);
      expect(find.text("Each film's main feeling"), findsOneWidget);
      expect(find.text('Done'), findsNothing);

      // The similar-films sheet holds the last card open past its time.
      await tester.tap(find.byKey(const Key('story-similar')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('SUMMARY'), findsOneWidget);
      Navigator.of(tester.element(find.text('Films like this group'))).pop();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('SUMMARY'), findsOneWidget);

      // When the last card runs out, the story closes on its own.
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(find.text('SUMMARY'), findsNothing);
      // Back on the selection screen, with the films still selected.
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Compare films'), findsOneWidget);
    },
  );

  testWidgets('with large text, long cards scroll and nothing overflows', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = CompareStore();
    await _open(tester, store, initial: 1, size: const Size(360, 740));
    await _tapKey(tester, 'compare-film-2');
    await _tapKey(tester, 'compare-film-4');
    await tester.tap(find.byKey(const Key('compare-go')));
    await tester.pump(const Duration(milliseconds: 400));

    var scrolled = 0;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 2));
      final scroll = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && '${w.key}'.contains('story-scroll'),
      );
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: scroll, matching: find.byType(Scrollable)),
          )
          .position;
      if (position.maxScrollExtent > 0) {
        final kicker = find.byWidgetPredicate(
          (w) => w is Text && w.style?.letterSpacing == 1.7,
        );
        final before = tester.widget<Text>(kicker).data;
        await tester.drag(scroll, const Offset(0, -2000));
        await tester.pump();
        expect(position.pixels, position.maxScrollExtent);
        // Çağın's case: after scrolling, the card waits for the reader.
        expect(find.text('Tap to continue'), findsOneWidget);
        await tester.pump(const Duration(seconds: 8));
        await tester.pump(const Duration(seconds: 8));
        expect(tester.widget<Text>(kicker).data, before);
        expect(find.byKey(const Key('compare-go')), findsNothing);
        scrolled++;
      }
      if (find.text('SUMMARY').evaluate().isNotEmpty) break;
      await tester.tapAt(const Offset(340, 200));
    }
    expect(find.text('SUMMARY'), findsOneWidget);
    expect(scrolled, greaterThan(0));
  });

  testWidgets('tapping forward on the last card closes the story', (
    tester,
  ) async {
    final store = CompareStore();
    await _open(tester, store, initial: 1);
    await tester.tap(find.byKey(const Key('compare-film-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('compare-go')));
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 10 && find.text('SUMMARY').evaluate().isEmpty; i++) {
      await tester.tapAt(const Offset(380, 450));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('SUMMARY'), findsOneWidget);
    // Tapping back stays in the story.
    await tester.tapAt(const Offset(20, 450));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SUMMARY'), findsNothing);
    await tester.tapAt(const Offset(380, 450));
    await tester.pump(const Duration(milliseconds: 300));
    // Forward on the last card: closed, back to the selection screen.
    await tester.tapAt(const Offset(380, 450));
    await tester.pumpAndSettle();
    expect(find.text('Compare films'), findsOneWidget);
    expect(find.text('2 selected'), findsOneWidget);
  });
}
