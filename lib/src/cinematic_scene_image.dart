import 'dart:ui';

import 'package:material_ui/material_ui.dart';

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
    if (path == null || path == scenePlaceholder) return _posterBackdrop();
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _posterBackdrop(),
    );
  }

  Widget _posterBackdrop() {
    Widget poster({BoxFit fit = BoxFit.cover}) => Image.asset(
      posterPath,
      fit: fit,
      errorBuilder: (_, _, _) => Image.asset(
        posterPlaceholder,
        fit: fit,
        errorBuilder: (_, _, _) =>
            const Center(child: Icon(Icons.movie, size: 56)),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: poster(),
        ),
        ColoredBox(color: const Color(0x99000000)),
        Center(
          child: AspectRatio(aspectRatio: 2 / 3, child: poster()),
        ),
      ],
    );
  }
}
