import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

abstract class RegistrationDataSource {
  /// Active categories for service providers, in their display order.
  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories();

  /// Returns the session (`data.auth`): the owner is signed in at once.
  Future<ApiResult<AuthResponse>> register(BusinessRegistrationRequest request);

  /// `GET business/registration`: the owner's request, its status and data
  /// (raw `data`; read with `RegistrationInfo.fromJson`, keys unconfirmed).
  Future<ApiResult<dynamic>> myRegistration();

  /// `PUT business/registration`: edit and send again.
  Future<ApiResult<dynamic>> resubmit(ResubmitRegistrationRequest request);
}

class RegistrationDataSourceImpl implements RegistrationDataSource {
  final DioClient _client;

  RegistrationDataSourceImpl(this._client);

  @override
  Future<ApiResult<List<PlatformCategory>>> serviceProviderCategories() {
    return _client.request<List<PlatformCategory>>(
      path: ApiService.platformCategories,
      method: 'GET',
      queryParameters: {
        'businessType': BusinessRegistrationRequest.businessType,
      },
      converter: PlatformCategory.listFromJson,
      debugLogLabel: ApiService.platformCategories,
    );
  }

  @override
  Future<ApiResult<AuthResponse>> register(
    BusinessRegistrationRequest request,
  ) {
    return _client.request<AuthResponse>(
      path: ApiService.businessRegistration,
      method: 'POST',
      data: request.toForm(),
      isMultipart: true,
      // TODO: the guide says the response "has auth"; confirm it carries the
      // same keys as the login response with a real sample.
      converter: (json) {
        final data = json is Map ? json['data'] : null;
        final auth = data is Map ? data['auth'] : null;
        return AuthResponse.fromJson(
          auth is Map<String, dynamic> ? auth : const {},
        );
      },
      debugLogLabel: ApiService.businessRegistration,
    );
  }

  @override
  Future<ApiResult<dynamic>> myRegistration() =>
      RawApi(_client).send('GET', ApiService.myRegistration);

  @override
  Future<ApiResult<dynamic>> resubmit(ResubmitRegistrationRequest request) =>
      RawApi(_client).send(
        'PUT',
        ApiService.myRegistration,
        data: request.toForm(),
        isMultipart: true,
      );
}
