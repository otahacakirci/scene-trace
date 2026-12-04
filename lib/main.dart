import 'package:material_ui/material_ui.dart';

import 'src/app_theme.dart';
import 'src/journal_screen.dart';

void main() => runApp(const SceneTraceApp());

class SceneTraceApp extends StatelessWidget {
  const SceneTraceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SceneTrace',
      debugShowCheckedModeBanner: false,
      theme: buildSceneTraceTheme(),
      home: const JournalScreen(),
    );
  }
}
