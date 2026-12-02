import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/profile`, `business/branches/*` and `business/closures/*`
/// (guide section 10), plus `public/areas` for the branch address.
///
/// Swagger documents no response shape for these. Until real samples arrive
/// (from the debug log), the reads return the envelope's raw `data` and
/// nothing parses it.
/// TODO: models for the profile, branch list/details, the created branch and
/// the closures, from real samples.
abstract class BranchesDataSource {
  Future<ApiResult<List<Governorate>>> areas();

  Future<ApiResult<dynamic>> profile();

  Future<ApiResult<dynamic>> updateProfile(BusinessProfileRequest request);

  Future<ApiResult<dynamic>> branches();

  Future<ApiResult<dynamic>> branch(int id);

  Future<ApiResult<dynamic>> createBranch(BranchRequest request);

  Future<ApiResult<dynamic>> updateBranch(int id, BranchRequest request);

  Future<ApiResult<dynamic>> deleteBranch(int id);

  Future<ApiResult<dynamic>> updateWorkingHours(
    int id,
    UpdateWorkingHoursRequest request,
  );

  Future<ApiResult<dynamic>> updateBranchStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> closures(ClosuresQuery query);

  Future<ApiResult<dynamic>> createClosure(BranchClosureRequest request);

  Future<ApiResult<dynamic>> deleteClosure(int id);
}

class BranchesDataSourceImpl implements BranchesDataSource {
  final DioClient _client;

  BranchesDataSourceImpl(this._client);

  /// The envelope's `data`, unparsed.
  static dynamic _data(dynamic json) => json is Map ? json['data'] : json;

  Future<ApiResult<dynamic>> _send(
    String method,
    String path,
    String label, {
    dynamic data,
    Map<String, dynamic>? query,
  }) {
    return _client.request<dynamic>(
      path: path,
      method: method,
      data: data,
      queryParameters: query,
      converter: _data,
      debugLogLabel: label,
    );
  }

  @override
  Future<ApiResult<List<Governorate>>> areas() {
    return _client.request<List<Governorate>>(
      path: ApiService.areas,
      method: 'GET',
      converter: Governorate.listFromJson,
      debugLogLabel: ApiService.areas,
    );
  }

  @override
  Future<ApiResult<dynamic>> profile() =>
      _send('GET', ApiService.businessProfile, ApiService.businessProfile);

  @override
  Future<ApiResult<dynamic>> updateProfile(BusinessProfileRequest request) =>
      _client.request<dynamic>(
        path: ApiService.businessProfile,
        method: 'PUT',
        data: request.toForm(),
        isMultipart: true,
        converter: _data,
        debugLogLabel: ApiService.businessProfile,
      );

  @override
  Future<ApiResult<dynamic>> branches() =>
      _send('GET', ApiService.branches, ApiService.branches);

  @override
  Future<ApiResult<dynamic>> branch(int id) => _send(
    'GET',
    ApiService.path(ApiService.branchDetails, {'id': id}),
    ApiService.branchDetails,
  );

  @override
  Future<ApiResult<dynamic>> createBranch(BranchRequest request) => _send(
    'POST',
    ApiService.branches,
    ApiService.branches,
    data: request.toJson(),
  );

  @override
  Future<ApiResult<dynamic>> updateBranch(int id, BranchRequest request) =>
      _send(
        'PUT',
        ApiService.path(ApiService.branchDetails, {'id': id}),
        ApiService.branchDetails,
        data: request.toJson(),
      );

  @override
  Future<ApiResult<dynamic>> deleteBranch(int id) => _send(
    'DELETE',
    ApiService.path(ApiService.branchDetails, {'id': id}),
    ApiService.branchDetails,
  );

  @override
  Future<ApiResult<dynamic>> updateWorkingHours(
    int id,
    UpdateWorkingHoursRequest request,
  ) => _send(
    'PUT',
    ApiService.path(ApiService.branchWorkingHours, {'id': id}),
    ApiService.branchWorkingHours,
    data: request.toJson(),
  );

  @override
  Future<ApiResult<dynamic>> updateBranchStatus(int id, bool isActive) => _send(
    'PATCH',
    ApiService.path(ApiService.branchStatus, {'id': id}),
    ApiService.branchStatus,
    data: {'isActive': isActive},
  );

  @override
  Future<ApiResult<dynamic>> closures(ClosuresQuery query) => _send(
    'GET',
    ApiService.closures,
    ApiService.closures,
    query: query.toQuery(),
  );

  @override
  Future<ApiResult<dynamic>> createClosure(BranchClosureRequest request) =>
      _send(
        'POST',
        ApiService.closures,
        ApiService.closures,
        data: request.toJson(),
      );

  @override
  Future<ApiResult<dynamic>> deleteClosure(int id) => _send(
    'DELETE',
    ApiService.path(ApiService.closureDetails, {'id': id}),
    ApiService.closureDetails,
  );
}
