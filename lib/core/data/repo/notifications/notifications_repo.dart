import 'package:rafeg/core/data/datasource/notifications/notifications_data_source.dart';
import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/data/response/notifications/notification_preference.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/result.dart';

abstract class NotificationsRepo {
  Future<ApiResult<PagedResponse<AppNotification>>> list(
    NotificationsQuery query,
  );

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

class NotificationsRepoImpl implements NotificationsRepo {
  final NotificationsDataSource _dataSource;

  NotificationsRepoImpl(this._dataSource);

  @override
  Future<ApiResult<PagedResponse<AppNotification>>> list(
    NotificationsQuery query,
  ) => _dataSource.list(query);

  @override
  Future<ApiResult<int>> unreadCount() => _dataSource.unreadCount();

  @override
  Future<ApiResult<dynamic>> markRead(int id) => _dataSource.markRead(id);

  @override
  Future<ApiResult<dynamic>> markAllRead() => _dataSource.markAllRead();

  @override
  Future<ApiResult<dynamic>> registerDevice(RegisterDeviceRequest request) =>
      _dataSource.registerDevice(request);

  @override
  Future<ApiResult<dynamic>> unregisterDevice(String token) =>
      _dataSource.unregisterDevice(token);

  @override
  Future<ApiResult<List<NotificationPreference>>> preferences() =>
      _dataSource.preferences();

  @override
  Future<ApiResult<dynamic>> updatePreferences(
    UpdatePreferencesRequest request,
  ) => _dataSource.updatePreferences(request);
}
