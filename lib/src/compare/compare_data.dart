import '../data/scene_repository.dart';
import 'compare_engine.dart';
import 'reference_profiles.dart';

/// Builds the comparison catalog from the journal: every film, its published
/// scenes (drafts never count; demo scenes are marked as samples) and its
/// reference profile, if it has one.
Future<List<CompareFilm>> loadCompareCatalog(SceneStore store) async {
  final summaries = await store.filmSummaries();
  final journal = await store.journal();
  final byFilm = <int, List<CompareScene>>{};
  for (final entry in journal) {
    if (entry.scene.isDraft) continue;
    final emotions = <int>[];
    int? primary;
    for (final tag in entry.tags) {
      final e = compareEmotions.indexOf(tag.name);
      if (e < 0) continue;
      emotions.add(e);
      if (tag.id == entry.scene.primaryTagId) primary = e;
    }
    (byFilm[entry.scene.filmId] ??= []).add(
      CompareScene(
        emotions: emotions,
        primary: primary,
        sample: entry.scene.isDemo,
      ),
    );
  }
  return [
    for (final s in summaries)
      CompareFilm(
        id: s.film.id,
        title: s.film.title,
        poster: s.film.poster,
        director: s.film.director,
        year: s.film.year,
        scenes: byFilm[s.film.id] ?? const [],
        referencePercent: referenceProfiles[s.film.seedKey],
      ),
  ];
}
