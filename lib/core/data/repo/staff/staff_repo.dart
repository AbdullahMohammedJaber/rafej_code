import 'package:rafeg/core/data/datasource/staff/staff_data_source.dart';
import 'dart:io';

import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class StaffRepo {
  Future<ApiResult<dynamic>> roles();

  Future<ApiResult<dynamic>> members(StaffQuery query);

  Future<ApiResult<dynamic>> member(int id);

  Future<ApiResult<dynamic>> createMember(CreateStaffRequest request);

  Future<ApiResult<dynamic>> updateMember(int id, UpdateStaffRequest request);

  Future<ApiResult<dynamic>> removeMember(int id);

  Future<ApiResult<dynamic>> setMemberStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> providers(ServiceStaffQuery query);

  Future<ApiResult<dynamic>> provider(int id);

  Future<ApiResult<dynamic>> createProvider(ServiceStaffRequest request);

  Future<ApiResult<dynamic>> updateProvider(
    int id,
    ServiceStaffRequest request,
  );

  Future<ApiResult<dynamic>> deleteProvider(int id);

  Future<ApiResult<dynamic>> setProviderHours(
    int id,
    List<StaffWorkingHourItem> periods,
  );

  Future<ApiResult<dynamic>> setProviderStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> uploadProviderPhoto(int id, File file);

  Future<ApiResult<dynamic>> deleteProviderPhoto(int id);

  Future<ApiResult<dynamic>> timeOffs({
    int? serviceStaffId,
    bool includePast = false,
  });

  Future<ApiResult<dynamic>> createTimeOff(StaffTimeOffRequest request);

  Future<ApiResult<dynamic>> deleteTimeOff(int id);
}

class StaffRepoImpl implements StaffRepo {
  final StaffDataSource _source;

  StaffRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> roles() => _source.roles();

  @override
  Future<ApiResult<dynamic>> members(StaffQuery query) =>
      _source.members(query);

  @override
  Future<ApiResult<dynamic>> member(int id) => _source.member(id);

  @override
  Future<ApiResult<dynamic>> createMember(CreateStaffRequest request) =>
      _source.createMember(request);

  @override
  Future<ApiResult<dynamic>> updateMember(int id, UpdateStaffRequest request) =>
      _source.updateMember(id, request);

  @override
  Future<ApiResult<dynamic>> removeMember(int id) => _source.removeMember(id);

  @override
  Future<ApiResult<dynamic>> setMemberStatus(int id, bool isActive) =>
      _source.setMemberStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> providers(ServiceStaffQuery query) =>
      _source.providers(query);

  @override
  Future<ApiResult<dynamic>> provider(int id) => _source.provider(id);

  @override
  Future<ApiResult<dynamic>> createProvider(ServiceStaffRequest request) =>
      _source.createProvider(request);

  @override
  Future<ApiResult<dynamic>> updateProvider(
    int id,
    ServiceStaffRequest request,
  ) => _source.updateProvider(id, request);

  @override
  Future<ApiResult<dynamic>> deleteProvider(int id) =>
      _source.deleteProvider(id);

  @override
  Future<ApiResult<dynamic>> setProviderHours(
    int id,
    List<StaffWorkingHourItem> periods,
  ) => _source.setProviderHours(id, periods);

  @override
  Future<ApiResult<dynamic>> setProviderStatus(int id, bool isActive) =>
      _source.setProviderStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> uploadProviderPhoto(int id, File file) =>
      _source.uploadProviderPhoto(id, file);

  @override
  Future<ApiResult<dynamic>> deleteProviderPhoto(int id) =>
      _source.deleteProviderPhoto(id);

  @override
  Future<ApiResult<dynamic>> timeOffs({
    int? serviceStaffId,
    bool includePast = false,
  }) => _source.timeOffs(
    serviceStaffId: serviceStaffId,
    includePast: includePast,
  );

  @override
  Future<ApiResult<dynamic>> createTimeOff(StaffTimeOffRequest request) =>
      _source.createTimeOff(request);

  @override
  Future<ApiResult<dynamic>> deleteTimeOff(int id) => _source.deleteTimeOff(id);
}
