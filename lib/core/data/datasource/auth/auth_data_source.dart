import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/auth/me_response.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

abstract class AuthDataSource {
  Future<ApiResult<AuthResponse>> login(LoginRequest request);

  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request);

  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request);

  Future<ApiResult<dynamic>> changePassword(ChangePasswordRequest request);

  Future<ApiResult<dynamic>> logout(String refreshToken);

  /// Renews the tokens now (`auth/refresh`); true when renewed.
  Future<bool> renewSession();

  /// The signed-in user's data, business status and permissions (`auth/me`).
  Future<ApiResult<MeResponse>> me();
}

class AuthDataSourceImpl implements AuthDataSource {
  final DioClient _client;

  AuthDataSourceImpl(this._client);

  @override
  Future<ApiResult<AuthResponse>> login(LoginRequest request) {
    return _client.request<AuthResponse>(
      path: ApiService.login,
      method: 'POST',
      data: request.toJson(),
      converter: (json) => AuthResponse.fromJson(json),
      debugLogLabel: ApiService.login,
    );
  }

  @override
  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request) {
    return _client.request<dynamic>(
      path: ApiService.sendOtp,
      method: 'POST',
      data: request.toJson(),
      debugLogLabel: ApiService.sendOtp,
    );
  }

  @override
  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request) {
    return _client.request<dynamic>(
      path: ApiService.resetPassword,
      method: 'POST',
      data: request.toJson(),
      debugLogLabel: ApiService.resetPassword,
    );
  }

  @override
  Future<ApiResult<dynamic>> changePassword(ChangePasswordRequest request) {
    return _client.request<dynamic>(
      path: ApiService.changePassword,
      method: 'POST',
      data: request.toJson(),
      debugLogLabel: ApiService.changePassword,
    );
  }

  @override
  Future<ApiResult<dynamic>> logout(String refreshToken) {
    return _client.request<dynamic>(
      path: ApiService.logout,
      method: 'POST',
      data: {'refreshToken': refreshToken},
      debugLogLabel: ApiService.logout,
    );
  }

  @override
  Future<bool> renewSession() => _client.renewSession();

  @override
  Future<ApiResult<MeResponse>> me() {
    return _client.request<MeResponse>(
      path: ApiService.me,
      method: 'GET',
      converter: (json) => MeResponse.fromJson(json),
      debugLogLabel: ApiService.me,
    );
  }
}
