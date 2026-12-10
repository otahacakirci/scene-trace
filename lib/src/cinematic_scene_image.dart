import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'data/seed_data.dart';

/// Shows a local scene still, or a cinematic backdrop made from its film poster.
class CinematicSceneImage extends StatelessWidget {
  const CinematicSceneImage({
    super.key,
    required this.sceneImagePath,
    required this.posterPath,
  });

  final String? sceneImagePath;
  final String posterPath;

  @override
  Widget build(BuildContext context) {
    final path = sceneImagePath;
    if (path == null || path.isEmpty || path == scenePlaceholder) {
      return _posterBackdrop();
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _posterBackdrop(),
    );
  }

  Widget _posterBackdrop() {
    if (posterPath.isEmpty || posterPath == posterPlaceholder) {
      return missingFilmArtwork;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Image.asset(
            posterPath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const ColoredBox(color: Color(0x99000000)),
        Center(
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: Image.asset(
              posterPath,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => missingFilmArtwork,
            ),
          ),
        ),
      ],
    );
  }
}

const missingFilmArtwork = DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [SceneColors.surfaceHigh, SceneColors.background],
    ),
  ),
  child: Center(
    child: Icon(Icons.movie_outlined, color: SceneColors.amber, size: 36),
  ),
);
