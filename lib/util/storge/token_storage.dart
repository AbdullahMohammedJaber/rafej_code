import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rafeg/util/storge/storge.dart';
import 'package:rafeg/util/storge/storge_key.dart';

/// The session tokens, kept in secure storage (Keychain / Android Keystore)
/// as the backend guide requires, never in plain storage.
///
/// Secure storage is async, so the tokens are loaded once by [init] (in
/// `main`) and served from memory; every change updates memory first, then
/// the secure store, so a rotated refresh token is used right away.
class TokenStorage {
  TokenStorage._();

  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  static String? _accessToken;
  static String? _refreshToken;

  static String? get accessToken => _accessToken;

  static String? get refreshToken => _refreshToken;

  static Future<void> init() async {
    // Tokens saved by older builds in plain storage move to secure storage.
    final legacyAccess = AppStorage.read<String>(StorageKeys.accessToken);
    final legacyRefresh = AppStorage.read<String>(StorageKeys.refreshToken);
    if (legacyAccess != null || legacyRefresh != null) {
      await save(accessToken: legacyAccess, refreshToken: legacyRefresh);
      await AppStorage.remove(StorageKeys.accessToken);
      await AppStorage.remove(StorageKeys.refreshToken);
      // Older builds also kept a copy of the tokens inside the login data.
      final data = AppStorage.read(StorageKeys.userData);
      if (data is Map) {
        await AppStorage.write(
          StorageKeys.userData,
          Map<String, dynamic>.from(data)
            ..remove('token')
            ..remove('accessToken')
            ..remove('refreshToken'),
        );
      }
      return;
    }

    // The iOS Keychain survives an uninstall: a fresh install (no session
    // in plain storage) must not pick up the previous install's tokens.
    final loggedIn = AppStorage.read<bool>(StorageKeys.isLoggedIn) ?? false;
    if (!loggedIn) {
      await clear();
      return;
    }

    _accessToken = await _secure.read(key: StorageKeys.accessToken);
    _refreshToken = await _secure.read(key: StorageKeys.refreshToken);
  }

  /// Null values are left unchanged.
  static Future<void> save({String? accessToken, String? refreshToken}) async {
    if (accessToken != null) _accessToken = accessToken;
    if (refreshToken != null) _refreshToken = refreshToken;
    if (accessToken != null) {
      await _secure.write(key: StorageKeys.accessToken, value: accessToken);
    }
    if (refreshToken != null) {
      await _secure.write(key: StorageKeys.refreshToken, value: refreshToken);
    }
  }

  static Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    await _secure.delete(key: StorageKeys.accessToken);
    await _secure.delete(key: StorageKeys.refreshToken);
  }
}
