import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/src/app_theme.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/data/scene_trace_database.dart';
import 'package:scene_trace/src/data/seed_data.dart';
import 'package:scene_trace/src/journal_screen.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('QA Profile empty state excludes sample scenes', (tester) async {
    const filename = 'scene_trace_phase08_empty_qa_test.db';
    final store = SceneTraceDatabase(filename: filename);
    final path = await store.filePath;
    await deleteDatabase(path);
    try {
      final repo = SceneRepository(await store.database);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildSceneTraceTheme(),
          home: JournalScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.text('Your story starts with a scene.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-stat-Published scenes')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-stat-Collections')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.textContaining('sample scenes are available'),
        250,
      );
      expect(
        find.textContaining(
          'Sample scenes and collections are excluded from your activity.',
        ),
        findsOneWidget,
      );
    } finally {
      await store.close();
      await deleteDatabase(path);
    }
  });

  testWidgets(
    'QA repository and Profile exclude demo data and refresh after details',
    (tester) async {
      const filename = 'scene_trace_phase08_qa_test.db';
      final store = SceneTraceDatabase(filename: filename);
      final path = await store.filePath;
      await deleteDatabase(path);
      try {
        final repo = SceneRepository(await store.database);
        final seeded = await repo.journal();
        expect(seeded.where((e) => e.scene.isDemo), hasLength(demoSceneCount));
        final filmId = await repo.addFilm(
          title: 'My Profile Film',
          director: 'Director',
          year: 2026,
        );
        final tagId = (await repo.tags()).first.id;
        final publishedId = await repo.addScene(
          filmId: filmId,
          timecode: '00:10:00',
          synopsis: 'Personal published scene',
          notes: '',
          tagIds: {tagId},
          primaryTagId: tagId,
          isFavourite: true,
        );
        await repo.addScene(
          filmId: filmId,
          timecode: '00:20:00',
          synopsis: 'Personal draft scene',
          notes: '',
          tagIds: {},
          isDraft: true,
        );
        await repo.addCollection('My collection');
        final entries = await repo.journal();
        expect(entries.where((e) => !e.scene.isDemo), hasLength(2));
        expect(
          (await repo.collectionOverviews()).where((c) => !c.collection.isDemo),
          hasLength(1),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildSceneTraceTheme(),
            home: JournalScreen(repository: repo),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile').last);
        await tester.pumpAndSettle();
        for (final label in [
          'Published scenes',
          'Drafts',
          'Films with scenes',
          'Favorite scenes',
          'Collections',
        ]) {
          expect(
            find.descendant(
              of: find.byKey(Key('profile-stat-$label')),
              matching: find.text('1'),
            ),
            findsOneWidget,
          );
        }
        await tester.ensureVisible(
          find.byKey(const Key('profile-stat-Favorite scenes')),
        );
        await tester.tap(find.byKey(const Key('profile-stat-Favorite scenes')));
        await tester.pumpAndSettle();
        expect(find.text('Personal published scene'), findsOneWidget);
        await tester.tap(find.text('Personal published scene'));
        await tester.pumpAndSettle();
        expect(find.text('Scene Details'), findsOneWidget);
        await tester.tap(find.byTooltip('Remove favorite'));
        await tester.pumpAndSettle();
        expect((await repo.sceneById(publishedId))!.isFavourite, isFalse);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const Key('profile-stat-Favorite scenes')),
            matching: find.text('0'),
          ),
          findsOneWidget,
        );
      } finally {
        await store.close();
        await deleteDatabase(path);
      }
    },
  );
}
