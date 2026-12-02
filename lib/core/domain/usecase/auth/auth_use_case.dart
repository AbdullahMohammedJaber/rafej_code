import 'package:rafeg/core/data/repo/auth/auth_repo.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/auth/me_response.dart';
import 'package:rafeg/core/server/result.dart';

class AuthUseCase {
  final AuthRepo _repo;

  AuthUseCase(this._repo);

  Future<ApiResult<AuthResponse>> login(LoginRequest request) =>
      _repo.login(request);

  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request) =>
      _repo.sendOtp(request);

  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request) =>
      _repo.resetPassword(request);

  Future<ApiResult<dynamic>> changePassword(ChangePasswordRequest request) =>
      _repo.changePassword(request);

  Future<void> logout() => _repo.logout();

  /// `auth/me`: the user's data, business status and permissions, kept in
  /// memory ([HelperAuth.me]).
  Future<ApiResult<MeResponse>> me() => _repo.me();
}
