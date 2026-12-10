import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../data/scene_repository.dart';
import '../explore_screen.dart' show FilmPoster;
import '../film_details_screen.dart';
import '../log_scene_screen.dart';
import 'compare_engine.dart';

const _onAmber = Color(0xFF472A00);
const _cardDuration = Duration(seconds: 7);

/// Story-style comparison: tap right = next, tap left = back,
/// hold = pause, swipe down = close.
class CompareStoryScreen extends StatefulWidget {
  const CompareStoryScreen({
    super.key,
    required this.repository,
    required this.films,
    required this.catalog,
  });

  final SceneStore repository;
  final List<CompareFilm> films;
  final List<CompareFilm> catalog;

  @override
  State<CompareStoryScreen> createState() => _CompareStoryScreenState();
}

class _CompareStoryScreenState extends State<CompareStoryScreen>
    with TickerProviderStateMixin {
  late final Story _story = buildStory(widget.films);
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: _cardDuration,
  )..addStatusListener(_onProgress);
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  int _index = 0;
  bool _held = false;

  /// The user scrolled this card to read it: it no longer advances on its
  /// own, only by a tap. Reset on every new card.
  bool _reading = false;
  bool _sheetOpen = false;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _show(0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _onProgress(AnimationStatus status) {
    if (status == AnimationStatus.completed) _next();
  }

  bool _closing = false;

  /// Back to the selection screen, once, like the end of a story.
  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _pauseControllers();
    Navigator.pop(context);
  }

  void _show(int i) {
    setState(() {
      _index = i;
      _reading = false;
    });
    _progress.forward(from: 0);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _enter.value = 1;
    } else {
      _enter.forward(from: 0);
    }
    if (_held || _sheetOpen) _pauseControllers();
  }

  void _pauseControllers() {
    _progress.stop();
    _enter.stop();
  }

  void _resumeControllers() {
    if (_held || _sheetOpen) return;
    if (!_reading && _progress.value < 1) _progress.forward();
    if (_enter.value < 1) _enter.forward();
  }

  /// The next card; after the last card the comparison closes.
  void _next() {
    if (_index < _story.cards.length - 1) {
      _show(_index + 1);
    } else {
      _close();
    }
  }

  void _prev() => _show(_index > 0 ? _index - 1 : 0);

  Future<void> _openSimilar() async {
    final list = similarFilms(
      _story.cards[_index].similar,
      _story,
      widget.catalog,
    );
    setState(() => _sheetOpen = true);
    _pauseControllers();
    final picked = await showModalBottomSheet<CompareFilm>(
      context: context,
      backgroundColor: SceneColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _SimilarSheet(list: list),
    );
    if (!mounted) return;
    setState(() => _sheetOpen = false);
    if (picked != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FilmDetailsScreen(
            repository: widget.repository,
            filmId: picked.id,
          ),
        ),
      );
    }
    if (mounted) _resumeControllers();
  }

  Future<void> _logScene(CompareFilm target) async {
    _pauseControllers();
    final film = await widget.repository.filmById(target.id);
    if (!mounted || film == null) return _resumeControllers();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LogSceneScreen(repository: widget.repository, initialFilm: film),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      // The story was built without this scene: go back so it can be rebuilt.
      final messenger = ScaffoldMessenger.of(context);
      _close();
      messenger.showSnackBar(
        const SnackBar(content: Text('Scene logged. Compare again to see it.')),
      );
    } else {
      _resumeControllers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _story.cards[_index];
    final films = _story.films;
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          final width = MediaQuery.sizeOf(context).width;
          details.globalPosition.dx < width * 0.3 ? _prev() : _next();
        },
        onLongPressStart: (_) {
          setState(() => _held = true);
          _pauseControllers();
        },
        onLongPressEnd: (_) {
          setState(() => _held = false);
          _resumeControllers();
        },
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 300) _close();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Blurred poster behind the card
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: ImageFiltered(
                  key: ValueKey(card.background.first),
                  imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Transform.scale(
                    scale: 1.2,
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.mode(
                        Color(0xAD000000),
                        BlendMode.darken,
                      ),
                      child: FilmPoster(
                        path: films[card.background.first].poster,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.55, 1],
                  colors: [
                    Color(0x59111319),
                    Color(0xBF111319),
                    SceneColors.background,
                  ],
                ),
              ),
            ),
            // Card
            Positioned.fill(
              top: padding.top + 64,
              bottom: padding.bottom + 88,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Center(
                  // Long cards (large text) scroll. Once the user scrolls a
                  // card it stops advancing on its own until they tap, so
                  // it never moves on mid-read. Short cards do not take the
                  // drag, so a downward swipe still closes the story.
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n is ScrollStartNotification &&
                          n.dragDetails != null &&
                          !_reading) {
                        _pauseControllers();
                        setState(() => _reading = true);
                      }
                      if (n is ScrollEndNotification) _resumeControllers();
                      return false;
                    },
                    child: SingleChildScrollView(
                      key: ValueKey('story-scroll-$_index'),
                      child: _StoryCardView(
                        key: ValueKey(_index),
                        card: card,
                        films: films,
                        enter: _enter,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Progress bars and close
            Positioned(
              top: padding.top + 10,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  for (var i = 0; i < _story.cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: SizedBox(
                          height: 3,
                          child: AnimatedBuilder(
                            animation: _progress,
                            builder: (_, _) => LinearProgressIndicator(
                              value: i < _index
                                  ? 1
                                  : i == _index
                                  ? _progress.value
                                  : 0,
                              backgroundColor: Colors.white24,
                              color: SceneColors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: padding.top + 18,
              left: 16,
              right: 4,
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'SCENETRACE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SceneColors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  if (_held || _reading)
                    Flexible(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          _held ? 'Paused' : 'Tap to continue',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: SceneColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, color: SceneColors.text),
                    onPressed: _close,
                  ),
                ],
              ),
            ),
            // Actions
            Positioned(
              left: 16,
              right: 16,
              bottom: padding.bottom + 22,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (card.inviteFilm != null)
                    _Pill(
                      icon: Icons.add,
                      label: 'Log a scene',
                      onTap: () => _logScene(films[card.inviteFilm!]),
                    ),
                  _Pill(
                    key: const Key('story-similar'),
                    icon: Icons.radar,
                    label: 'Show similar films',
                    onTap: _openSimilar,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 18),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: SceneColors.amber,
      backgroundColor: const Color(0xB3111319),
      side: const BorderSide(color: Color(0x8CFFC174)),
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: const StadiumBorder(),
    ),
  );
}

// ---------------------------------------------------------------- card view

class _StoryCardView extends StatelessWidget {
  const _StoryCardView({
    super.key,
    required this.card,
    required this.films,
    required this.enter,
  });

  final StoryCard card;
  final List<CompareFilm> films;
  final Animation<double> enter;

  @override
  Widget build(BuildContext context) {
    var step = 0;
    Widget rise(Widget child) =>
        _Rise(enter: enter, delay: 0.08 * step++, child: child);
    final textTheme = Theme.of(context).textTheme;
    final big = textTheme.headlineMedium!.copyWith(
      fontWeight: FontWeight.bold,
      height: 1.18,
      color: SceneColors.text,
    );
    final lead = textTheme.titleMedium!.copyWith(
      height: 1.45,
      color: SceneColors.text,
      fontWeight: FontWeight.w400,
    );
    const note = TextStyle(color: SceneColors.muted, fontSize: 13, height: 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (card.layout == PosterLayout.fan) ...[
          _Fan(films: [for (final i in card.posters) films[i]], enter: enter),
          const SizedBox(height: 20),
        ],
        if (card.layout == PosterLayout.hero)
          rise(
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _Poster(film: films[card.posters.first], width: 130),
            ),
          ),
        if (card.layout == PosterLayout.pair)
          rise(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _Pair(films: [for (final i in card.posters) films[i]]),
            ),
          ),
        rise(
          Text(
            card.kicker,
            style: const TextStyle(
              color: SceneColors.amber,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.7,
            ),
          ),
        ),
        if (card.headline.isNotEmpty)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _RichLine(segs: card.headline, style: big),
            ),
          ),
        if (card.bigTags.isNotEmpty)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in card.bigTags)
                    _Tag(emotion: e, large: card.bigTags.length == 1),
                ],
              ),
            ),
          ),
        if (card.bigPercent != null)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: AnimatedBuilder(
                animation: enter,
                builder: (_, _) {
                  final k = Curves.easeOutCubic.transform(
                    const Interval(0.15, 0.85).transform(enter.value),
                  );
                  return Text(
                    '${(card.bigPercent! * k).round()}%',
                    style: const TextStyle(
                      fontSize: 88,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: SceneColors.amber,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
            ),
          ),
        if (card.lead.isNotEmpty)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _RichLine(segs: card.lead, style: lead),
            ),
          ),
        if (card.meter != null)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: AnimatedBuilder(
                  animation: enter,
                  builder: (_, _) => LinearProgressIndicator(
                    minHeight: 8,
                    value:
                        card.meter! *
                        Curves.easeOutCubic.transform(
                          const Interval(0.2, 0.9).transform(enter.value),
                        ),
                    backgroundColor: Colors.white12,
                    color: SceneColors.amber,
                  ),
                ),
              ),
            ),
          ),
        if (card.lead2.isNotEmpty)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _RichLine(segs: card.lead2, style: lead),
            ),
          ),
        if (card.vsYou.isNotEmpty)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Column(
                children: [
                  _VsRow(label: 'You', tags: card.vsYou, ghost: false),
                  const SizedBox(height: 10),
                  _VsRow(label: 'Everyone', tags: card.vsEveryone, ghost: true),
                ],
              ),
            ),
          ),
        if (card.rows.isNotEmpty) const SizedBox(height: 18),
        for (final row in card.rows)
          rise(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FilmRow(row: row, film: films[row.film]),
            ),
          ),
        for (final text in card.notes)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(text, style: note),
            ),
          ),
      ],
    );
  }
}

/// Fades and lifts a child in, staggered by [delay] (0..1 of [enter]).
class _Rise extends StatelessWidget {
  const _Rise({required this.enter, required this.delay, required this.child});

  final Animation<double> enter;
  final double delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = delay.clamp(0.0, 0.6);
    final curve = CurvedAnimation(
      parent: enter,
      curve: Interval(
        start,
        (start + 0.4).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return AnimatedBuilder(
      animation: curve,
      child: child,
      builder: (_, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - curve.value)),
          child: child,
        ),
      ),
    );
  }
}

class _RichLine extends StatelessWidget {
  const _RichLine({required this.segs, required this.style});

  final List<StorySeg> segs;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: style,
      children: [
        for (final seg in segs)
          switch (seg) {
            StoryText(:final text, :final bold) => TextSpan(
              text: text,
              style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
            ),
            StoryTag(:final emotion, :final ghost) => WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                child: _Tag(emotion: emotion, ghost: ghost),
              ),
            ),
          },
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.emotion,
    this.ghost = false,
    this.large = false,
    this.compact = false,
  });

  final int emotion;
  final bool ghost;
  final bool large;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: large
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 6)
        : compact
        ? const EdgeInsets.symmetric(horizontal: 7, vertical: 2)
        : const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: ghost ? SceneColors.surfaceHigh : SceneColors.amberStrong,
      borderRadius: BorderRadius.circular(large ? 10 : 8),
    ),
    child: Text(
      compareEmotions[emotion],
      style: TextStyle(
        color: ghost ? SceneColors.text : _onAmber,
        fontWeight: FontWeight.bold,
        fontSize: large
            ? 28
            : compact
            ? 12
            : 14,
      ),
    ),
  );
}

class _Poster extends StatelessWidget {
  const _Poster({required this.film, required this.width});

  final CompareFilm film;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width * 1.5,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(width > 60 ? 12 : 6),
      boxShadow: const [
        BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 12)),
      ],
    ),
    child: FilmPoster(path: film.poster),
  );
}

class _Pair extends StatelessWidget {
  const _Pair({required this.films});

  final List<CompareFilm> films;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150,
    child: Stack(
      children: [
        for (var i = 0; i < films.length; i++)
          Positioned(
            left: i * 74.0,
            top: 4,
            child: Transform.rotate(
              angle: (i == 0 ? -5 : 5) * 3.14159 / 180,
              child: _Poster(film: films[i], width: 92),
            ),
          ),
      ],
    ),
  );
}

class _Fan extends StatelessWidget {
  const _Fan({required this.films, required this.enter});

  final List<CompareFilm> films;
  final Animation<double> enter;

  @override
  Widget build(BuildContext context) {
    final n = films.length;
    final big = n >= 4;
    final w = big ? 100.0 : 132.0;
    final pos = n == 2
        ? const [(-44.0, 10.0, -7.0), (44.0, 10.0, 7.0)]
        : big
        ? const [
            (-58.0, 14.0, -9.0),
            (0.0, 0.0, 0.0),
            (58.0, 14.0, 9.0),
            (-108.0, 34.0, -15.0),
            (108.0, 34.0, 15.0),
          ].sublist(0, n)
        : const [(-70.0, 20.0, -10.0), (0.0, 0.0, 0.0), (70.0, 20.0, 10.0)];
    final height =
        w * 1.5 + pos.map((p) => p.$2).reduce((a, b) => a > b ? a : b) + 16;
    // Draw outer posters first so the middle ones sit on top.
    final order = List.generate(n, (i) => i)
      ..sort((a, b) => pos[b].$1.abs().compareTo(pos[a].$1.abs()));
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cx = constraints.maxWidth / 2;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final i in order)
                AnimatedBuilder(
                  animation: enter,
                  builder: (_, child) {
                    final k = Curves.easeOutCubic.transform(
                      Interval(
                        0.05 * i,
                        (0.05 * i + 0.45).clamp(0, 1),
                      ).transform(enter.value),
                    );
                    return Positioned(
                      left: cx - w / 2 + pos[i].$1 * k,
                      top: pos[i].$2 * k + 40 * (1 - k),
                      child: Opacity(
                        opacity: k,
                        child: Transform.rotate(
                          angle: pos[i].$3 * k * 3.14159 / 180,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: _Poster(film: films[i], width: w),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _VsRow extends StatelessWidget {
  const _VsRow({required this.label, required this.tags, required this.ghost});

  final String label;
  final List<int> tags;
  final bool ghost;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(
        width: 74,
        child: Text(
          label,
          style: const TextStyle(color: SceneColors.muted, fontSize: 13),
        ),
      ),
      Expanded(
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final e in tags) _Tag(emotion: e, ghost: ghost)],
        ),
      ),
    ],
  );
}

class _FilmRow extends StatelessWidget {
  const _FilmRow({required this.row, required this.film});

  final StoryRow row;
  final CompareFilm film;

  @override
  Widget build(BuildContext context) {
    const valueStyle = TextStyle(color: SceneColors.muted, fontSize: 13);
    return Opacity(
      opacity: row.dimmed ? 0.45 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: BoxDecoration(
          color: const Color(0xD11D2026),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _Poster(film: film, width: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    film.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                      color: SceneColors.text,
                    ),
                  ),
                  if (row.sub != null)
                    Text(
                      row.sub!,
                      style: const TextStyle(
                        color: SceneColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  if (row.tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final e in row.tags)
                            _Tag(emotion: e, compact: true),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (row.trailing.isNotEmpty) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: DefaultTextStyle.merge(
                  textAlign: TextAlign.right,
                  child: _RichLine(segs: row.trailing, style: valueStyle),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- similar sheet

class _SimilarSheet extends StatelessWidget {
  const _SimilarSheet({required this.list});

  final SimilarList list;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            Text(
              list.title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              list.subtitle,
              style: const TextStyle(color: SceneColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (list.films.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No close matches yet. More films are coming to the catalog.',
                  style: TextStyle(color: SceneColors.muted),
                ),
              ),
            for (final item in list.films)
              InkWell(
                key: Key('similar-${item.film.id}'),
                onTap: () => Navigator.pop(context, item.film),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFF2C2F36))),
                  ),
                  child: Row(
                    children: [
                      _Poster(film: item.film, width: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.film.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                ...item.why.map((e) => compareEmotions[e]),
                                item.film.isMine
                                    ? item.film.sceneLabel
                                    : 'reference',
                              ].join(' · '),
                              style: const TextStyle(
                                color: SceneColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        item.label,
                        style: const TextStyle(
                          color: SceneColors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              'ⓘ Films without your scenes use reference profiles.',
              style: TextStyle(color: SceneColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
