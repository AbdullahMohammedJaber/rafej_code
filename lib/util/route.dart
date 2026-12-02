// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/animation/app_page_transitions.dart';

// Pushes use the theme's (or [AppSlideRoute]'s) slide + fade; whole-screen
// replacements use [AppFadeRoute]'s fade-through.

Future To(BuildContext context, Widget widget) async {
  return await Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute(builder: (BuildContext context) => widget));
}

Future ToWithFade(BuildContext context, Widget widget) async {
  return await Navigator.of(
    NavigationService.navigatorKey.currentContext!,
  ).push(AppFadeRoute(page: widget));
}

Future ToWithSlide(BuildContext context, Widget widget) async {
  return await Navigator.of(
    context,
    rootNavigator: true,
  ).push(AppSlideRoute(page: widget));
}

Future ToRemove(BuildContext context, Widget widget) async {
  return await Navigator.of(
    context,
  ).pushReplacement(AppFadeRoute(page: widget));
}

Future toRemoveAll(Widget widget) async {
  Navigator.pushAndRemoveUntil(
    NavigationService.navigatorKey.currentContext!,
    AppFadeRoute(page: widget),
    (_) => false,
  );
}

Future ToRemoveExcept(BuildContext context, Widget widget) async {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (BuildContext context) => widget),
    (Route<dynamic> route) {
      return route.isFirst;
    },
  );
}
