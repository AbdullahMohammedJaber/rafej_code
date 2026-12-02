import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/widgets/app_loader.dart';

/// The app's filled call-to-action: a green gradient with a soft green glow.
/// While [loading] it shows [AppLoader.button] and ignores taps.
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Gradient? gradient;
  final double height;
  final double radius;
  final List<BoxShadow>? shadows;
  final FontWeight fontWeight;
  final double fontSize;

  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.gradient,
    this.height = 47.84,
    this.radius = 14.72,
    this.shadows,
    this.fontWeight = FontWeight.w700,
    this.fontSize = 12.88,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: loading ? null : onTap,
      pressedScale: 0.98,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: gradient ?? AppGradients.primaryButton,
          borderRadius: BorderRadius.circular(radius),
          boxShadow:
              shadows ??
              [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  offset: const Offset(0, 7.36),
                  blurRadius: 11.04,
                ),
              ],
        ),
        child: AppStateSwitcher(
          child:
              loading
                  ? const AppLoader.button(key: ValueKey('loading'))
                  : Text(
                    label,
                    key: const ValueKey('label'),
                    style: AppTextStyles.cairo(
                      fontSize,
                      weight: fontWeight,
                      color: AppColors.white,
                      lineHeight: 18.4,
                    ),
                  ),
        ),
      ),
    );
  }
}
