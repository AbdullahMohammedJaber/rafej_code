import 'package:rafeg/core/data/repo/staff/staff_repo.dart';
import 'dart:io';

import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Team accounts (`ManageStaff`, guide section 10: app logins) and service
/// providers (guide section 11: names and photos customers see, not logins).
/// Providers: reads `BusinessMember`; add, edit, hours, status, delete and
/// photo `ManageCatalog`; time off `ManageBookings`. Stopping, deleting and
/// time off are refused (409) while the person has bookings in the period.
class StaffUseCase {
  final StaffRepo _repo;

  StaffUseCase(this._repo);

  Future<ApiResult<dynamic>> roles() => _repo.roles();

  Future<ApiResult<dynamic>> members(StaffQuery query) => _repo.members(query);

  Future<ApiResult<dynamic>> member(int id) => _repo.member(id);

  Future<ApiResult<dynamic>> createMember(CreateStaffRequest request) =>
      _repo.createMember(request);

  Future<ApiResult<dynamic>> updateMember(int id, UpdateStaffRequest request) =>
      _repo.updateMember(id, request);

  Future<ApiResult<dynamic>> removeMember(int id) => _repo.removeMember(id);

  Future<ApiResult<dynamic>> setMemberStatus(int id, bool isActive) =>
      _repo.setMemberStatus(id, isActive);

  Future<ApiResult<dynamic>> providers(ServiceStaffQuery query) =>
      _repo.providers(query);

  Future<ApiResult<dynamic>> provider(int id) => _repo.provider(id);

  Future<ApiResult<dynamic>> createProvider(ServiceStaffRequest request) =>
      _repo.createProvider(request);

  Future<ApiResult<dynamic>> updateProvider(
    int id,
    ServiceStaffRequest request,
  ) => _repo.updateProvider(id, request);

  Future<ApiResult<dynamic>> deleteProvider(int id) => _repo.deleteProvider(id);

  Future<ApiResult<dynamic>> setProviderHours(
    int id,
    List<StaffWorkingHourItem> periods,
  ) => _repo.setProviderHours(id, periods);

  Future<ApiResult<dynamic>> setProviderStatus(int id, bool isActive) =>
      _repo.setProviderStatus(id, isActive);

  Future<ApiResult<dynamic>> uploadProviderPhoto(int id, File file) =>
      _repo.uploadProviderPhoto(id, file);

  Future<ApiResult<dynamic>> deleteProviderPhoto(int id) =>
      _repo.deleteProviderPhoto(id);

  Future<ApiResult<dynamic>> timeOffs({
    int? serviceStaffId,
    bool includePast = false,
  }) =>
      _repo.timeOffs(serviceStaffId: serviceStaffId, includePast: includePast);

  Future<ApiResult<dynamic>> createTimeOff(StaffTimeOffRequest request) =>
      _repo.createTimeOff(request);

  Future<ApiResult<dynamic>> deleteTimeOff(int id) => _repo.deleteTimeOff(id);
}
