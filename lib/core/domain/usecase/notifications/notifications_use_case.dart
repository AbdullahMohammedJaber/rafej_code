import 'package:rafeg/core/data/repo/notifications/notifications_repo.dart';
import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/data/response/notifications/notification_preference.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/result.dart';

class NotificationsUseCase {
  final NotificationsRepo _repo;

  NotificationsUseCase(this._repo);

  Future<ApiResult<PagedResponse<AppNotification>>> list([
    NotificationsQuery query = const NotificationsQuery(),
  ]) => _repo.list(query);

  Future<ApiResult<int>> unreadCount() => _repo.unreadCount();

  Future<ApiResult<dynamic>> markRead(int id) => _repo.markRead(id);

  Future<ApiResult<dynamic>> markAllRead() => _repo.markAllRead();

  /// Called by `PushNotifications.register` with the Firebase token (on
  /// reaching a session screen and whenever Firebase renews the token).
  Future<ApiResult<dynamic>> registerDevice(RegisterDeviceRequest request) =>
      _repo.registerDevice(request);

  /// Called by `PushNotifications.unregister` before `auth/logout` (Swagger:
  /// the front end calls it before signing out).
  Future<ApiResult<dynamic>> unregisterDevice(String token) =>
      _repo.unregisterDevice(token);

  Future<ApiResult<List<NotificationPreference>>> preferences() =>
      _repo.preferences();

  Future<ApiResult<dynamic>> updatePreferences(
    UpdatePreferencesRequest request,
  ) => _repo.updatePreferences(request);
}
