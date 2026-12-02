import 'package:rafeg/core/data/datasource/registration/registration_data_source.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';

abstract class RegistrationRepo {
  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories();

  Future<ApiResult<AuthResponse>> register(BusinessRegistrationRequest request);

  Future<ApiResult<dynamic>> myRegistration();

  Future<ApiResult<dynamic>> resubmit(ResubmitRegistrationRequest request);
}

class RegistrationRepoImpl implements RegistrationRepo {
  final RegistrationDataSource _dataSource;

  RegistrationRepoImpl(this._dataSource);

  @override
  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories() =>
      _dataSource.serviceProviderCategories();

  /// The registration signs the owner in: its tokens are saved like a login.
  @override
  Future<ApiResult<AuthResponse>> register(
    BusinessRegistrationRequest request,
  ) async {
    final result = await _dataSource.register(request);
    final auth = result.data;
    if (result.isSuccess && auth?.accessToken?.isNotEmpty == true) {
      await HelperAuth.saveSession(auth!);
    }
    return result;
  }

  @override
  Future<ApiResult<dynamic>> myRegistration() => _dataSource.myRegistration();

  @override
  Future<ApiResult<dynamic>> resubmit(ResubmitRegistrationRequest request) =>
      _dataSource.resubmit(request);
}
