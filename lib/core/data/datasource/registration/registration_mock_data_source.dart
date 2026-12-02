import 'package:rafeg/core/data/datasource/registration/registration_data_source.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/server/result.dart';

/// Offline stand-in for [RegistrationDataSourceImpl], used while
/// `useMockData` is on. The categories are a copy of the test server's.
class RegistrationMockDataSource implements RegistrationDataSource {
  static const Duration _delay = Duration(milliseconds: 800);

  static const _categories = [
    PlatformCategory(id: 19, nameAr: 'صالون نسائي', nameEn: 'Ladies Salon'),
    PlatformCategory(id: 20, nameAr: 'حلاقة رجالية', nameEn: "Men's Barber"),
    PlatformCategory(id: 21, nameAr: 'سبا ومساج', nameEn: 'Spa & Massage'),
    PlatformCategory(id: 22, nameAr: 'تنظيف منازل', nameEn: 'Home Cleaning'),
    PlatformCategory(id: 23, nameAr: 'غسيل سيارات', nameEn: 'Car Wash'),
    PlatformCategory(
      id: 24,
      nameAr: 'صيانة منزلية',
      nameEn: 'Home Maintenance',
    ),
  ];

  @override
  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories() async {
    await Future.delayed(_delay);
    return ApiResult.success(_categories);
  }

  @override
  Future<ApiResult<AuthResponse>> register(
    BusinessRegistrationRequest request,
  ) async {
    await Future.delayed(_delay);
    if (request.otpCode != '1234') {
      return ApiResult.failed(message: 'رمز التحقق غير صحيح', statusCode: 400);
    }
    return ApiResult.success(
      AuthResponse.fromJson({
        'accessToken': 'mock-access-token',
        'refreshToken': 'mock-refresh-token',
        'mustChangePassword': false,
      }),
    );
  }

  @override
  Future<ApiResult<dynamic>> myRegistration() async {
    await Future.delayed(_delay);
    return ApiResult.success({'status': 'PendingReview'});
  }

  @override
  Future<ApiResult<dynamic>> resubmit(
    ResubmitRegistrationRequest request,
  ) async {
    await Future.delayed(_delay);
    return ApiResult.success({'status': 'PendingReview'});
  }
}
