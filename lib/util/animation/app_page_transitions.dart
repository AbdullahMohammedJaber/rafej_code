import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';

/// The app's push transition: the new page fades in while sliding from the
/// reading-end side (right in English, left in Arabic), and the page beneath
/// it drifts back a little and dims.
Widget appSlideTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final sign = rtl ? -1.0 : 1.0;

  final enter = CurvedAnimation(
    parent: animation,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.exit,
  );
  final under = CurvedAnimation(
    parent: secondaryAnimation,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.exit,
  );

  return SlideTransition(
    position: Tween<Offset>(
      begin: Offset.zero,
      end: Offset(-0.06 * sign, 0),
    ).animate(under),
    child: FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(under),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0.12 * sign, 0),
          end: Offset.zero,
        ).animate(enter),
        child: FadeTransition(opacity: enter, child: child),
      ),
    ),
  );
}

/// A soft fade with a slight zoom, for replacing the whole screen (splash →
/// login, login → home, logout).
Widget appFadeThroughTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final curved = CurvedAnimation(parent: animation, curve: AppMotion.enter);
  return FadeTransition(
    opacity: curved,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
      child: child,
    ),
  );
}

/// Used by the theme so every [MaterialPageRoute] gets [appSlideTransition].
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => appSlideTransition(context, animation, secondaryAnimation, child);
}

/// Route with [appSlideTransition] (for pushing a page).
class AppSlideRoute<T> extends PageRouteBuilder<T> {
  AppSlideRoute({required Widget page})
    : super(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: appSlideTransition,
      );
}

/// Route with [appFadeThroughTransition] (for replacing the screen).
class AppFadeRoute<T> extends PageRouteBuilder<T> {
  AppFadeRoute({required Widget page})
    : super(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: appFadeThroughTransition,
      );
}
