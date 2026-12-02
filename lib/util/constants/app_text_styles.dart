import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rafeg/util/constants/app_colors.dart';

/// The app's typeface (Cairo). Sizes and line heights are the design's pixel
/// values; [lineHeight] is converted to Flutter's height multiplier.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle cairo(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? lineHeight,
    double? letterSpacing,
  }) {
    return GoogleFonts.cairo(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: lineHeight == null ? null : lineHeight / size,
      letterSpacing: letterSpacing,
    );
  }
}
