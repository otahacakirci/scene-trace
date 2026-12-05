import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/main.dart';
import 'package:scene_trace/src/data/models.dart';
import 'package:scene_trace/src/data/scene_repository.dart';
import 'package:scene_trace/src/scene_details_screen.dart';

class EmptyStore extends Fake implements SceneStore {
  @override
  Future<List<JournalScene>> journal({
    String query = '',
    Set<int> tagIds = const {},
    JournalSort sort = JournalSort.recent,
  }) async => [];
  @override
  Future<List<EmotionTag>> tags() async => [];
  @override
  Future<Map<int, int>> tagCounts() async => {};
}

void main() {
  test('Logged date hides seconds and milliseconds', () {
    expect(
      formatLoggedDate(DateTime(2026, 1, 1, 12, 3, 45, 678)),
      'Logged on Jan 1, 2026 · 12:03',
    );
  });

  testWidgets('Empty Journal opens the scene form', (tester) async {
    await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
    await tester.pumpAndSettle();
    expect(find.text('Your journal starts here'), findsOneWidget);
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();
    expect(find.text('Capture before it fades'), findsOneWidget);
    final save = find.text('Save Scene');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Choose a film first.'), findsOneWidget);
  });

  testWidgets('Time adjustments clamp at zero', (tester) async {
    await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('-10s'));
    await tester.pumpAndSettle();
    final hh = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'HH'),
    );
    expect(hh.controller!.text, '00');
  });

  testWidgets(
    'Scene form remains usable on a small screen with keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });
      await tester.pumpWidget(SceneTraceApp(repository: EmptyStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Log a scene'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Scene synopsis'),
        'A short scene',
      );
      await tester.pumpAndSettle();
      final save = find.text('Save Scene');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
