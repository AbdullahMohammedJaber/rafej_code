import 'package:rafeg/core/data/datasource/auth/auth_data_source.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/auth/me_response.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';

abstract class AuthRepo {
  Future<ApiResult<AuthResponse>> login(LoginRequest request);

  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request);

  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request);

  Future<ApiResult<dynamic>> changePassword(ChangePasswordRequest request);

  Future<void> logout();

  Future<ApiResult<MeResponse>> me();
}

/// Persists the session whenever the backend signs the user in.
class AuthRepoImpl implements AuthRepo {
  final AuthDataSource _dataSource;

  AuthRepoImpl(this._dataSource);

  /// After a successful login `auth/me` is loaded before returning, so the
  /// interface and the business status are known when the app routes. `me`
  /// is required: if it fails (no internet, timeout, server error) the
  /// session is cleared and its failure is returned, so the user stays on
  /// the login page with the message (user's decision).
  @override
  Future<ApiResult<AuthResponse>> login(LoginRequest request) async {
    final result = await _dataSource.login(request);
    final auth = result.data;
    if (result.isSuccess && auth?.accessToken?.isNotEmpty == true) {
      await HelperAuth.saveSession(auth!);
      final meResult = await me();
      if (!meResult.isSuccess || HelperAuth.me == null) {
        await HelperAuth.logout();
        return meResult.isNoInternet
            ? ApiResult.noInternet()
            : ApiResult.failed(
              message: meResult.message,
              statusCode: meResult.statusCode,
            );
      }
    }
    return result;
  }

  @override
  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request) =>
      _dataSource.sendOtp(request);

  @override
  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request) =>
      _dataSource.resetPassword(request);

  /// A password change invalidates the current token at once, and after a
  /// required first-login change the new token must drop
  /// `mustChangePassword`: so the tokens are renewed right away (which
  /// reloads `auth/me` through `DioClient.onSessionRenewed`). If the backend
  /// refuses the refresh, `DioClient` ends the session (login page).
  @override
  Future<ApiResult<dynamic>> changePassword(
    ChangePasswordRequest request,
  ) async {
    final result = await _dataSource.changePassword(request);
    if (result.isSuccess) {
      await HelperAuth.markPasswordChanged();
      await _dataSource.renewSession();
    }
    return result;
  }

  /// Unregisters this device from push, then revokes the refresh token on the
  /// backend (guide: `devices/unregister` before `auth/logout`, while the
  /// access token still works). Both are best effort: the local session is
  /// cleared even if they fail, e.g. offline.
  @override
  Future<void> logout() async {
    await PushNotifications.unregister();
    final refreshToken = HelperAuth.refreshToken;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _dataSource.logout(refreshToken);
    }
    await HelperAuth.logout();
  }

  /// Loads `auth/me` and keeps it in memory ([HelperAuth.me]).
  @override
  Future<ApiResult<MeResponse>> me() async {
    final result = await _dataSource.me();
    final data = result.data;
    if (result.isSuccess && data != null && HelperAuth.isLoggedIn) {
      await HelperAuth.setMe(data);
    }
    return result;
  }
}
