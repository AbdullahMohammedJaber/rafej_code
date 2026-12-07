import 'package:flutter/widgets.dart';

/// The app's fixed text scale (the device's text-size setting is ignored).
///
/// The Figma sizes are small on real phones, so every size is enlarged, the
/// small ones much more than the large ones:
/// - up to [_tinySize] px, sizes are lifted toward a readable floor:
///   8 → 11, 9 → 11.5, 10 → 12 (captions, the bottom bar's labels);
/// - from [_tinySize] to [_largeSize] px the extra shrinks from 2 px to
///   [_largeBoost] px: 12 → 13.8, 14 → 15.7, 16 → 17.5;
/// - from [_largeSize] px up, +[_largeBoost] px.
///
/// Keep writing the Figma sizes in code; tune the overall size here.
class AppTextScaler extends TextScaler {
  const AppTextScaler();

  static const double _tinySize = 10;
  static const double _tinyFloor = 11;
  static const double _largeSize = 20;
  static const double _largeBoost = 1.2;

  static double _scaled(double size) {
    if (size <= 0) return size;
    if (size <= _tinySize) {
      // 8 → 11 … 10 → 12, and anything under 8 keeps rising toward 11.
      final lifted = _tinyFloor + (size - 8) * 0.5;
      return lifted < size ? size : lifted;
    }
    if (size >= _largeSize) return size + _largeBoost;
    final t = (size - _tinySize) / (_largeSize - _tinySize);
    final boost = (_tinyFloor + 1 - _tinySize) + (_largeBoost - 2) * t;
    return size + boost;
  }

  @override
  double scale(double fontSize) => _scaled(fontSize);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => _scaled(14) / 14;

  @override
  bool operator ==(Object other) => other is AppTextScaler;

  @override
  int get hashCode => (AppTextScaler).hashCode;
}
