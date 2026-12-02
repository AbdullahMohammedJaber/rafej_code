import 'package:rafeg/core/data/repo/branches/branches_repo.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/core/server/result.dart';

/// Guide section 10: the business profile, branches, working hours and
/// temporary closures. Gate every action by its permission (see
/// [ApiService] docs) with `HelperAuth.can`.
class BranchesUseCase {
  final BranchesRepo _repo;

  BranchesUseCase(this._repo);

  Future<ApiResult<List<Governorate>>> areas() => _repo.areas();

  Future<ApiResult<dynamic>> profile() => _repo.profile();

  /// `EditProfile` (Form). The type, licence and documents can't change here.
  Future<ApiResult<dynamic>> updateProfile(BusinessProfileRequest request) =>
      _repo.updateProfile(request);

  Future<ApiResult<dynamic>> branches() => _repo.branches();

  Future<ApiResult<dynamic>> branch(int id) => _repo.branch(id);

  Future<ApiResult<dynamic>> createBranch(BranchRequest request) =>
      _repo.createBranch(request);

  Future<ApiResult<dynamic>> updateBranch(int id, BranchRequest request) =>
      _repo.updateBranch(id, request);

  Future<ApiResult<dynamic>> deleteBranch(int id) => _repo.deleteBranch(id);

  Future<ApiResult<dynamic>> updateWorkingHours(
    int id,
    UpdateWorkingHoursRequest request,
  ) => _repo.updateWorkingHours(id, request);

  Future<ApiResult<dynamic>> updateBranchStatus(int id, bool isActive) =>
      _repo.updateBranchStatus(id, isActive);

  Future<ApiResult<dynamic>> closures([
    ClosuresQuery query = const ClosuresQuery(),
  ]) => _repo.closures(query);

  Future<ApiResult<dynamic>> createClosure(BranchClosureRequest request) =>
      _repo.createClosure(request);

  Future<ApiResult<dynamic>> deleteClosure(int id) => _repo.deleteClosure(id);
}
