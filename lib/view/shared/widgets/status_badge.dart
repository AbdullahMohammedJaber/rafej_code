import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

enum BadgeTone {
  success(AppColors.primary),

  /// The lighter green of completed orders and live ads/branches.
  done(AppColors.primaryLight),
  info(AppColors.blue),
  warning(AppColors.secondary),
  pending(AppColors.amber),
  danger(AppColors.redDeep),
  neutral(AppColors.muted);

  final Color color;

  const BadgeTone(this.color);
}

/// Small rounded status label, e.g. `نشط`, `جديد`, `قيد المراجعة`.
class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final double fontSize;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.fontSize = 9.2,
  });

  /// Changing [label] or [tone] (e.g. pausing an ad) tints the badge to the
  /// new color and resizes it smoothly while the new label fades in.
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.enter,
      padding: EdgeInsets.symmetric(
        horizontal: fontSize >= 10 ? 8 : 7.36,
        vertical: fontSize >= 10 ? 2 : 1.84,
      ),
      decoration: ShapeDecoration(
        color:
            tone == BadgeTone.neutral
                ? AppColors.neutralFill
                : tone.color.withValues(alpha: 0.1),
        shape: const StadiumBorder(),
      ),
      child: AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.enter,
        child: AnimatedSwitcher(
          duration: AppMotion.medium,
          child: Text(
            label,
            key: ValueKey(label),
            style: AppTextStyles.cairo(
              fontSize,
              weight: FontWeight.w700,
              color: tone.color,
              lineHeight: fontSize * 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
