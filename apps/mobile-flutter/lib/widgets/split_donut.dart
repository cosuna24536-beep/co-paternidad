import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DonutSegment {
  final String label;
  final double value;
  final Color color;
  const DonutSegment(this.label, this.value, this.color);
}

/// Dona plana de reparto con leyenda. Sin gradientes.
class SplitDonut extends StatelessWidget {
  final List<DonutSegment> segments;
  final String centerLabel;
  final double size;

  const SplitDonut({
    super.key,
    required this.segments,
    required this.centerLabel,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final strong = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    return Row(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _DonutPainter(
                  segments,
                  isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              Text(
                centerLabel,
                style: AppTypography.mono(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: strong,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.h16,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in segments)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: s.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      AppSpacing.h8,
                      Expanded(
                        child: Text(
                          s.label,
                          style: AppTypography.sans(
                            fontSize: AppTypography.label14,
                            color: muted,
                          ),
                        ),
                      ),
                      Text(
                        total <= 0
                            ? '0%'
                            : '${(s.value / total * 100).round()}%',
                        style: AppTypography.mono(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w700,
                          color: strong,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  final Color track;
  _DonutPainter(this.segments, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final arc = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      arc,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final s in segments) {
      final sweep = s.value / total * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(
        arc,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = s.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.segments != segments || old.track != track;
}
