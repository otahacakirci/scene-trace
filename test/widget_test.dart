import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scene_trace/main.dart';

void main() {
  testWidgets('Journal opens the scene form and validates required fields', (
    tester,
  ) async {
    await tester.pumpWidget(const SceneTraceApp());

    expect(find.text('Your journal starts here'), findsOneWidget);
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();

    expect(find.text('Capture before it fades'), findsOneWidget);
    final preview = find.text('Preview scene');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();

    expect(find.text('This field is required'), findsNWidgets(2));
    expect(find.text('Scene preview'), findsNothing);
  });

  testWidgets('Completed scene can be previewed', (tester) async {
    await tester.pumpWidget(const SceneTraceApp());
    await tester.tap(find.text('Log a scene').first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Film title'),
      'Arrival',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Scene synopsis'),
      'The first contact begins.',
    );
    final mood = find.text('Melancholic');
    await tester.ensureVisible(mood);
    await tester.tap(mood);
    await tester.pumpAndSettle();

    final preview = find.text('Preview scene');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();

    expect(find.text('Scene preview'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Arrival'),
      ),
      findsOneWidget,
    );
    expect(find.text('00:00:00'), findsOneWidget);
  });
}
