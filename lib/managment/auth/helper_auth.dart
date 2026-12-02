import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/auth/me_response.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/util/storge/storge.dart';
import 'package:rafeg/util/storge/storge_key.dart';
import 'package:rafeg/util/storge/token_storage.dart';

/// Session persistence for the signed-in user. The tokens live in secure
/// storage ([TokenStorage]); the non-secret session data in [AppStorage].
class HelperAuth {
  HelperAuth._();

  static bool get isLoggedIn =>
      AppStorage.read<bool>(StorageKeys.isLoggedIn) ?? false;

  static String? get accessToken => TokenStorage.accessToken;

  static String? get refreshToken => TokenStorage.refreshToken;

  /// Login `data` without its tokens (they stay in secure storage only).
  static Map<String, dynamic>? get userData {
    final data = AppStorage.read(StorageKeys.userData);
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  /// The last login response (without tokens), rebuilt from storage.
  static AuthResponse? get currentUser {
    final data = userData;
    return data == null ? null : AuthResponse.fromJson(data);
  }

  /// True until a required first-login password change is done, also after
  /// the app is closed and reopened in between.
  static bool get mustChangePassword =>
      currentUser?.mustChangePassword ?? false;

  /// The last `auth/me` response: data, business status and permissions.
  /// Memory only, never persisted; null until it loads (or offline).
  static MeResponse? me;

  /// The account's roles: from `auth/me` when loaded, else from the last
  /// login (or a refresh that carried them).
  static List<String> get roles {
    final fromMe = me?.roles ?? const [];
    return fromMe.isNotEmpty ? fromMe : (currentUser?.roles ?? const []);
  }

  /// Whether the user has [permission] (`BusinessPermission.*`), for any
  /// user (owner, employee…): it's only the `permissions` list of
  /// `auth/me`. False while `me` isn't loaded, since permissions are never
  /// persisted.
  static bool can(String permission) => me?.hasPermission(permission) ?? false;

  /// Keeps [me] in memory and the stored session flags in step with it.
  static Future<void> setMe(MeResponse value) async {
    me = value;
    await AppStorage.write(StorageKeys.userData, {
      ...?userData,
      'mustChangePassword': value.mustChangePassword,
      if (value.roles.isNotEmpty) 'roles': value.roles,
      if (value.fullName != null) 'fullName': value.fullName,
    });
  }

  static Future<void> saveSession(AuthResponse auth) async {
    await TokenStorage.save(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
    );
    await AppStorage.write(StorageKeys.userData, _withoutTokens(auth.raw));
    await AppStorage.write(StorageKeys.isLoggedIn, true);
  }

  /// Stores the tokens returned by `auth/refresh`. Each refresh rotates the
  /// refresh token and reusing an old one makes the backend sign the user
  /// out of every device, so the new one is stored right away.
  static Future<void> updateTokens(AuthResponse auth) async {
    await TokenStorage.save(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
    );
    // Keep the session data in step with the backend: roles and the
    // password flag can change between logins.
    final update = {
      for (final key in const ['mustChangePassword', 'roles', 'fullName'])
        if (auth.raw.containsKey(key)) key: auth.raw[key],
    };
    if (update.isNotEmpty) {
      await AppStorage.write(StorageKeys.userData, {...?userData, ...update});
    }
  }

  /// Called once `auth/change-password` succeeded.
  static Future<void> markPasswordChanged() => _setMustChangePassword(false);

  static Future<void> _setMustChangePassword(bool value) async {
    await AppStorage.write(StorageKeys.userData, {
      ...?userData,
      'mustChangePassword': value,
    });
  }

  static Map<String, dynamic> _withoutTokens(Map<String, dynamic> data) =>
      Map.of(data)
        ..remove('accessToken')
        ..remove('refreshToken');

  /// Session-bound work to stop on any sign-out (also an expired session),
  /// e.g. the driver's location sending. Set by that work when it starts.
  static void Function()? onLogout;

  static Future<void> logout() async {
    onLogout?.call();
    // Any sign-out (also an expired session, when `devices/unregister` can't
    // be called any more): drop this device's Firebase token so the next
    // account on it never gets this one's notifications.
    await PushNotifications.forget();
    me = null;
    await TokenStorage.clear();
    await AppStorage.remove(StorageKeys.isLoggedIn);
    await AppStorage.remove(StorageKeys.userData);
    // Left by the removed role picker.
    await AppStorage.remove('user_role');
  }
}
