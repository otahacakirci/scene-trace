import 'package:material_ui/material_ui.dart';

import 'src/app_theme.dart';
import 'src/data/scene_trace_database.dart';
import 'src/data/scene_repository.dart';
import 'src/journal_screen.dart';

final sceneTraceDatabase = SceneTraceDatabase();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await sceneTraceDatabase.database;
  runApp(SceneTraceApp(repository: SceneRepository(database)));
}

class SceneTraceApp extends StatelessWidget {
  const SceneTraceApp({super.key, required this.repository});

  final SceneStore repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SceneTrace',
      debugShowCheckedModeBanner: false,
      theme: buildSceneTraceTheme(),
      home: JournalScreen(repository: repository),
    );
  }
}
