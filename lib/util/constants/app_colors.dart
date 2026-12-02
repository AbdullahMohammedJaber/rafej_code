import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors
  static const Color primary = Color(0xFF0E6937); // Green (primary buttons)
  static const Color primaryLight = Color(0xFF16A34A);
  static const Color primaryDark = Color(0xFF064820);
  static const Color secondary = Color(0xFFC98D3A); // Gold (secondary)
  static const Color secondaryLight = Color(0xFFE8C38A);
  static const Color customerBlue = Color(
    0xFF3D5A98,
  ); // Employer/customer account type accent

  // Base Colors
  static const Color white = Colors.white;
  static const Color black = Colors.black;

  // Background Colors
  static const Color border = Color(0xffE6E9EA);
  static const Color fieldBorder = Color(0xFFE5E7EB);
  static const Color surface = Color(0xFFF9FAFB); // Screens & input fields
  static const Color cream = Color(0xFFFFFBF4); // Selected gold card
  static const Color logoBackground = Color(0xFFF8F6F1);
  static const Color neutralFill = Color(0xFFF3F4F6); // Chips & icon buttons

  // Accent Colors
  static const Color blue = Color(0xFF3B82F6);
  static const Color red = Color(0xFFEF4444);
  static const Color redDeep = Color(0xFFDC2626); // Cancelled, reject, logout
  static const Color amber = Color(0xFFF59E0B); // Rating, under review
  static const Color purple = Color(0xFF8B5CF6);
  static const Color slate = Color(0xFF4B5563); // Chip text
  static const Color packageText = Color(0xFF7B8590);

  // Text Colors
  static const Color textPrimary = Color(0xFF4D4D4D); // Dark Grey
  static const Color textSecondary = Color(0xFF8D8D8D);
  static const Color heading = Color(0xFF111827);
  static const Color ink = Color(0xFF1F2937); // Titles & input text
  static const Color muted = Color(0xFF6B7280); // Labels & subtitles
  static const Color hint = Color(0xFF9CA3AF);
  static const Color faint = Color(0xFFD1D5DB);

  // Status Colors
  static const Color success = Color(0xFF256428); // Green
  static const Color error = Color(0xFFE7000B); // Red
  static const Color warning = Color(0xFFFFC107);
  static const Color info = Color(0xFF2196F3);

  // Disable instantiation
  AppColors._();
}
