import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rafeg/core/config/env.dart';

/// Whether a Google map can be shown.
///
/// On iOS a map created before `GMSServices.provideAPIKey` crashes the app,
/// so the key ([Env.mapsApiKey], `MAPS_API_KEY` in `.env`) is handed to
/// `AppDelegate` through `rafeg/maps` → `provideKey`, which answers whether
/// it was registered. Android reads the key at build time (Gradle →
/// manifest) and doesn't crash without one (the tiles just stay blank), so
/// it's always ready there.
class MapsAvailability {
  MapsAvailability._();

  static const _channel = MethodChannel('rafeg/maps');
  static Future<bool>? _ready;

  static Future<bool> ready() => _ready ??= _check();

  static Future<bool> _check() async {
    if (kIsWeb || !Platform.isIOS) return true;
    if (Env.mapsApiKey.isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>('provideKey', Env.mapsApiKey) ??
          false;
    } catch (_) {
      return false;
    }
  }
}

/// Builds [map] only when [MapsAvailability.ready]; otherwise [fallback]
/// (nothing while checking, which takes one frame).
class MapGate extends StatelessWidget {
  final WidgetBuilder map;
  final Widget fallback;

  const MapGate({super.key, required this.map, required this.fallback});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: MapsAvailability.ready(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.expand();
        return snapshot.data! ? map(context) : fallback;
      },
    );
  }
}
