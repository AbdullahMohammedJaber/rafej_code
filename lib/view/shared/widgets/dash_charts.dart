import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

/// A smooth line with a fading fill under it. With [labels] / [yTicks] it
/// also draws the x labels and y ticks of the reports chart. Time runs left
/// to right in both directions, as in the design.
class SmoothAreaChart extends StatelessWidget {
  final List<double> points;
  final double? maxY;
  final Color color;
  final List<String> labels;
  final List<double> yTicks;
  final double strokeWidth;

  const SmoothAreaChart({
    super.key,
    required this.points,
    required this.color,
    this.maxY,
    this.labels = const [],
    this.yTicks = const [],
    this.strokeWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration:
          AppMotion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder:
          (context, progress, _) => CustomPaint(
            size: Size.infinite,
            painter: _AreaPainter(
              points: points,
              maxY: maxY ?? points.reduce(math.max) * 1.15,
              color: color,
              labels: labels,
              yTicks: yTicks,
              strokeWidth: strokeWidth,
              progress: progress,
              // Painted text doesn't read the app's text scale by itself.
              textScaler: MediaQuery.textScalerOf(context),
            ),
          ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  final List<double> points;
  final double maxY;
  final Color color;
  final List<String> labels;
  final List<double> yTicks;
  final double strokeWidth;
  final double progress;
  final TextScaler textScaler;

  _AreaPainter({
    required this.points,
    required this.maxY,
    required this.color,
    required this.labels,
    required this.yTicks,
    required this.strokeWidth,
    required this.progress,
    required this.textScaler,
  });

  static final _axisStyle = AppTextStyles.cairo(8, color: AppColors.hint);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final left = yTicks.isEmpty ? 0.0 : 34.0;
    final bottom = labels.isEmpty ? 0.0 : 22.0;
    final chart = Rect.fromLTRB(left, 4, size.width, size.height - bottom);

    for (final tick in yTicks) {
      final y = chart.bottom - tick / maxY * chart.height;
      _text(canvas, _compact(tick), Offset(left - 6, y), alignEnd: true);
      canvas.drawLine(
        Offset(chart.left, y),
        Offset(chart.right, y),
        Paint()
          ..color = AppColors.fieldBorder
          ..strokeWidth = 0.6,
      );
    }
    for (var i = 0; i < labels.length; i++) {
      final x = chart.left + chart.width * i / (labels.length - 1);
      _text(canvas, labels[i], Offset(x, size.height - 8), center: true);
    }

    final offsets = [
      for (var i = 0; i < points.length; i++)
        Offset(
          chart.left + chart.width * i / (points.length - 1),
          chart.bottom - points[i] / maxY * chart.height * progress,
        ),
    ];
    final line = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final previous = offsets[i - 1];
      final current = offsets[i];
      final midX = (previous.dx + current.dx) / 2;
      line.cubicTo(midX, previous.dy, midX, current.dy, current.dx, current.dy);
    }
    final area =
        Path.from(line)
          ..lineTo(chart.right, chart.bottom)
          ..lineTo(chart.left, chart.bottom)
          ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
        ).createShader(chart),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool center = false,
    bool alignEnd = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _axisStyle),
      textDirection: TextDirection.rtl,
      textScaler: textScaler,
    )..layout();
    var dx = anchor.dx;
    if (center) dx -= painter.width / 2;
    if (alignEnd) dx -= painter.width;
    painter.paint(canvas, Offset(dx, anchor.dy - painter.height / 2));
  }

  static String _compact(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 100000) return '${(value / 1000).round()}K';
    return value.round().toString();
  }

  @override
  bool shouldRepaint(_AreaPainter old) =>
      old.progress != progress ||
      old.points != points ||
      old.maxY != maxY ||
      old.textScaler != textScaler;
}

/// A ring split into [values] (fractions of 1), each in [colors].
class DonutChart extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final double thickness;

  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    this.thickness = 16,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration:
          AppMotion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder:
          (context, progress, _) => CustomPaint(
            painter: _DonutPainter(values, colors, thickness, progress),
          ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double thickness;
  final double progress;

  _DonutPainter(this.values, this.colors, this.thickness, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(thickness / 2);
    const gap = 0.04;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] * 2 * math.pi * progress;
      canvas.drawArc(
        rect,
        start,
        math.max(sweep - gap, 0),
        false,
        Paint()
          ..color = colors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.progress != progress;
}
