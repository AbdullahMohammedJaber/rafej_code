class StorageKeys {
  static const String isLoggedIn = 'is_logged_in';
  static const String userData = 'user_data';
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';

  /// The Firebase token last registered with `notifications/devices`, so
  /// logout can unregister it even after an app restart.
  static const String pushToken = 'push_token';

  /// The optional update the user answered "later" to:
  /// `{version, at}` (milliseconds since epoch), read by `AppUpdate`.
  static const String updateSnooze = 'app_update_snooze';
}
