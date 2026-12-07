import 'package:flutter/services.dart' show rootBundle;

/// App configuration from the environment file (`.env`, git-ignored;
/// template: `.env.example`).
///
/// Two sources, read once by [load] at the top of `main`:
/// 1. `--dart-define-from-file=<file>` (wins). Used for store builds:
///    `flutter build appbundle --dart-define-from-file=.env.production`.
/// 2. `.env` bundled as an asset (pubspec), so a plain `flutter run` (any
///    IDE, terminal, hot restart) gets the values with no extra flag.
///    Edits to `.env` need a hot restart at least (assets aren't hot-reloaded).
///
/// Note: anything shipped in the app can be extracted from it. `.env` keeps
/// keys out of git; the keys themselves must still be restricted on their
/// provider (e.g. the Maps key to `com.onpoint.rafeg`).
class Env {
  Env._();

  static const _defines = {
    'APP_ENV': String.fromEnvironment('APP_ENV'),
    'API_BASE_URL': String.fromEnvironment('API_BASE_URL'),
    'MAPS_API_KEY': String.fromEnvironment('MAPS_API_KEY'),
  };

  static Map<String, String> _file = const {};

  /// Reads the bundled `.env`. Never throws: a missing or unreadable file
  /// leaves only the dart-defines, and [missing] reports what's absent.
  static Future<void> load() async {
    try {
      _file = parse(await rootBundle.loadString('.env'));
    } catch (_) {
      _file = const {};
    }
  }

  /// `KEY=value` lines; `#` comments, blank lines, `export ` and surrounding
  /// quotes are handled.
  static Map<String, String> parse(String text) {
    final values = <String, String>{};
    for (var line in text.split(RegExp(r'\r?\n'))) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (line.startsWith('export ')) line = line.substring(7).trim();
      final eq = line.indexOf('=');
      if (eq <= 0) continue;
      var value = line.substring(eq + 1).trim();
      if (value.length >= 2 &&
          (value.startsWith('"') && value.endsWith('"') ||
              value.startsWith("'") && value.endsWith("'"))) {
        value = value.substring(1, value.length - 1);
      }
      values[line.substring(0, eq).trim()] = value;
    }
    return values;
  }

  static String _get(String key) {
    final defined = _defines[key] ?? '';
    return defined.isNotEmpty ? defined : (_file[key] ?? '').trim();
  }

  /// `test` or `production`.
  static String get appEnv {
    final value = _get('APP_ENV');
    return value.isEmpty ? 'test' : value;
  }

  /// Backend root without `/api/`, e.g. `https://api.rfeej.com`.
  static String get apiBaseUrl => _get('API_BASE_URL');

  /// Google Maps key. Android reads it at build time (Gradle), iOS receives
  /// it at runtime from [MapsAvailability]. Empty → maps show their fallback.
  static String get mapsApiKey => _get('MAPS_API_KEY');

  static bool get isTest => appEnv != 'production';

  /// Required keys that are empty. [main] shows [MissingEnvApp] instead of
  /// the app.
  static List<String> get missing => [if (apiBaseUrl.isEmpty) 'API_BASE_URL'];
}
