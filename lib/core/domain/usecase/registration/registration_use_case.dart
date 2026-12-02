import 'package:rafeg/core/data/repo/registration/registration_repo.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/server/result.dart';

class RegistrationUseCase {
  final RegistrationRepo _repo;

  RegistrationUseCase(this._repo);

  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories() =>
      _repo.serviceProviderCategories();

  Future<ApiResult<AuthResponse>> register(
    BusinessRegistrationRequest request,
  ) => _repo.register(request);

  /// The owner's request: status, rejection reason, data.
  Future<ApiResult<dynamic>> myRegistration() => _repo.myRegistration();

  /// Edit and send again (rejected or pending); the status returns to
  /// `PendingReview`.
  Future<ApiResult<dynamic>> resubmit(ResubmitRegistrationRequest request) =>
      _repo.resubmit(request);
}
