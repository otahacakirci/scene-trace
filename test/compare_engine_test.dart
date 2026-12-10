import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:scene_trace/src/compare/compare_engine.dart';
import 'package:scene_trace/src/compare/reference_profiles.dart';

// Fixed copies of the thresholds: if someone loosens CompareRules, these
// tests still hold the product rules.
const _maxCards = 8;
const _scattered = 0.3;
const _standOut = 0.10;

int _e(String name) => compareEmotions.indexOf(name);

/// Films with real reference profiles. Every other film gets synthetic
/// scenes (1 to 7 of them), and every fourth film's scenes are the app's
/// sample scenes, so the catalog mixes the user's own, sample, early and
/// reference-only films, ties included.
List<CompareFilm> _catalog([int size = 20]) {
  final keys = referenceProfiles.keys.take(size).toList();
  final random = math.Random(7);
  return [
    for (var i = 0; i < keys.length; i++)
      CompareFilm(
        id: i,
        title: 'Film $i',
        poster: '',
        referencePercent: referenceProfiles[keys[i]],
        scenes: i.isEven
            ? [
                for (var s = 0; s < 1 + (i ~/ 2) % 7; s++)
                  () {
                    final ref = referenceProfiles[keys[i]]!;
                    final top = topN(ref.map((x) => x.toDouble()).toList(), 4);
                    // Mostly the film's own top emotions, sometimes a stray one.
                    final primary = random.nextInt(5) == 0
                        ? random.nextInt(compareEmotions.length)
                        : top[random.nextInt(top.length)];
                    final extra = top[random.nextInt(top.length)];
                    return CompareScene(
                      emotions: {primary, extra}.toList(),
                      primary: primary,
                      sample: i % 4 == 0,
                    );
                  }(),
              ]
            : const [],
      ),
  ];
}

Iterable<List<int>> _combos(int n, int k, [int start = 0]) sync* {
  if (k == 0) {
    yield const [];
    return;
  }
  for (var i = start; i <= n - k; i++) {
    for (final rest in _combos(n, k - 1, i + 1)) {
      yield [i, ...rest];
    }
  }
}

int _ties(CompareFilm f) {
  final top = f.display.reduce(math.max);
  return f.display.where((x) => (x - top).abs() < 1e-9).length;
}

bool _sharedExpected(Story s) {
  final n = s.films.length;
  for (var e = 0; e < compareEmotions.length; e++) {
    final k = s.films.where((f) => f.isStrong(e)).length;
    if (k == n || (k >= 2 && k > n / 2)) return true;
  }
  return false;
}

final _rules = <String, bool Function(Story)>{
  'at most 8 cards': (s) => s.cards.length <= _maxCards,
  'a film keeps the same main emotion on every card': (s) =>
      List.generate(s.films.length, (i) => i).every((i) {
        final cs = s.claims.where((c) => c.film == i).toList();
        return cs.isNotEmpty &&
            cs.every((c) => c.emotions.join() == cs.first.emotions.join());
      }),
  'tied main emotions are all shown': (s) =>
      s.claims.every((c) => c.emotions.length == _ties(s.films[c.film])),
  'no big percentage when even the closest pair is under 30%': (s) =>
      s.maxSim >= _scattered || s.cards.every((c) => c.bigPercent == null),
  '"All N films" / "Both films" only when one emotion is strong in all': (s) {
    final text = s.cards.map((c) => c.plainText).join(' ');
    return !RegExp(r'All \d films|Both films').hasMatch(text) ||
        List.generate(
          compareEmotions.length,
          (e) => e,
        ).any((e) => s.films.every((f) => f.isStrong(e)));
  },
  'shared-emotion card exactly when a shared emotion exists': (s) =>
      s.cards.any((c) => c.kind == StoryKind.shared) == _sharedExpected(s),
  'films with 1-2 scenes are labelled "early read"': (s) => s.claims.every(
    (c) => !c.early || s.cards[c.card].plainText.contains('arly read'),
  ),
  'films with 1-2 scenes never get "you vs everyone"': (s) => s.cards
      .where((c) => c.kind == StoryKind.youVsEveryone)
      .every((c) => !s.films[c.posters.first].isEarly),
  'no "you felt" unless the user logged scenes for a film': (s) =>
      s.films.any((f) => f.isYours) ||
      !RegExp(
        r'you felt|made you feel|You mostly felt|your scenes|from your journal',
        caseSensitive: false,
      ).hasMatch(s.cards.map((c) => c.plainText).join(' ')),
  'sample scenes are always called sample scenes': (s) =>
      !s.films.any((f) => f.isSample) ||
      s.cards.first.plainText.contains('sample scenes'),
  '"you vs everyone" only for films the user logged': (s) => s.cards
      .where((c) => c.kind == StoryKind.youVsEveryone)
      .every((c) => s.films[c.posters.first].isYours),
  'the main emotion is the top of what the screen shows': (s) => s.films.every(
    (f) => f.mainSet.every((e) => f.display[e] == f.display.reduce(math.max)),
  ),
  'the alike percentage is computed from what the screen shows': (s) {
    final sims = [
      for (var i = 0; i < s.films.length; i++)
        for (var j = i + 1; j < s.films.length; j++)
          similarity(s.films[i].display, s.films[j].display),
    ];
    return (s.maxSim - sims.reduce(math.max)).abs() < 1e-12 &&
        (s.minSim - sims.reduce(math.min)).abs() < 1e-12;
  },
  'scattered story never says "what they share"': (s) =>
      s.type != StoryType.scattered ||
      s.cards.every((c) => c.kicker != 'WHAT THEY SHARE'),
  'no broken phrases': (s) =>
      !RegExp(r'All 2 |equally mostly|mostly felt equally|little in common')
          .hasMatch(s.cards.map((c) => c.plainText).join(' ')),
  'stand-out claims lead by at least 10 points': (s) =>
      s.standOut.every((x) => x == null || x.gap >= _standOut),
  'story starts with intro and ends with summary': (s) =>
      s.cards.first.kind == StoryKind.intro && s.cards.last.isSummary,
};

void main() {
  test('every possible selection follows the story rules', () {
    final catalog = _catalog();
    final failures = <String, int>{};
    final examples = <String, String>{};
    final types = <StoryType, int>{};
    var tested = 0;
    for (var k = 2; k <= maxCompareFilms; k++) {
      for (final combo in _combos(catalog.length, k)) {
        tested++;
        final films = [for (final i in combo) catalog[i]];
        final Story story;
        try {
          story = buildStory(films);
        } catch (error) {
          failures.update('no crash', (v) => v + 1, ifAbsent: () => 1);
          examples['no crash'] ??= '$combo: $error';
          continue;
        }
        types.update(story.type, (v) => v + 1, ifAbsent: () => 1);
        for (final rule in _rules.entries) {
          if (!rule.value(story)) {
            failures.update(rule.key, (v) => v + 1, ifAbsent: () => 1);
            examples[rule.key] ??= combo.join(',');
          }
        }
        // Similar films: never a selected film, never a weak match, at most 5.
        for (final card in story.cards) {
          final list = similarFilms(card.similar, story, catalog);
          final chosen = films.map((f) => f.id).toSet();
          final ok =
              list.films.length <= 5 &&
              list.films.every((x) => !chosen.contains(x.film.id)) &&
              (card.similar is SimilarByEmotion ||
                  list.films.every((x) => x.score >= _scattered));
          if (!ok) {
            failures.update('similar films', (v) => v + 1, ifAbsent: () => 1);
            examples['similar films'] ??= combo.join(',');
          }
        }
      }
    }
    expect(tested, 21679);
    expect(types.keys, contains(StoryType.scattered));
    expect(types.keys, contains(StoryType.normal));
    expect(failures, isEmpty, reason: 'examples: $examples');
  });

  test('random selections from the full catalog follow the story rules', () {
    final catalog = _catalog(referenceProfiles.length);
    expect(catalog, hasLength(greaterThanOrEqualTo(100)));
    final random = math.Random(42);
    final failures = <String, String>{};
    for (var t = 0; t < 20000; t++) {
      final pool = [...catalog]..shuffle(random);
      final films = pool.take(2 + random.nextInt(4)).toList();
      final story = buildStory(films);
      for (final rule in _rules.entries) {
        if (!rule.value(story)) {
          failures[rule.key] ??= films.map((f) => f.id).join(',');
        }
      }
      for (final card in story.cards) {
        final list = similarFilms(card.similar, story, catalog);
        if (list.films.length > 5 ||
            list.films.any((x) => films.contains(x.film))) {
          failures['similar films'] ??= films.map((f) => f.id).join(',');
        }
      }
    }
    expect(failures, isEmpty);
  });

  test('a tie between two main emotions is shown as a tie', () {
    final film = CompareFilm(
      id: 1,
      title: 'Tie',
      poster: '',
      scenes: [
        CompareScene(emotions: [_e('Tense'), _e('Awe')], primary: _e('Tense')),
        CompareScene(emotions: [_e('Awe'), _e('Tense')], primary: _e('Awe')),
        CompareScene(emotions: [_e('Tense'), _e('Awe')]),
      ],
    );
    expect(film.mainSet, [_e('Tense'), _e('Awe')]);
    final other = CompareFilm(
      id: 2,
      title: 'Other',
      poster: '',
      scenes: const [],
      referencePercent: referenceProfiles['grand_budapest'],
    );
    final story = buildStory([film, other]);
    final card = story.cards.firstWhere(
      (c) => c.posters.contains(0) && c.kind == StoryKind.film,
    );
    expect(card.plainText, contains('Tie is equally'));
  });

  test('the main emotion follows the shown mix, not scene counts', () {
    // Tense is primary in all three scenes, Awe secondary: the screen shows
    // Tense 60%, Awe 40%, so the main emotion is Tense alone, not a tie.
    final film = CompareFilm(
      id: 1,
      title: 'Mix',
      poster: '',
      scenes: [
        for (var k = 0; k < 3; k++)
          CompareScene(
            emotions: [_e('Tense'), _e('Awe')],
            primary: _e('Tense'),
          ),
      ],
    );
    expect(film.display[_e('Tense')], closeTo(0.6, 1e-9));
    expect(film.mainSet, [_e('Tense')]);
  });

  test('one Joyful scene is compared as shown, not smoothed into twins', () {
    // Çağın's example: Se7en with a single Joyful scene next to Zodiac.
    final se7en = CompareFilm(
      id: 1,
      title: 'Se7en',
      poster: '',
      scenes: [
        CompareScene(emotions: [_e('Joyful')], primary: _e('Joyful')),
      ],
      referencePercent: referenceProfiles['se7en'],
    );
    final zodiac = CompareFilm(
      id: 2,
      title: 'Zodiac',
      poster: '',
      scenes: const [],
      referencePercent: referenceProfiles['zodiac'],
    );
    expect(se7en.display[_e('Joyful')], 1);
    final story = buildStory([se7en, zodiac]);
    expect(story.type, isNot(StoryType.twins));
    expect(story.maxSim, similarity(se7en.display, zodiac.display));
    expect(
      story.cards.map((c) => c.plainText).join(' '),
      contains('Early read: Se7en has only 1 scene'),
    );
  });

  test('sample scenes count as data but never as the user\'s', () {
    CompareFilm film(int id, String key, {bool sample = true}) => CompareFilm(
      id: id,
      title: key,
      poster: '',
      referencePercent: referenceProfiles[key],
      scenes: [
        for (var k = 0; k < 3; k++)
          CompareScene(
            emotions: [_e('Tense'), _e('Unsettling')],
            primary: _e('Tense'),
            sample: sample,
          ),
      ],
    );
    final story = buildStory([film(1, 'se7en'), film(2, 'zodiac')]);
    final text = story.cards.map((c) => c.plainText).join(' ');
    expect(story.films.every((f) => f.isSample && !f.isYours), isTrue);
    expect(text, contains('2 from sample scenes'));
    expect(text, contains('3 sample scenes'));
    expect(text, isNot(contains('your journal.')));
    expect(text, isNot(contains('You felt')));
    expect(story.cards.any((c) => c.kind == StoryKind.youVsEveryone), isFalse);

    // Once the user logs a scene, only their scenes count.
    final mixed = CompareFilm(
      id: 3,
      title: 'Mixed',
      poster: '',
      scenes: [
        ...film(9, 'se7en').scenes,
        CompareScene(emotions: [_e('Joyful')], primary: _e('Joyful')),
      ],
    );
    expect(mixed.isYours, isTrue);
    expect(mixed.scenes, hasLength(1));
  });

  test('drafts and custom-only scenes do not count', () {
    final film = CompareFilm(
      id: 1,
      title: 'Custom',
      poster: '',
      scenes: const [CompareScene(emotions: [])],
    );
    expect(film.isMine, isFalse);
    expect(film.canCompare, isFalse);
  });

  test('similarity is 1 for identical profiles and symmetric', () {
    final a = [for (final x in referenceProfiles['se7en']!) x / 100];
    final b = [for (final x in referenceProfiles['zodiac']!) x / 100];
    expect(similarity(a, a), closeTo(1, 1e-9));
    expect(similarity(a, b), closeTo(similarity(b, a), 1e-12));
  });
}
