import 'dart:io';

import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// The team accounts (`business/staff/*`) and the service providers
/// (`business/service-staff/*`, with their hours, photo and time off). No
/// response shape is documented: reads return the raw `data`.
/// TODO: models for every read, from real samples.
abstract class StaffDataSource {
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

class StaffDataSourceImpl implements StaffDataSource {
  final RawApi _api;

  const StaffDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> roles() => _api.send('GET', ApiService.staffRoles);

  @override
  Future<ApiResult<dynamic>> members(StaffQuery query) =>
      _api.send('GET', ApiService.staff, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> member(int id) =>
      _api.send('GET', ApiService.staffDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> createMember(CreateStaffRequest request) =>
      _api.send('POST', ApiService.staff, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> updateMember(int id, UpdateStaffRequest request) =>
      _api.send(
        'PUT',
        ApiService.staffDetails,
        params: {'id': id},
        data: request.toJson(),
      );

  @override
  Future<ApiResult<dynamic>> removeMember(int id) =>
      _api.send('DELETE', ApiService.staffDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> setMemberStatus(int id, bool isActive) =>
      _api.send(
        'PATCH',
        ApiService.staffStatus,
        params: {'id': id},
        data: {'isActive': isActive},
      );

  @override
  Future<ApiResult<dynamic>> providers(ServiceStaffQuery query) =>
      _api.send('GET', ApiService.serviceStaff, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> provider(int id) =>
      _api.send('GET', ApiService.serviceStaffDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> createProvider(ServiceStaffRequest request) =>
      _api.send('POST', ApiService.serviceStaff, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> updateProvider(
    int id,
    ServiceStaffRequest request,
  ) => _api.send(
    'PUT',
    ApiService.serviceStaffDetails,
    params: {'id': id},
    data: request.toJson(),
  );

  @override
  Future<ApiResult<dynamic>> deleteProvider(int id) =>
      _api.send('DELETE', ApiService.serviceStaffDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> setProviderHours(
    int id,
    List<StaffWorkingHourItem> periods,
  ) => _api.send(
    'PUT',
    ApiService.serviceStaffHours,
    params: {'id': id},
    data: {
      'periods': [for (final period in periods) period.toJson()],
    },
  );

  @override
  Future<ApiResult<dynamic>> setProviderStatus(int id, bool isActive) =>
      _api.send(
        'PATCH',
        ApiService.serviceStaffStatus,
        params: {'id': id},
        data: {'isActive': isActive},
      );

  @override
  Future<ApiResult<dynamic>> uploadProviderPhoto(int id, File file) =>
      _api.send(
        'POST',
        ApiService.serviceStaffPhoto,
        params: {'id': id},
        data: {'File': file},
        isMultipart: true,
      );

  @override
  Future<ApiResult<dynamic>> deleteProviderPhoto(int id) =>
      _api.send('DELETE', ApiService.serviceStaffPhoto, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> timeOffs({
    int? serviceStaffId,
    bool includePast = false,
  }) => _api.send(
    'GET',
    ApiService.serviceStaffTimeOffs,
    query: {
      if (serviceStaffId != null) 'serviceStaffId': serviceStaffId,
      if (includePast) 'includePast': true,
    },
  );

  @override
  Future<ApiResult<dynamic>> createTimeOff(StaffTimeOffRequest request) => _api
      .send('POST', ApiService.serviceStaffTimeOffs, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> deleteTimeOff(int id) => _api.send(
    'DELETE',
    ApiService.serviceStaffTimeOffDetails,
    params: {'id': id},
  );
}
