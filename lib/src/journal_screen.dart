import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'log_scene_screen.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  int _selectedTab = 0;

  static const _tabs = [
    ('Journal', Icons.movie_outlined, Icons.movie),
    ('Explore', Icons.explore_outlined, Icons.explore),
    ('Collections', Icons.video_library_outlined, Icons.video_library),
    ('Profile', Icons.person_outline, Icons.person),
  ];

  void _openLogScene() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LogSceneScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SceneTrace',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Text(
              'FILM SCENE JOURNAL',
              style: TextStyle(
                color: SceneColors.amber,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: _selectedTab == 0
            ? _JournalEmptyState(onAddScene: _openLogScene)
            : _SectionIntro(title: _tabs[_selectedTab].$1),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openLogScene,
        tooltip: 'Log a scene',
        backgroundColor: SceneColors.amberStrong,
        foregroundColor: const Color(0xFF472A00),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (index) => setState(() => _selectedTab = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: SceneColors.surface,
        selectedItemColor: SceneColors.amber,
        unselectedItemColor: SceneColors.muted,
        items: [
          for (final tab in _tabs)
            BottomNavigationBarItem(
              icon: Icon(tab.$2),
              activeIcon: Icon(tab.$3),
              label: tab.$1,
            ),
        ],
      ),
    );
  }
}

class _JournalEmptyState extends StatelessWidget {
  const _JournalEmptyState({required this.onAddScene});

  final VoidCallback onAddScene;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.movie_filter_outlined,
              size: 64,
              color: SceneColors.amber,
            ),
            const SizedBox(height: 24),
            Text(
              'Your journal starts here',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Keep the film moments that stay with you, one scene at a time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: SceneColors.muted),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAddScene,
              icon: const Icon(Icons.add),
              label: const Text('Log a scene'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
