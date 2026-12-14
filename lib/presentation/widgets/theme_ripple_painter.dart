import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Slow, refined theme transition wave painter matching seller_hub:
/// - Entering Dark Mode: slate-dark wavefront border & soft shadow aura.
/// - Entering Light Mode: warm golden sunbeam wavefront border & bloom.
class ThemeRipplePainter extends CustomPainter {
  final double progress;
  final Offset origin;
  final Color targetColor;
  final Color? waveColor;
  final bool? isDark;

  ThemeRipplePainter({
    required this.progress,
    required this.origin,
    required this.targetColor,
    this.waveColor,
    this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final double maxRadius = math.sqrt(
      math.pow(math.max(origin.dx, size.width - origin.dx), 2) +
          math.pow(math.max(origin.dy, size.height - origin.dy), 2),
    );

    final currentRadius = maxRadius * progress;
    final fadeOut = (1.0 - progress).clamp(0.0, 1.0);
    final enteringDark = isDark ?? (targetColor.computeLuminance() < 0.25);

    if (enteringDark) {
      const slateEdge = Color(0xFF334155);

      final sparkProgress = (progress / 0.20).clamp(0.0, 1.0);
      if (sparkProgress < 1.0) {
        final sparkFade = math.sin(sparkProgress * math.pi);
        final sparkPaint = Paint()
          ..color =
              slateEdge.withValues(alpha: (0.35 * sparkFade).clamp(0.0, 1.0))
          ..style = PaintingStyle.fill;
        canvas.drawCircle(origin, 20 * sparkProgress + 2, sparkPaint);
      }

      if (currentRadius > 6) {
        final bandWidth = 26.0 * fadeOut + 6.0;
        final auraPaint = Paint()
          ..color =
              Colors.black.withValues(alpha: (0.42 * fadeOut).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = bandWidth
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, bandWidth * 0.45);
        canvas.drawCircle(origin, currentRadius, auraPaint);
      }

      final rimPaint = Paint()
        ..color = slateEdge.withValues(
            alpha: (0.65 * fadeOut * fadeOut).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * fadeOut + 0.6;
      canvas.drawCircle(origin, currentRadius, rimPaint);
    } else {
      const sunbeamEdge = Color(0xFFF59E0B);
      final sunGoldAura = waveColor ?? const Color(0xFFFBBF24);

      final sparkProgress = (progress / 0.20).clamp(0.0, 1.0);
      if (sparkProgress < 1.0) {
        final sparkFade = math.sin(sparkProgress * math.pi);
        final sparkPaint = Paint()
          ..color =
              sunGoldAura.withValues(alpha: (0.45 * sparkFade).clamp(0.0, 1.0))
          ..style = PaintingStyle.fill;
        canvas.drawCircle(origin, 20 * sparkProgress + 2, sparkPaint);
      }

      if (currentRadius > 6) {
        final bandWidth = 26.0 * fadeOut + 6.0;
        final auraPaint = Paint()
          ..color =
              sunGoldAura.withValues(alpha: (0.35 * fadeOut).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = bandWidth
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, bandWidth * 0.45);
        canvas.drawCircle(origin, currentRadius, auraPaint);
      }

      final rimPaint = Paint()
        ..color = sunbeamEdge.withValues(
            alpha: (0.65 * fadeOut * fadeOut).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * fadeOut + 0.6;
      canvas.drawCircle(origin, currentRadius, rimPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ThemeRipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.origin != origin ||
        oldDelegate.isDark != isDark ||
        oldDelegate.waveColor != waveColor ||
        oldDelegate.targetColor != targetColor;
  }
}
