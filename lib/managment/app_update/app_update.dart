import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/storge/storge.dart';
import 'package:rafeg/util/storge/storge_key.dart';
import 'package:rafeg/view/shared/app_update_dialog.dart';

/// The "update the app" dialog, driven entirely from **Firebase Remote
/// Config** (project `rfeejproject`), with one JSON parameter per platform
/// because Android and iOS ship different version numbers:
///
/// - `app_update_android`
/// - `app_update_ios`
///
/// ```json
/// {
///   "enabled": true,
///   "latestVersion": "2.0.0",
///   "minVersion": "1.0.0",
///   "storeUrl": "https://apps.apple.com/app/id0000000000",
///   "titleAr": "", "titleEn": "",
///   "messageAr": "", "messageEn": "",
///   "remindAfterHours": 24
/// }
/// ```
///
/// - Installed version (`pubspec.yaml` `version`, without `+build`)
///   below `minVersion` → **forced** dialog: no "later", can't be closed.
/// - Below `latestVersion` only → **optional** dialog with "later"; after
///   "later" it comes back for the same version once `remindAfterHours`
///   have passed (0 = on every launch).
/// - `enabled: false`, a missing/invalid parameter, no internet or a Firebase
///   failure → no dialog: the app is never blocked by this check.
/// - `storeUrl` is optional on Android (defaults to the Play listing of this
///   package), **required on iOS** (the App Store link needs the app id).
/// - Empty texts fall back to the app's own (`app_update.*`).
///
/// Changes published in the console reach open apps at once (real-time
/// Remote Config): a dialog on screen updates itself, closes when no longer
/// needed, or turns forced.
class AppUpdate {
  AppUpdate._();

  static String get _key =>
      Platform.isIOS ? 'app_update_ios' : 'app_update_android';

  /// What the dialog shows now; null = no update to offer.
  static final ValueNotifier<AppUpdateInfo?> current = ValueNotifier(null);

  static PackageInfo? _package;
  static bool _showing = false;
  static bool _started = false;

  /// Called once in `main`, after Firebase is initialized. Doesn't wait for
  /// the network: the dialog appears whenever the config arrives.
  static void init() {
    if (_started || kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    _started = true;
    unawaited(_start());
  }

  static Future<void> _start() async {
    try {
      _package = await PackageInfo.fromPlatform();
      final config = FirebaseRemoteConfig.instance;
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 15),
          // Real-time updates arrive anyway; this only limits plain fetches.
          minimumFetchInterval:
              kDebugMode ? Duration.zero : const Duration(minutes: 30),
        ),
      );
      // Last activated values are used straight away (offline launch).
      _evaluate();
      config.onConfigUpdated.listen(
        (update) async {
          if (!update.updatedKeys.contains(_key)) return;
          await config.activate();
          _evaluate();
        },
        onError:
            (Object error) => debugPrint('AppUpdate realtime failed: $error'),
      );
      AppLifecycleListener(onResume: () => unawaited(_fetch()));
      await _fetch();
    } catch (error, stack) {
      debugPrint('AppUpdate init failed: $error\n$stack');
    }
  }

  static Future<void> _fetch() async {
    try {
      await FirebaseRemoteConfig.instance.fetchAndActivate();
    } catch (error) {
      debugPrint('AppUpdate fetch failed: $error');
    }
    _evaluate();
  }

  /// Compares the config with the installed version and shows, updates or
  /// closes the dialog.
  static void _evaluate() {
    final package = _package;
    if (package == null) return;
    final info = AppUpdateInfo.resolve(
      raw: FirebaseRemoteConfig.instance.getString(_key),
      installed: package.version,
      packageName: package.packageName,
    );
    if (info != null && !info.force && _snoozed(info.latestVersion)) {
      current.value = null;
      return;
    }
    current.value = info;
    if (info != null) _show();
  }

  static void _show() {
    if (_showing) return;
    final context = NavigationService.navigatorKey.currentContext;
    if (context == null) {
      // The navigator isn't built yet (cold start): try after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _evaluate());
      return;
    }
    _showing = true;
    AppUpdateDialog.show(context).whenComplete(() {
      _showing = false;
      // Turned forced while closing, or "later" on an outdated minimum.
      _evaluate();
    });
  }

  /// "Later" on the optional dialog.
  static void snooze(AppUpdateInfo info) {
    AppStorage.write(StorageKeys.updateSnooze, {
      'version': info.latestVersion,
      'hours': info.remindAfterHours,
      'at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static bool _snoozed(String version) {
    final saved = AppStorage.read<Map>(StorageKeys.updateSnooze);
    if (saved == null || saved['version'] != version) return false;
    final hours = (saved['hours'] as num?)?.toInt() ?? 24;
    final at = (saved['at'] as num?)?.toInt() ?? 0;
    final elapsed = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(at),
    );
    return elapsed < Duration(hours: hours);
  }
}

/// One platform's Remote Config parameter, resolved against the installed
/// version.
class AppUpdateInfo {
  final bool force;
  final String installedVersion;
  final String latestVersion;
  final String storeUrl;
  final String? titleAr;
  final String? titleEn;
  final String? messageAr;
  final String? messageEn;
  final int remindAfterHours;

  const AppUpdateInfo({
    required this.force,
    required this.installedVersion,
    required this.latestVersion,
    required this.storeUrl,
    this.titleAr,
    this.titleEn,
    this.messageAr,
    this.messageEn,
    this.remindAfterHours = 24,
  });

  /// The texts to show in [languageCode], or null for the app's own.
  String? title(String languageCode) =>
      languageCode == 'en' ? titleEn : titleAr;
  String? message(String languageCode) =>
      languageCode == 'en' ? messageEn : messageAr;

  /// Null when there is nothing to offer (or the parameter can't be used).
  static AppUpdateInfo? resolve({
    required String raw,
    required String installed,
    required String packageName,
  }) {
    if (raw.trim().isEmpty) return null;
    final Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      json = decoded;
    } catch (error) {
      debugPrint('AppUpdate: invalid JSON in Remote Config: $error');
      return null;
    }
    if (json['enabled'] == false) return null;

    String? text(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    final latest = text('latestVersion');
    final minimum = text('minVersion');
    final force = minimum != null && compareVersions(installed, minimum) < 0;
    final outdated = latest != null && compareVersions(installed, latest) < 0;
    if (!force && !outdated) return null;

    final storeUrl =
        text('storeUrl') ??
        (Platform.isAndroid
            ? 'https://play.google.com/store/apps/details?id=$packageName'
            : null);
    if (storeUrl == null) {
      debugPrint('AppUpdate: storeUrl is required on iOS.');
      return null;
    }

    final hours = json['remindAfterHours'];
    return AppUpdateInfo(
      force: force,
      installedVersion: installed,
      // A forced update with no latestVersion offers the minimum.
      latestVersion: latest ?? minimum!,
      storeUrl: storeUrl,
      titleAr: text('titleAr'),
      titleEn: text('titleEn'),
      messageAr: text('messageAr'),
      messageEn: text('messageEn'),
      remindAfterHours: hours is num && hours >= 0 ? hours.toInt() : 24,
    );
  }

  /// Compares dotted versions part by part (`1.10.0` > `1.9.3`); a `+build`
  /// suffix and anything non-numeric are ignored, missing parts count as 0.
  static int compareVersions(String a, String b) {
    List<int> parts(String v) =>
        v
            .split('+')
            .first
            .split('.')
            .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
            .toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < (x.length > y.length ? x.length : y.length); i++) {
      final diff = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (diff != 0) return diff.sign;
    }
    return 0;
  }
}
