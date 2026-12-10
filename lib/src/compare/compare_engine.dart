// Film Comparison: pure Dart. No Flutter or database imports, so every rule
// here can be unit tested over all possible selections.
//
// One measure everywhere: D = the film's own scenes if it has any, its
// reference profile otherwise. Main emotions, percentages, story types and
// the similar-films ranking all come from D, so what the screen shows and
// what the story claims never disagree.
//
// Scenes come from the user's journal or, on a fresh install, from the
// app's sample scenes. Sample scenes are never described as the user's.
import 'dart:math' as math;

const compareEmotions = [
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

const maxCompareFilms = 5;

/// Story thresholds. Tests use their own fixed copies of these numbers.
abstract final class CompareRules {
  static const alpha = 0.6; // weight of a scene's primary emotion
  static const twins = 0.6; // every pair at least this alike
  static const scattered = 0.3; // even the closest pair below this
  static const standOut = 0.10; // lead over every other film
  static const strongMine = 0.4; // share of own scenes with the emotion
  static const strongReference = 0.15;
  static const earlyBelow = 3; // fewer scenes than this = "early read"
  static const maxCards = 8;
  static const similarFloor = 0.3; // weaker matches stay out of the sheet
  static const similarCount = 5;
}

class CompareScene {
  const CompareScene({
    required this.emotions,
    this.primary,
    this.sample = false,
  });

  /// Indices into [compareEmotions]. Custom tags are left out.
  final List<int> emotions;

  /// Null when the primary tag is a custom tag.
  final int? primary;

  /// A demo scene that ships with the app, not one the user logged.
  final bool sample;

  List<double> get vector {
    final v = List<double>.filled(compareEmotions.length, 0);
    final unique = emotions.toSet().toList();
    if (unique.isEmpty) return v;
    final main = primary;
    if (main == null || !unique.contains(main)) {
      for (final e in unique) {
        v[e] += 1 / unique.length;
      }
      return v;
    }
    final others = unique.where((e) => e != main).toList();
    if (others.isEmpty) {
      v[main] = 1;
    } else {
      v[main] = CompareRules.alpha;
      for (final e in others) {
        v[e] += (1 - CompareRules.alpha) / others.length;
      }
    }
    return v;
  }
}

class CompareFilm {
  CompareFilm({
    required this.id,
    required this.title,
    required this.poster,
    this.director = '',
    this.year = 0,
    required List<CompareScene> scenes,
    List<int>? referencePercent,
  }) : scenes = _usable(scenes),
       isSample = _usable(scenes).any((s) => s.sample),
       reference = referencePercent?.map((x) => x / 100).toList();

  /// The user's own scenes win; sample scenes are used only when the user
  /// has logged nothing for the film.
  static List<CompareScene> _usable(List<CompareScene> all) {
    final tagged = all.where((s) => s.emotions.isNotEmpty).toList();
    final own = tagged.where((s) => !s.sample).toList();
    return own.isNotEmpty ? own : tagged;
  }

  final int id;
  final String title;
  final String poster;
  final String director;
  final int year;

  /// Published scenes that carry at least one of the standard emotions.
  final List<CompareScene> scenes;

  /// True when [scenes] are the app's sample scenes, not the user's.
  final bool isSample;
  final List<double>? reference;

  /// Has scene data (the user's or sample scenes).
  bool get isMine => scenes.isNotEmpty;

  /// Has scenes the user logged.
  bool get isYours => isMine && !isSample;
  bool get isEarly => isMine && scenes.length < CompareRules.earlyBelow;
  bool get canCompare => isMine || reference != null;

  late final List<double> raw = _raw();
  List<double> _raw() {
    final v = List<double>.filled(compareEmotions.length, 0);
    for (final scene in scenes) {
      final sv = scene.vector;
      for (var i = 0; i < v.length; i++) {
        v[i] += sv[i] / scenes.length;
      }
    }
    return v;
  }

  /// What the screen shows and what every claim is based on.
  List<double> get display => isMine ? raw : reference!;

  /// "3 scenes", or "3 sample scenes" for the app's demo data.
  String get sceneLabel => isSample
      ? '${scenes.length} sample scene${scenes.length == 1 ? '' : 's'}'
      : scenesWord(scenes.length);

  int presence(int emotion) =>
      scenes.where((s) => s.emotions.contains(emotion)).length;

  bool isStrong(int emotion) => isMine
      ? presence(emotion) / scenes.length >= CompareRules.strongMine
      : reference![emotion] >= CompareRules.strongReference;

  /// The film's main emotion(s): the top of [display]. Ties are all
  /// returned, never hidden.
  late final List<int> mainSet = _mainSet();
  List<int> _mainSet() {
    final d = display;
    final top = d.reduce(math.max);
    return [
      for (var i = 0; i < d.length; i++)
        if ((d[i] - top).abs() < 1e-9) i,
    ];
  }
}

// ---------------------------------------------------------------- math

double similarity(List<double> a, List<double> b) {
  final m = [for (var i = 0; i < a.length; i++) (a[i] + b[i]) / 2];
  double kl(List<double> p) {
    var s = 0.0;
    for (var i = 0; i < p.length; i++) {
      if (p[i] > 0) s += p[i] * math.log(p[i] / m[i]) / math.ln2;
    }
    return s;
  }

  return 1 - math.sqrt(math.max(0, (kl(a) + kl(b)) / 2));
}

int argmax(List<double> v) {
  var best = 0;
  for (var i = 1; i < v.length; i++) {
    if (v[i] > v[best]) best = i;
  }
  return best;
}

List<int> topN(List<double> v, int n) =>
    (List.generate(v.length, (i) => i)..sort((a, b) {
          final byValue = v[b].compareTo(v[a]);
          return byValue != 0 ? byValue : a.compareTo(b);
        }))
        .take(n)
        .toList();

int pct(double x) => (x * 100).round();

String strength(double x) => x >= 0.28
    ? 'Strong'
    : x >= 0.15
    ? 'Moderate'
    : x >= 0.05
    ? 'Light'
    : 'None';

String scenesWord(int n) => '$n scene${n == 1 ? '' : 's'}';

String listNames(List<String> names) => names.length == 1
    ? names.single
    : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

// ---------------------------------------------------------------- text

/// Light markup for story text: **bold**, {3} = emotion chip, {g3} = muted chip.
sealed class StorySeg {
  const StorySeg();
}

class StoryText extends StorySeg {
  const StoryText(this.text, {this.bold = false});
  final String text;
  final bool bold;
}

class StoryTag extends StorySeg {
  const StoryTag(this.emotion, {this.ghost = false});
  final int emotion;
  final bool ghost;
}

final _markup = RegExp(r'\*\*(.+?)\*\*|\{(g?)(\d+)\}');

List<StorySeg> rich(String source) {
  final out = <StorySeg>[];
  var at = 0;
  for (final m in _markup.allMatches(source)) {
    if (m.start > at) out.add(StoryText(source.substring(at, m.start)));
    if (m.group(1) != null) {
      out.add(StoryText(m.group(1)!, bold: true));
    } else {
      out.add(StoryTag(int.parse(m.group(3)!), ghost: m.group(2) == 'g'));
    }
    at = m.end;
  }
  if (at < source.length) out.add(StoryText(source.substring(at)));
  return out;
}

String plain(List<StorySeg> segs) => segs
    .map(
      (s) => switch (s) {
        StoryText(:final text) => text,
        StoryTag(:final emotion) => compareEmotions[emotion],
      },
    )
    .join();

/// "{1}, {2} & {3}" for use inside [rich].
String joinTags(List<int> es, {bool ghost = false}) {
  final t = [for (final e in es) '{${ghost ? 'g' : ''}$e}'];
  return t.length == 1
      ? t.single
      : '${t.sublist(0, t.length - 1).join(', ')} & ${t.last}';
}

// ---------------------------------------------------------------- story

enum StoryType { normal, scattered, twins }

enum StoryKind {
  intro,
  alike,
  shared,
  film,
  filmByFilm,
  mostDifferent,
  youVsEveryone,
  invite,
  summary,
}

enum PosterLayout { none, fan, pair, hero }

sealed class SimilarTarget {
  const SimilarTarget();
}

class SimilarToFilm extends SimilarTarget {
  const SimilarToFilm(this.film);
  final int film;
}

class SimilarByEmotion extends SimilarTarget {
  const SimilarByEmotion(this.emotion);
  final int emotion;
}

class SimilarToGroup extends SimilarTarget {
  const SimilarToGroup();
}

class StoryRow {
  const StoryRow({
    required this.film,
    this.sub,
    this.tags = const [],
    this.trailing = const [],
    this.dimmed = false,
  });

  final int film;
  final String? sub;
  final List<int> tags;
  final List<StorySeg> trailing;
  final bool dimmed;

  String get plainText =>
      '${sub ?? ''} ${tags.map((e) => compareEmotions[e]).join(' ')} ${plain(trailing)}';
}

class StoryCard {
  StoryCard({
    required this.kind,
    required this.kicker,
    required this.background,
    this.layout = PosterLayout.none,
    this.posters = const [],
    this.headline = const [],
    this.bigTags = const [],
    this.bigPercent,
    this.meter,
    this.lead = const [],
    this.lead2 = const [],
    this.rows = const [],
    this.vsYou = const [],
    this.vsEveryone = const [],
    this.notes = const [],
    this.similar = const SimilarToGroup(),
    this.inviteFilm,
  });

  final StoryKind kind;
  final String kicker;
  final List<int> background; // film indices; first one is blurred behind
  final PosterLayout layout;
  final List<int> posters;
  final List<StorySeg> headline;
  final List<int> bigTags;
  final int? bigPercent;
  final double? meter;
  final List<StorySeg> lead;
  final List<StorySeg> lead2;
  final List<StoryRow> rows;
  final List<int> vsYou;
  final List<int> vsEveryone;
  final List<String> notes;
  final SimilarTarget similar;
  final int? inviteFilm;

  bool get isSummary => kind == StoryKind.summary;

  String get plainText => [
    kicker,
    plain(headline),
    bigTags.map((e) => compareEmotions[e]).join(' '),
    if (bigPercent != null) '$bigPercent%',
    plain(lead),
    plain(lead2),
    ...rows.map((r) => r.plainText),
    ...notes,
  ].join(' ');
}

/// Every time a card names a film's main emotion(s) it is recorded here, so
/// tests can check that a film never gets two different answers.
class MainClaim {
  const MainClaim(this.film, this.card, this.emotions, this.early);
  final int film;
  final int card;
  final List<int> emotions;
  final bool early;
}

class StandOut {
  const StandOut(this.emotion, this.gap);
  final int emotion;
  final double gap;
}

class Story {
  Story({
    required this.films,
    required this.cards,
    required this.claims,
    required this.type,
    required this.maxSim,
    required this.minSim,
    required this.standOut,
  });

  final List<CompareFilm> films;
  final List<StoryCard> cards;
  final List<MainClaim> claims;
  final StoryType type;
  final double maxSim;
  final double minSim;
  final List<StandOut?> standOut;
}

const referenceNote =
    'ⓘ Reference profiles are editorial estimates, not your data.';

Story buildStory(List<CompareFilm> fs) {
  assert(fs.length >= 2 && fs.length <= maxCompareFilms);
  assert(fs.every((f) => f.canCompare));
  final n = fs.length;
  final idx = List.generate(n, (i) => i);
  final D = [for (final f in fs) f.display];
  final M = [for (final f in fs) f.mainSet];
  final logged = idx.where((i) => fs[i].isMine).toList();
  final refOnly = idx.where((i) => !fs[i].isMine).toList();
  final yours = idx.where((i) => fs[i].isYours).toList();
  final samples = idx.where((i) => fs[i].isSample).toList();
  final notYours = idx.where((i) => !fs[i].isYours).toList();
  final allYours = yours.length == n, noneMine = logged.isEmpty;
  final cards = <StoryCard>[];
  final claims = <MainClaim>[];
  void claim(int i) =>
      claims.add(MainClaim(i, cards.length, M[i], fs[i].isEarly));
  String t(int i) => fs[i].title;
  String srcOf(int i) => fs[i].isYours
      ? 'your scenes'
      : fs[i].isSample
      ? 'sample scenes'
      : 'reference profile';

  // Similarity and story type
  final pairs = <(int, int, double)>[
    for (var i = 0; i < n; i++)
      for (var j = i + 1; j < n; j++) (i, j, similarity(D[i], D[j])),
  ]..sort((a, b) => b.$3.compareTo(a.$3));
  final (ai, aj, aSim) = pairs.first;
  final (bi, bj, bSim) = pairs.last;
  final type = bSim >= CompareRules.twins
      ? StoryType.twins
      : aSim < CompareRules.scattered
      ? StoryType.scattered
      : StoryType.normal;

  // What really sets each film apart (ahead of every other film by 10 points)
  final standOut = [
    for (final i in idx)
      () {
        final gaps = [
          for (var e = 0; e < compareEmotions.length; e++)
            D[i][e] -
                idx.where((j) => j != i).map((j) => D[j][e]).reduce(math.max),
        ];
        final e = argmax(gaps);
        return gaps[e] >= CompareRules.standOut ? StandOut(e, gaps[e]) : null;
      }(),
  ];
  List<String> pairSrc(int i, int j) => [
    if (srcOf(i) != srcOf(j)) 'ⓘ ${t(i)}: ${srcOf(i)} · ${t(j)}: ${srcOf(j)}',
    for (final k in [i, j])
      if (fs[k].isEarly)
        'Early read: ${t(k)} has only ${fs[k].sceneLabel} so far.',
  ];
  String subFor(int i) => fs[i].isMine
      ? '${fs[i].sceneLabel}${fs[i].isEarly ? ' · early read' : ''}'
      : 'Reference profile';
  final sampleNote = samples.isEmpty
      ? null
      : 'ⓘ Sample scenes come with the app. They are not your entries.';

  // 1) Intro
  cards.add(
    StoryCard(
      kind: StoryKind.intro,
      kicker: 'YOUR COMPARISON',
      background: idx,
      layout: PosterLayout.fan,
      posters: idx,
      headline: rich(
        allYours
            ? 'How do these $n films make you feel?'
            : noneMine
            ? 'How do these $n films usually make people feel?'
            : yours.isNotEmpty
            ? 'How do these $n films feel, to you and to others?'
            : 'How do these $n films feel?',
      ),
      notes: [
        allYours
            ? '${n == 2 ? 'Both' : 'All $n'} are from your journal.'
            : noneMine
            ? 'None of these are in your journal yet, so we use reference profiles.'
            : '${listNames([if (yours.isNotEmpty) '${yours.length} from your journal', if (samples.isNotEmpty) '${samples.length} from sample scenes', if (refOnly.isNotEmpty) '${refOnly.length} from reference profiles'])}.',
        ?sampleNote,
      ],
    ),
  );

  // 2) How alike: three different cards depending on the story type
  switch (type) {
    case StoryType.scattered:
      cards.add(
        StoryCard(
          kind: StoryKind.alike,
          kicker: 'HOW ALIKE',
          background: idx,
          headline: rich(
            n == 2
                ? '${t(0)} and ${t(1)} feel very different overall.'
                : 'Overall, no two of these films are alike.',
          ),
          lead: rich(
            n == 2
                ? 'They are only ${pct(aSim)}% alike.'
                : 'Even the closest pair, **${t(ai)}** and **${t(aj)}**, is only ${pct(aSim)}% alike.',
          ),
          notes: [
            'Each one pulls ${allYours ? 'you' : 'people'} somewhere different. Here is where.',
            ...pairSrc(ai, aj),
          ],
        ),
      );
    case StoryType.twins:
      cards.add(
        StoryCard(
          kind: StoryKind.alike,
          kicker: 'VERY ALIKE',
          background: idx,
          layout: PosterLayout.pair,
          posters: [0, 1],
          headline: rich(
            n == 2
                ? '${t(0)} and ${t(1)} are nearly twins.'
                : 'These $n films are close relatives.',
          ),
          bigPercent: pct(n == 2 ? aSim : bSim),
          lead: rich(n == 2 ? 'alike.' : 'Every pair is at least this alike.'),
          notes: pairSrc(ai, aj),
        ),
      );
    case StoryType.normal:
      cards.add(
        StoryCard(
          kind: StoryKind.alike,
          kicker: n == 2 ? 'HOW ALIKE' : 'MOST ALIKE',
          background: [ai, aj],
          layout: PosterLayout.pair,
          posters: [ai, aj],
          bigPercent: pct(aSim),
          meter: aSim,
          lead: rich('**${t(ai)}** and **${t(aj)}** feel ${pct(aSim)}% alike.'),
          notes: [
            'Based on which emotions each film brings out.',
            ...pairSrc(ai, aj),
          ],
        ),
      );
  }

  // 3) Shared emotion: only when it is really there (all, or a majority)
  final strongCount = [
    for (var e = 0; e < compareEmotions.length; e++)
      idx.where((i) => fs[i].isStrong(e)).length,
  ];
  double total(int e) => D.fold(0.0, (s, d) => s + d[e]);
  final ce =
      (List.generate(compareEmotions.length, (e) => e)..sort((a, b) {
            final byCount = strongCount[b].compareTo(strongCount[a]);
            if (byCount != 0) return byCount;
            final byTotal = total(b).compareTo(total(a));
            return byTotal != 0 ? byTotal : a.compareTo(b);
          }))
          .first;
  final cnt = strongCount[ce];
  final verb = allYours ? 'made you feel' : 'share';
  String? shareHead;
  if (cnt == n) {
    shareHead = '${n == 2 ? 'Both' : 'All $n'} films $verb';
  } else if (cnt >= 2 && cnt > n / 2) {
    shareHead = '$cnt of these $n films $verb';
  }
  if (shareHead != null) {
    final sharing = [for (final i in idx) fs[i].isStrong(ce)];
    final order = [
      ...idx.where((i) => sharing[i]),
      ...idx.where((i) => !sharing[i]),
    ];
    final scattered = type == StoryType.scattered;
    cards.add(
      StoryCard(
        kind: StoryKind.shared,
        kicker: scattered ? 'ONE THING IN COMMON' : 'WHAT THEY SHARE',
        background: idx,
        headline: rich(
          scattered
              ? 'Different overall, but ${shareHead[0].toLowerCase()}${shareHead.substring(1)}'
              : shareHead,
        ),
        bigTags: [ce],
        rows: [
          for (final i in order)
            StoryRow(
              film: i,
              sub: fs[i].isEarly ? 'early read' : null,
              dimmed: !sharing[i],
              trailing: rich(
                fs[i].isMine
                    ? '**${fs[i].presence(ce)}** of ${fs[i].sceneLabel}'
                    : '**${strength(D[i][ce])}** · reference',
              ),
            ),
        ],
        similar: SimilarByEmotion(ce),
      ),
    );
  }

  // 4) Films: two films get a card each; three or more share one card
  String mainLine(int i) {
    final f = fs[i], ms = M[i];
    if (!f.isMine) {
      return 'Most people feel ${ms.length > 1 ? 'these' : 'it'} **${strength(D[i][ms.first]).toLowerCase()}ly** here.';
    }
    final c = f.presence(ms.first);
    if (f.isEarly) {
      return 'Early read: based on only ${f.sceneLabel} ($c of ${f.scenes.length}). Log more for a clearer picture.';
    }
    if (f.isSample) {
      return '${ms.length > 1 ? 'Each one appears' : 'It appears'} in **$c of the ${f.sceneLabel}**.';
    }
    return 'You felt ${ms.length > 1 ? 'each' : 'it'} in **$c of your ${scenesWord(f.scenes.length)}**.';
  }

  if (n == 2) {
    for (final i in idx) {
      final so = standOut[i], ms = M[i], o = 1 - i;
      final out = <StorySeg>[];
      final outNotes = <String>[];
      if (so != null) {
        final e = so.emotion;
        out.addAll(
          rich(
            ms.contains(e)
                ? '${ms.length > 1 ? 'Especially {$e}, more' : 'More'} than ${t(o)}.'
                : 'It also stands out for {$e}${fs[i].isMine ? ' (${fs[i].presence(e)}/${fs[i].scenes.length} scenes)' : ''}, more than ${t(o)}.',
          ),
        );
        outNotes.add(
          '${t(o)}: ${fs[o].isMine ? '${fs[o].presence(e)}/${fs[o].scenes.length}' : strength(D[o][e]).toLowerCase()}',
        );
      }
      claim(i);
      cards.add(
        StoryCard(
          kind: StoryKind.film,
          kicker: so != null ? 'WHAT SETS IT APART' : 'ITS MAIN FEELING',
          background: [i],
          layout: PosterLayout.hero,
          posters: [i],
          headline: rich('${t(i)} is ${ms.length > 1 ? 'equally' : 'mostly'}'),
          bigTags: ms,
          lead: rich(mainLine(i)),
          lead2: out,
          notes: [
            ...outNotes,
            if (!fs[i].isMine) referenceNote,
            if (fs[i].isSample) ?sampleNote,
          ],
          similar: SimilarToFilm(i),
        ),
      );
    }
  } else {
    for (final i in idx) {
      claim(i);
    }
    cards.add(
      StoryCard(
        kind: StoryKind.filmByFilm,
        kicker: 'FILM BY FILM',
        background: idx,
        headline: rich('What each one is mostly about'),
        rows: [
          for (final i in idx)
            StoryRow(
              film: i,
              sub: subFor(i),
              tags: M[i],
              trailing: standOut[i] == null
                  ? const []
                  : M[i].contains(standOut[i]!.emotion)
                  ? rich('more than the others')
                  : rich('stands out for {g${standOut[i]!.emotion}}'),
            ),
        ],
        notes: [if (refOnly.isNotEmpty) referenceNote, ?sampleNote],
      ),
    );
  }

  // 5) Most different pair: only for a normal story with 3+ films
  if (n >= 3 && type == StoryType.normal) {
    final same = M[bi].first == M[bj].first;
    cards.add(
      StoryCard(
        kind: StoryKind.mostDifferent,
        kicker: 'MOST DIFFERENT',
        background: [bi, bj],
        layout: PosterLayout.pair,
        posters: [bi, bj],
        headline: rich('${t(bi)} and ${t(bj)} are the furthest apart.'),
        lead: rich(
          same
              ? 'Both are mostly {${M[bi].first}}, but the rest of their mix differs.'
              : '${t(bi)}: ${joinTags(M[bi])} · ${t(bj)}: ${joinTags(M[bj])}',
        ),
        notes: ['Only ${pct(bSim)}% alike.', ...pairSrc(bi, bj)],
      ),
    );
  }

  // 6) You vs everyone: logged films with at least 3 scenes and a reference
  final eligible =
      yours.where((i) => !fs[i].isEarly && fs[i].reference != null).map((i) {
        final ref = fs[i].reference!;
        return (
          i: i,
          differs: !M[i].contains(argmax(ref)),
          gap: 1 - similarity(fs[i].raw, ref),
        );
      }).toList()..sort((a, b) {
        if (a.differs != b.differs) return a.differs ? -1 : 1;
        return b.gap.compareTo(a.gap);
      });
  if (eligible.isNotEmpty) {
    final i = eligible.first.i, f = fs[i], ref = f.reference!;
    final them = argmax(ref);
    claim(i);
    cards.add(
      StoryCard(
        kind: StoryKind.youVsEveryone,
        kicker: 'YOU VS EVERYONE',
        background: [i],
        layout: PosterLayout.hero,
        posters: [i],
        headline: rich(
          eligible.first.differs
              ? 'Most people feel {$them} in ${f.title}.'
              : 'In ${f.title} you felt what most people feel: ${joinTags(M[i])}',
        ),
        lead: eligible.first.differs
            ? rich(
                'You ${M[i].length > 1 ? 'felt equally' : 'mostly felt'} ${joinTags(M[i])}',
              )
            : const [],
        vsYou: topN(f.raw, 3),
        vsEveryone: topN(ref, 3),
        notes: [
          'You = your ${scenesWord(f.scenes.length)} · Everyone = reference profile.',
        ],
        similar: SimilarToFilm(i),
      ),
    );
  }

  // 7) Invite: films the user has not logged yet
  if (notYours.isNotEmpty) {
    cards.add(
      StoryCard(
        kind: StoryKind.invite,
        kicker: 'MAKE IT YOURS',
        background: notYours,
        layout: PosterLayout.pair,
        posters: notYours.take(2).toList(),
        headline: rich(
          '${listNames([for (final i in notYours) t(i)])} ${notYours.length == 1 ? 'is' : 'are'} not in your journal yet.',
        ),
        lead: rich(
          'Log a scene and this comparison will show how **you** feel, not just everyone else.',
        ),
        inviteFilm: notYours.first,
      ),
    );
  }

  // 8) Summary
  for (final i in idx) {
    claim(i);
  }
  cards.add(
    StoryCard(
      kind: StoryKind.summary,
      kicker: 'SUMMARY',
      background: idx,
      headline: rich('Your comparison'),
      lead: rich("Each film's main feeling"),
      rows: [
        for (final i in idx) StoryRow(film: i, sub: subFor(i), tags: M[i]),
      ],
      notes: [
        switch (type) {
          StoryType.scattered =>
            'No two are alike: each one is its own experience.',
          StoryType.twins =>
            'Very alike: every pair is at least ${pct(bSim)}% alike.',
          StoryType.normal => 'Most alike: ${t(ai)} & ${t(aj)} · ${pct(aSim)}%',
        },
      ],
    ),
  );

  return Story(
    films: fs,
    cards: cards,
    claims: claims,
    type: type,
    maxSim: aSim,
    minSim: bSim,
    standOut: standOut,
  );
}

// ---------------------------------------------------------------- similar

class SimilarFilm {
  const SimilarFilm(this.film, this.score, this.label, this.why);
  final CompareFilm film;
  final double score;
  final String label; // "72%" or "Strong"
  final List<int> why;
}

class SimilarList {
  const SimilarList(this.title, this.subtitle, this.films);
  final String title;
  final String subtitle;
  final List<SimilarFilm> films;
}

List<int> _shared(List<double> a, List<double> b) {
  final tb = topN(b, 3);
  return topN(a, 3).where(tb.contains).take(2).toList();
}

/// Up to five films outside the selection, strongest first. Weak matches are
/// left out, so the list can be shorter (or empty) rather than misleading.
SimilarList similarFilms(
  SimilarTarget target,
  Story story,
  List<CompareFilm> catalog,
) {
  final chosen = story.films.map((f) => f.id).toSet();
  final pool = catalog.where((f) => f.canCompare && !chosen.contains(f.id));
  late final String title, subtitle;
  late final List<SimilarFilm> ranked;
  switch (target) {
    case SimilarByEmotion(:final emotion):
      title = 'More films that feel ${compareEmotions[emotion]}';
      subtitle = 'Ranked by how strongly they bring it out';
      ranked = [
        for (final f in pool)
          if (f.display[emotion] >= CompareRules.strongReference)
            SimilarFilm(f, f.display[emotion], strength(f.display[emotion]), [
              emotion,
            ]),
      ];
    case SimilarToFilm(:final film):
      final p = story.films[film].display;
      title = 'Films like ${story.films[film].title}';
      subtitle = 'Ranked by how alike they feel';
      ranked = [
        for (final f in pool)
          if (similarity(f.display, p) case final s
              when s >= CompareRules.similarFloor)
            SimilarFilm(f, s, '${pct(s)}%', _shared(f.display, p)),
      ];
    case SimilarToGroup():
      final ps = story.films.map((f) => f.display).toList();
      final mix = [
        for (var e = 0; e < compareEmotions.length; e++)
          ps.fold(0.0, (s, p) => s + p[e]) / ps.length,
      ];
      title = 'Films like this group';
      subtitle = 'Closest to the mix of your selected films';
      ranked = [
        for (final f in pool)
          if (similarity(f.display, mix) case final s
              when s >= CompareRules.similarFloor)
            SimilarFilm(f, s, '${pct(s)}%', _shared(f.display, mix)),
      ];
  }
  ranked.sort((a, b) => b.score.compareTo(a.score));
  return SimilarList(
    title,
    subtitle,
    ranked.take(CompareRules.similarCount).toList(),
  );
}
