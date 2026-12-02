import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rafeg/util/constants/app_colors.dart';

class AppGradients {
  AppGradients._();

  /// Auth screens' header.
  static final LinearGradient header = css(
    169.01,
    const [AppColors.primary, AppColors.primaryDark],
    const [0.0849, 0.666],
  );

  /// Filled primary buttons.
  static final LinearGradient primaryButton = css(171.55, const [
    AppColors.primary,
    AppColors.primaryLight,
  ]);

  static final LinearGradient primaryDiagonal = css(135, const [
    AppColors.primary,
    AppColors.primaryLight,
  ]);

  static final LinearGradient primaryHorizontal = css(90, const [
    AppColors.primary,
    AppColors.primaryLight,
  ]);

  static final LinearGradient goldDiagonal = css(135, const [
    AppColors.secondary,
    AppColors.secondaryLight,
  ]);

  static final LinearGradient goldHorizontal = css(90, const [
    AppColors.secondary,
    AppColors.secondaryLight,
  ]);

  /// A `linear-gradient(<degrees>deg, ...)` as CSS (and Figma) draws it:
  /// 0deg points up, angles turn clockwise and the gradient line is long
  /// enough for the corners to reach the first and last colors.
  static LinearGradient css(
    double degrees,
    List<Color> colors, [
    List<double>? stops,
  ]) {
    return LinearGradient(
      colors: colors,
      stops: stops,
      transform: _CssAngle(degrees),
    );
  }
}

/// Maps [LinearGradient]'s default centerLeft→centerRight axis onto the CSS
/// gradient line through the center of the painted rect.
class _CssAngle extends GradientTransform {
  final double degrees;

  const _CssAngle(this.degrees);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final radians = degrees * math.pi / 180;
    final dx = math.sin(radians);
    final dy = -math.cos(radians);
    final halfWidth = bounds.width / 2;
    final halfLength = (halfWidth * dx).abs() + (bounds.height / 2 * dy).abs();
    final scale = halfLength / halfWidth;
    final center = bounds.center;

    return Matrix4.translationValues(center.dx, center.dy, 0)
      ..multiply(
        Matrix4(
          dx * scale,
          dy * scale,
          0,
          0, //
          -dy,
          dx,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          1,
        ),
      )
      ..multiply(Matrix4.translationValues(-center.dx, -center.dy, 0));
  }
}
