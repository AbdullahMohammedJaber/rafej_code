import 'package:rafeg/core/data/datasource/auth/auth_data_source.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/auth/me_response.dart';
import 'package:rafeg/core/server/result.dart';

/// Offline stand-in for [AuthDataSourceImpl], used while [useMockData] is on.
///
/// Any phone + password signs in. Reset codes: [otpCode] succeeds, any other
/// code fails, so both the success and the error states can be shown.
class AuthMockDataSource implements AuthDataSource {
  static const String otpCode = '123456';

  /// Simulated network latency, so loaders are visible.
  static const Duration _delay = Duration(milliseconds: 800);

  /// Same keys as the real login response. Set `mustChangePassword` to true
  /// to try the first-login password change.
  static const Map<String, dynamic> _user = {
    'accessToken': 'mock-access-token',
    'refreshToken': 'mock-refresh-token',
    'fullName': 'مستخدم تجريبي',
    'roles': ['BusinessMember'],
    'mustChangePassword': false,
  };

  @override
  Future<ApiResult<AuthResponse>> login(LoginRequest request) async {
    await Future.delayed(_delay);
    return ApiResult.success(AuthResponse.fromJson(_user));
  }

  @override
  Future<ApiResult<dynamic>> sendOtp(SendOtpRequest request) async {
    await Future.delayed(_delay);
    // Like the test server: the wait before a resend, and the code itself.
    return ApiResult.success({
      'success': true,
      'data': {
        'expiresInSeconds': 300,
        'resendAfterSeconds': 60,
        'devCode': otpCode,
      },
    });
  }

  @override
  Future<ApiResult<dynamic>> resetPassword(ResetPasswordRequest request) async {
    await Future.delayed(_delay);
    if (request.code != otpCode) {
      return ApiResult.failed(message: 'رمز التحقق غير صحيح', statusCode: 400);
    }
    return ApiResult.success(null);
  }

  @override
  Future<ApiResult<dynamic>> changePassword(
    ChangePasswordRequest request,
  ) async {
    await Future.delayed(_delay);
    return ApiResult.success(null);
  }

  @override
  Future<ApiResult<dynamic>> logout(String refreshToken) async {
    return ApiResult.success(null);
  }

  @override
  Future<bool> renewSession() async => true;

  @override
  Future<ApiResult<MeResponse>> me() async => ApiResult.success(
    MeResponse.fromJson({
      ..._user,
      'staffRole': 'Owner',
      'business': {
        'id': 1,
        'nameAr': 'صالون تجريبي',
        'nameEn': 'Demo Salon',
        'businessType': 'ServiceProvider',
        'status': 'Approved',
      },
      'permissions': <String>[],
    }),
  );
}
