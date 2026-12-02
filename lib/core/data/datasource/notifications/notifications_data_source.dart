import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/data/response/notifications/notification_preference.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `notifications/*` (Swagger tag `Notifications`), for every signed-in user.
/// The list, unread count and preferences are parsed from real samples; the
/// other calls' `data` isn't used (only their message).
abstract class NotificationsDataSource {
  Future<ApiResult<PagedResponse<AppNotification>>> list(
    NotificationsQuery query,
  );

  /// `data` is the bare number.
  Future<ApiResult<int>> unreadCount();

  Future<ApiResult<dynamic>> markRead(int id);

  Future<ApiResult<dynamic>> markAllRead();

  Future<ApiResult<dynamic>> registerDevice(RegisterDeviceRequest request);

  Future<ApiResult<dynamic>> unregisterDevice(String token);

  Future<ApiResult<List<NotificationPreference>>> preferences();

  Future<ApiResult<dynamic>> updatePreferences(
    UpdatePreferencesRequest request,
  );
}

class NotificationsDataSourceImpl implements NotificationsDataSource {
  final DioClient _client;

  NotificationsDataSourceImpl(this._client);

  @override
  Future<ApiResult<PagedResponse<AppNotification>>> list(
    NotificationsQuery query,
  ) {
    return _client.request<PagedResponse<AppNotification>>(
      path: ApiService.notifications,
      method: 'GET',
      queryParameters: query.toQuery(),
      converter:
          (json) => PagedResponse.fromJson(
            json is Map<String, dynamic> ? json : const {},
            AppNotification.fromJson,
          ),
      debugLogLabel: ApiService.notifications,
    );
  }

  @override
  Future<ApiResult<int>> unreadCount() {
    return _client.request<int>(
      path: ApiService.notificationsUnreadCount,
      method: 'GET',
      converter: (json) {
        final data = json is Map ? json['data'] : json;
        return data is int ? data : int.tryParse('${data ?? ''}') ?? 0;
      },
      debugLogLabel: ApiService.notificationsUnreadCount,
    );
  }

  @override
  Future<ApiResult<dynamic>> markRead(int id) {
    return _client.request<dynamic>(
      path: ApiService.path(ApiService.notificationRead, {'id': id}),
      method: 'PATCH',
      debugLogLabel: ApiService.notificationRead,
    );
  }

  @override
  Future<ApiResult<dynamic>> markAllRead() {
    return _client.request<dynamic>(
      path: ApiService.notificationsReadAll,
      method: 'PATCH',
      debugLogLabel: ApiService.notificationsReadAll,
    );
  }

  @override
  Future<ApiResult<dynamic>> registerDevice(RegisterDeviceRequest request) {
    return _client.request<dynamic>(
      path: ApiService.notificationDevices,
      method: 'POST',
      data: request.toJson(),
      debugLogLabel: ApiService.notificationDevices,
    );
  }

  @override
  Future<ApiResult<dynamic>> unregisterDevice(String token) {
    return _client.request<dynamic>(
      path: ApiService.notificationDevicesUnregister,
      method: 'POST',
      data: {'token': token},
      debugLogLabel: ApiService.notificationDevicesUnregister,
    );
  }

  @override
  Future<ApiResult<List<NotificationPreference>>> preferences() {
    return _client.request<List<NotificationPreference>>(
      path: ApiService.notificationPreferences,
      method: 'GET',
      converter: NotificationPreference.listFromJson,
      debugLogLabel: ApiService.notificationPreferences,
    );
  }

  @override
  Future<ApiResult<dynamic>> updatePreferences(
    UpdatePreferencesRequest request,
  ) {
    return _client.request<dynamic>(
      path: ApiService.notificationPreferences,
      method: 'PUT',
      data: request.toJson(),
      debugLogLabel: ApiService.notificationPreferences,
    );
  }
}
