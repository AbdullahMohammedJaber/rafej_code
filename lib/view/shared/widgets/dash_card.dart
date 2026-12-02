import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';

/// The white rounded card ("GlassCard" in the design) used across the
/// dashboard screens. [highlighted] gives it the cream/gold look of an
/// unread or featured item.
class DashCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlighted;
  final double radius;

  const DashCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(13),
    this.onTap,
    this.highlighted = false,
    this.radius = 14.72,
  });

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: AppMotion.medium,
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: highlighted ? AppColors.cream : AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color:
              highlighted
                  ? AppColors.secondary.withValues(alpha: 0.22)
                  : AppColors.fieldBorder,
          width: 1.84,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 3.68),
            blurRadius: 5.52,
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, pressedScale: 0.98, child: card);
  }
}
