import 'dart:io';

import 'package:rafeg/core/data/response/paged_response.dart';

/// Query of `GET notifications` (Swagger: `UnreadOnly` + the paged list
/// fields).
class NotificationsQuery {
  final PageQuery page;
  final bool unreadOnly;

  const NotificationsQuery({
    this.page = const PageQuery(),
    this.unreadOnly = false,
  });

  NotificationsQuery next() =>
      NotificationsQuery(page: page.next(), unreadOnly: unreadOnly);

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (unreadOnly) 'unreadOnly': true,
  };
}

/// Swagger `DevicePlatform` (sent as a string).
enum DevicePlatform {
  android('Android'),
  ios('iOS');

  final String value;

  const DevicePlatform(this.value);

  static DevicePlatform get current =>
      Platform.isIOS ? DevicePlatform.ios : DevicePlatform.android;
}

/// Swagger `RegisterDeviceRequest`: the Firebase token (1–500 chars).
class RegisterDeviceRequest {
  final String token;
  final DevicePlatform platform;

  RegisterDeviceRequest({required this.token, DevicePlatform? platform})
    : platform = platform ?? DevicePlatform.current;

  Map<String, dynamic> toJson() => {'token': token, 'platform': platform.value};
}

/// Swagger `PreferenceChange`: one event on one channel. [channel] is the
/// backend's `NotificationChannel` string as `preferences` returned it
/// (`InApp`, `Push`, `WhatsApp`).
class PreferenceChange {
  final String eventType;
  final String channel;
  final bool isEnabled;

  const PreferenceChange({
    required this.eventType,
    required this.channel,
    required this.isEnabled,
  });

  Map<String, dynamic> toJson() => {
    'eventType': eventType,
    'channel': channel,
    'isEnabled': isEnabled,
  };
}

/// Swagger `UpdatePreferencesRequest`: at least one change.
class UpdatePreferencesRequest {
  final List<PreferenceChange> items;

  const UpdatePreferencesRequest(this.items)
    : assert(items.length > 0, 'At least one change');

  Map<String, dynamic> toJson() => {
    'items': [for (final item in items) item.toJson()],
  };
}
