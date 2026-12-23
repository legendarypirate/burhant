import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Thickness of the work ring at position [t] (0 = left end, 1 = right end):
/// thin at both ends and thickest at the top, like the arc in the logo.
double workRingThickness(double t) =>
    4 + 15 * math.pow(math.sin(math.pi * t), 0.8).toDouble();

/// Builds a closed half-ring outline whose thickness varies along its length.
///
/// The arc runs from [fromAngle] to [toAngle] (radians, standard math
/// orientation, y pointing up), and only the part between [t0] and [t1] of
/// that run is returned. [thickness] receives the position along the full
/// arc, so a partial arc keeps the same taper as the whole.
Path taperedArcPath({
  required Offset center,
  required double outerRadius,
  required double fromAngle,
  required double toAngle,
  required double Function(double t) thickness,
  double t0 = 0,
  double t1 = 1,
  int steps = 120,
}) {
  final path = Path();
  final count = math.max(2, (steps * (t1 - t0)).ceil());

  Offset at(double t, double radius) {
    final angle = fromAngle + (toAngle - fromAngle) * t;
    return Offset(
      center.dx + radius * math.cos(angle),
      center.dy - radius * math.sin(angle),
    );
  }

  for (var i = 0; i <= count; i += 1) {
    final t = t0 + (t1 - t0) * i / count;
    final point = at(t, outerRadius);
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  for (var i = count; i >= 0; i -= 1) {
    final t = t0 + (t1 - t0) * i / count;
    final point = at(t, outerRadius - thickness(t));
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/// The half-circle work-day ring, drawn in a 350×196 design box and scaled to
/// the available width. [child] sits in the middle, under the arc.
class WorkRing extends StatelessWidget {
  const WorkRing({
    super.key,
    required this.progress,
    required this.semanticsLabel,
    this.child,
  });

  /// 0 = nothing worked yet, 1 = the whole shift; clamped.
  final double progress;
  final String semanticsLabel;
  final Widget? child;

  static const double designWidth = 350;
  static const double designHeight = 196;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / designWidth;
          return Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  container: true,
                  label: semanticsLabel,
                  image: true,
                  child: CustomPaint(
                    painter: WorkRingPainter(
                      progress: progress.clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ),
              if (child != null)
                Positioned(
                  left: 55 * scale,
                  right: 55 * scale,
                  bottom: 14 * scale,
                  child: child!,
                ),
            ],
          );
        },
      ),
    );
  }
}

class WorkRingPainter extends CustomPainter {
  const WorkRingPainter({required this.progress});

  final double progress;

  static const Offset _center = Offset(175, 190);
  static const double _outerRadius = 172;

  Path _arc({double t0 = 0, double t1 = 1}) => taperedArcPath(
        center: _center,
        outerRadius: _outerRadius,
        fromAngle: math.pi,
        toAngle: 0,
        thickness: workRingThickness,
        t0: t0,
        t1: t1,
      );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.width / WorkRing.designWidth;
    canvas.scale(scale);

    final paint = Paint()..isAntiAlias = true;
    if (progress < 1) {
      canvas.drawPath(
        _arc(t0: progress),
        paint..color = AppTheme.ringTrack,
      );
    }
    if (progress > 0) {
      canvas.drawPath(_arc(t1: progress), paint..color = AppTheme.brand);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WorkRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
