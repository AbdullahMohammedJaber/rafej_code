import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

/// Green brand header of the login and forgot-password screens: the logo,
/// the tagline and the app name over a soft gold glow.
///
/// By default the content is laid out at the design's full height and
/// centered in it; a smaller [height] crops the bottom (as on
/// forgot-password). With [fitContent] the content is centered in [height]
/// itself, so a short header keeps the logo, tagline and name whole (the
/// content needs about 125).
class AuthHeader extends StatelessWidget {
  final double height;
  final bool fitContent;

  const AuthHeader({
    super.key,
    this.height = _fullHeight,
    this.fitContent = false,
  });

  static const double _fullHeight = 191.36;

  @override
  Widget build(BuildContext context) {
    final layoutHeight = fitContent ? height : _fullHeight;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: layoutHeight,
          maxHeight: layoutHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.header),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Opacity(
                  opacity: 0.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(-0.4, 0),
                        radius: 1.4045,
                        colors: [
                          Color.fromRGBO(201, 141, 58, 1),
                          Color.fromRGBO(151, 106, 44, 0.75),
                          Color.fromRGBO(101, 71, 29, 0.5),
                          Color.fromRGBO(50, 35, 15, 0.25),
                          Color.fromRGBO(0, 0, 0, 0),
                        ],
                        stops: [0, 0.15, 0.3, 0.45, 0.6],
                      ),
                    ),
                  ),
                ),
                StaggeredColumn(
                  mainAxisAlignment: MainAxisAlignment.center,
                  offsetY: 12,
                  children: [
                    const FloatingMotion(distance: 4, child: _Logo()),
                    const SizedBox(height: 7.36),
                    Text(
                      'auth.tagline'.tr(),
                      style: AppTextStyles.cairo(
                        11.04,
                        weight: FontWeight.w600,
                        color: AppColors.white.withValues(alpha: 0.7),
                        lineHeight: 14.72,
                        letterSpacing: 1.104,
                      ),
                    ),
                    const SizedBox(height: 7.36),
                    Text(
                      'auth.brand'.tr(),
                      style: AppTextStyles.cairo(
                        22.08,
                        weight: FontWeight.w900,
                        color: AppColors.white,
                        lineHeight: 29.44,
                        letterSpacing: -0.552,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 58.88,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: AppGradients.goldDiagonal,
              borderRadius: BorderRadius.circular(14.72),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  offset: Offset(0, 23),
                  blurRadius: 23,
                ),
              ],
            ),
          ),
          // The picture is a bit bigger than its gold frame, as designed.
          OverflowBox(
            maxWidth: 64,
            maxHeight: 64,
            child: Container(
              width: 64,
              height: 64,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.logoBackground,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    offset: Offset(0, 4),
                    blurRadius: 4,
                  ),
                  BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 25),
                    blurRadius: 50,
                    spreadRadius: -12,
                  ),
                ],
              ),
              child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
            ),
          ),
        ],
      ),
    );
  }
}
