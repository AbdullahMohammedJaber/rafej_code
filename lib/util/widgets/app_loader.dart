import 'package:flutter/material.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';

/// The app's loading indicator, in the brand colors (navy + gold).
///
/// - [AppLoader.page] — full-screen/section loading: three rotating rings
///   inside a soft floating card.
/// - [AppLoader.inline] — small wave of dots for "load more" rows, sheets and
///   inline busy states.
/// - [AppLoader.button] — white dots sized to sit inside a filled button.
class AppLoader extends StatelessWidget {
  final _AppLoaderType _type;
  final double size;
  final Color? color;

  const AppLoader.page({super.key, this.size = 44, this.color})
    : _type = _AppLoaderType.page;

  const AppLoader.inline({super.key, this.size = 32, this.color})
    : _type = _AppLoaderType.inline;

  const AppLoader.button({super.key, this.size = 26, this.color})
    : _type = _AppLoaderType.button;

  @override
  Widget build(BuildContext context) {
    switch (_type) {
      case _AppLoaderType.page:
        return Center(
          // Pops in softly, delayed a bit so quick loads don't flash it.
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            duration: AppMotion.medium,
            offsetY: 0,
            beginScale: 0.7,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: LoadingAnimationWidget.discreteCircle(
                color: color ?? AppColors.primary,
                secondRingColor: AppColors.secondary,
                thirdRingColor: AppColors.primary.withValues(alpha: 0.35),
                size: size,
              ),
            ),
          ),
        );
      case _AppLoaderType.inline:
        return Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: color ?? AppColors.primary,
            size: size,
          ),
        );
      case _AppLoaderType.button:
        return LoadingAnimationWidget.staggeredDotsWave(
          color: color ?? AppColors.white,
          size: size,
        );
    }
  }
}

enum _AppLoaderType { page, inline, button }
