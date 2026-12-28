import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/sky/sky_brush.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// What stands in the sky of a [SkyScene] or a [SkyStage].
enum SkyBody {
  /// Only its light.
  none,

  /// The sun.
  sun,

  /// The moon.
  moon,
}

/// A landscape in [tone]'s light: sky, dunes, and maybe the sun or the moon.
///
/// It says nothing, so screen readers skip it.
class SkyScene extends StatelessWidget {
  /// Creates the scene.
  const new({
    required this.tone,
    this.ground,
    this.body = SkyBody.none,
    this.at,
    this.duneHeight = 22,
    super.key,
  });

  /// Colours of the sky.
  final SkyTone tone;

  /// What the nearest dune runs into. Defaults to the card colour.
  final Color? ground;

  /// What stands in the sky.
  final SkyBody body;

  /// Where it stands. The light comes from here too. Defaults to the middle
  /// of the horizon.
  final AlignmentGeometry? at;

  /// Height of the dunes.
  final double duneHeight;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return ExcludeSemantics(
      child: ClipRect(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ScenePainter(
            brush: SkyBrush(
              tone: tone.inPalette(theme.surfaces),
              colors: theme.surfaces,
              textDirection: Directionality.of(context),
            ),
            ground: ground ?? theme.colors.card,
            body: body,
            at: at?.resolve(Directionality.of(context)),
            duneHeight: duneHeight,
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  const new({
    required this.brush,
    required this.ground,
    required this.body,
    required this.at,
    required this.duneHeight,
  });

  final SkyBrush brush;
  final Color ground;
  final SkyBody body;
  final Alignment? at;
  final double duneHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height - duneHeight;
    final light = at?.alongSize(size) ?? Offset(size.width / 2, horizon);
    brush
      ..backdrop(canvas, size, horizon: horizon)
      ..glow(canvas, light, size.width * 0.46)
      ..stars(canvas, size, horizon: horizon);
    _paintBody(canvas, light);
    brush.dunes(canvas, size, horizon: horizon, ground: ground);
  }

  void _paintBody(Canvas canvas, Offset at) => switch (body) {
    SkyBody.none => null,
    SkyBody.sun => brush.sun(canvas, at),
    SkyBody.moon => brush.moon(canvas, at),
  };

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.brush.tone != brush.tone ||
      old.brush.colors != brush.colors ||
      old.brush.textDirection != brush.textDirection ||
      old.ground != ground ||
      old.body != body ||
      old.at != at ||
      old.duneHeight != duneHeight;
}

/// A whole page of sky, for reciting and counting.
///
/// Dark enough for text all the way down. The light sits at [at]. Give [child]
/// `buildSkyTheme`, so its controls suit the sky.
class SkyStage extends StatelessWidget {
  /// Creates the stage behind [child].
  const new({
    required this.tone,
    required this.child,
    this.at = Alignment.bottomCenter,
    super.key,
  });

  /// Colours of the sky.
  final SkyTone tone;

  /// Where its light comes from.
  final AlignmentGeometry at;

  /// Content over the sky.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surfaces = context.theme.surfaces;
    return ClipRect(
      child: CustomPaint(
        painter: _StagePainter(
          brush: SkyBrush(
            tone: tone.inPalette(surfaces),
            colors: surfaces,
            textDirection: Directionality.of(context),
          ),
          at: at.resolve(Directionality.of(context)),
        ),
        child: child,
      ),
    );
  }
}

class _StagePainter extends CustomPainter {
  const new({required this.brush, required this.at});

  final SkyBrush brush;
  final Alignment at;

  @override
  void paint(Canvas canvas, Size size) => brush
    ..stage(canvas, size)
    ..glow(canvas, at.alongSize(size), size.width * 0.5, strength: 0.7)
    ..stars(canvas, size, horizon: size.height);

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.brush.tone != brush.tone ||
      old.brush.colors != brush.colors ||
      old.at != at;
}
