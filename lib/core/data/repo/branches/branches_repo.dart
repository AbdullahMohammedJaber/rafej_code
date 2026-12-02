import 'package:rafeg/core/data/datasource/branches/branches_data_source.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/core/server/result.dart';

abstract class BranchesRepo {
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

class BranchesRepoImpl implements BranchesRepo {
  final BranchesDataSource _dataSource;

  BranchesRepoImpl(this._dataSource);

  @override
  Future<ApiResult<List<Governorate>>> areas() => _dataSource.areas();

  @override
  Future<ApiResult<dynamic>> profile() => _dataSource.profile();

  @override
  Future<ApiResult<dynamic>> updateProfile(BusinessProfileRequest request) =>
      _dataSource.updateProfile(request);

  @override
  Future<ApiResult<dynamic>> branches() => _dataSource.branches();

  @override
  Future<ApiResult<dynamic>> branch(int id) => _dataSource.branch(id);

  @override
  Future<ApiResult<dynamic>> createBranch(BranchRequest request) =>
      _dataSource.createBranch(request);

  @override
  Future<ApiResult<dynamic>> updateBranch(int id, BranchRequest request) =>
      _dataSource.updateBranch(id, request);

  @override
  Future<ApiResult<dynamic>> deleteBranch(int id) =>
      _dataSource.deleteBranch(id);

  @override
  Future<ApiResult<dynamic>> updateWorkingHours(
    int id,
    UpdateWorkingHoursRequest request,
  ) => _dataSource.updateWorkingHours(id, request);

  @override
  Future<ApiResult<dynamic>> updateBranchStatus(int id, bool isActive) =>
      _dataSource.updateBranchStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> closures(ClosuresQuery query) =>
      _dataSource.closures(query);

  @override
  Future<ApiResult<dynamic>> createClosure(BranchClosureRequest request) =>
      _dataSource.createClosure(request);

  @override
  Future<ApiResult<dynamic>> deleteClosure(int id) =>
      _dataSource.deleteClosure(id);
}
