import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rafeg/core/data/request/driver/driver_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';

/// Why a location couldn't be read.
enum LocationProblem { serviceOff, denied, deniedForever, failed }

/// The driver's location (guide section 7):
/// - going online and every delivery step send the current position;
/// - while online the position is sent about every 30 s, also with the app
///   in the background (an Android foreground service with a notification;
///   iOS background location). Without a fresh position for 10 minutes the
///   backend offers nothing, even to an "online" driver.
class DriverLocation {
  DriverLocation._();

  static const _sendEvery = Duration(seconds: 30);

  static StreamSubscription<Position>? _stream;
  static Timer? _timer;
  static Position? _last;

  /// The last problem, for the "location refused" explanation.
  static final problem = ValueNotifier<LocationProblem?>(null);

  static bool get tracking => _stream != null;

  /// Asks for the permission when needed. Null when it's usable.
  static Future<LocationProblem?> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationProblem.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.denied => LocationProblem.denied,
      LocationPermission.deniedForever => LocationProblem.deniedForever,
      _ => null,
    };
  }

  /// The current position, or null with [problem] set.
  static Future<Position?> current() async {
    final issue = await ensurePermission();
    problem.value = issue;
    if (issue != null) return null;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      _last = position;
      return position;
    } catch (_) {
      // A recent fix is still good enough for a step.
      final fallback = _last ?? await Geolocator.getLastKnownPosition();
      if (fallback == null) problem.value = LocationProblem.failed;
      return fallback;
    }
  }

  /// [current] as a request body.
  static Future<DriverLocationRequest?> currentRequest() async {
    final position = await current();
    if (position == null) return null;
    return DriverLocationRequest(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  /// Starts the background stream and the 30 s sending (while online).
  static void start() {
    if (tracking) return;
    HelperAuth.onLogout = stop;
    _stream = Geolocator.getPositionStream(
      locationSettings: _settings(),
    ).listen((position) => _last = position, onError: (_) {});
    _timer = Timer.periodic(_sendEvery, (_) => _send());
    _send();
  }

  /// Stops sending (offline, logout, session ended).
  static void stop() {
    _timer?.cancel();
    _timer = null;
    _stream?.cancel();
    _stream = null;
    _last = null;
  }

  static Future<void> _send() async {
    final position = _last;
    if (position == null || !HelperAuth.isLoggedIn) return;
    await UserCaseState().driverUseCase.sendLocation(
      DriverLocationRequest(
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
  }

  static LocationSettings _settings() {
    if (Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: _sendEvery,
        // Keeps the app sending while it's in the background.
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'driver.tracking.title'.tr(),
          notificationText: 'driver.tracking.body'.tr(),
          // Default is the launcher icon, which Android draws as a blank disc.
          notificationIcon: const AndroidResource(
            name: 'ic_notification',
            defType: 'drawable',
          ),
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (Platform.isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high);
  }

  /// Opens the system settings to allow the location.
  static Future<void> openSettings(LocationProblem issue) async {
    if (issue == LocationProblem.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
