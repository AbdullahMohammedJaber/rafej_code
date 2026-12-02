import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/util/api_format.dart';

/// Swagger `BusinessStaffRole`: the team accounts (`business/staff`). The
/// roles a user may give come from `GET business/staff/roles`.
enum StaffRole {
  owner('Owner'),
  generalManager('GeneralManager'),
  branchManager('BranchManager'),
  accountant('Accountant'),
  orderStaff('OrderStaff'),
  receptionist('Receptionist'),
  dispatcher('Dispatcher');

  final String value;

  const StaffRole(this.value);

  String get labelKey => 'provider.staff_roles.$name';

  /// The backend requires a branch for these roles (and none for the rest).
  bool get needsBranch =>
      this == branchManager || this == orderStaff || this == receptionist;

  static StaffRole? parse(Object? value) {
    for (final role in values) {
      if (role.value == value) return role;
    }
    return null;
  }
}

/// Swagger `CreateBusinessStaffRequest`. A new phone number gets an account
/// with [temporaryPassword] (changed on first login); an existing number is
/// linked without changing its password (`linkedExistingAccount = true`).
class CreateStaffRequest {
  final String fullName;

  /// The local 8 digits; sent as `965XXXXXXXX`.
  final String phoneNumber;
  final StaffRole? role;
  final int? branchId;
  final String? temporaryPassword;

  const CreateStaffRequest({
    required this.fullName,
    required this.phoneNumber,
    required this.role,
    this.branchId,
    this.temporaryPassword,
  });

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'phoneNumber': ApiFormat.phone(phoneNumber),
    if (role != null) 'staffRole': role!.value,
    if (branchId != null) 'branchId': branchId,
    if (temporaryPassword != null && temporaryPassword!.isNotEmpty)
      'temporaryPassword': temporaryPassword,
  };
}

/// Swagger `UpdateBusinessStaffRequest`: name, role, branch (the phone can't
/// change: remove and add the member again).
class UpdateStaffRequest {
  final String fullName;
  final StaffRole role;
  final int? branchId;

  const UpdateStaffRequest({
    required this.fullName,
    required this.role,
    this.branchId,
  });

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'staffRole': role.value,
    if (branchId != null) 'branchId': branchId,
  };
}

/// Query of `GET business/staff` (a branch manager sees only their branch).
class StaffQuery {
  final PageQuery page;
  final StaffRole? role;
  final int? branchId;
  final bool? isActive;

  const StaffQuery({
    this.page = const PageQuery(),
    this.role,
    this.branchId,
    this.isActive,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (role != null) 'staffRole': role!.value,
    if (branchId != null) 'branchId': branchId,
    if (isActive != null) 'isActive': isActive,
  };
}

/// Swagger `Gender`.
enum Gender {
  male('Male'),
  female('Female');

  final String value;

  const Gender(this.value);
}

/// Swagger `StaffServiceItem`: a service this person gives, optionally at
/// their own price / duration (null = the service's).
class StaffServiceItem {
  final int catalogItemId;
  final double? priceOverride;
  final int? durationOverride;

  const StaffServiceItem({
    required this.catalogItemId,
    this.priceOverride,
    this.durationOverride,
  });

  Map<String, dynamic> toJson() => {
    'catalogItemId': catalogItemId,
    if (priceOverride != null) 'priceOverride': priceOverride,
    if (durationOverride != null) 'durationOverride': durationOverride,
  };
}

/// Swagger `ServiceStaffRequest`: a service provider (the person customers
/// book, e.g. a stylist), not an app account. The services are replaced on
/// PUT. Working hours, photo and time off are separate calls.
class ServiceStaffRequest {
  final String nameAr;
  final String nameEn;
  final String? titleAr;
  final String? titleEn;
  final String? bioAr;
  final String? bioEn;
  final Gender? gender;
  final int? sortOrder;
  final List<StaffServiceItem> services;

  const ServiceStaffRequest({
    required this.nameAr,
    required this.nameEn,
    this.titleAr,
    this.titleEn,
    this.bioAr,
    this.bioEn,
    this.gender,
    this.sortOrder,
    this.services = const [],
  });

  Map<String, dynamic> toJson() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    if (_filled(titleAr)) 'titleAr': titleAr,
    if (_filled(titleEn)) 'titleEn': titleEn,
    if (_filled(bioAr)) 'bioAr': bioAr,
    if (_filled(bioEn)) 'bioEn': bioEn,
    if (gender != null) 'gender': gender!.value,
    if (sortOrder != null) 'sortOrder': sortOrder,
    'services': [for (final service in services) service.toJson()],
  };

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

/// Swagger `StaffWorkingHourItem`: one period in one branch, `HH:mm` Kuwait
/// time, ending after it starts on the same day. At most 3 a day, no
/// overlaps (even across branches).
class StaffWorkingHourItem {
  final int branchId;
  final WeekDay day;
  final String startTime;
  final String endTime;

  const StaffWorkingHourItem({
    required this.branchId,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  Map<String, dynamic> toJson() => {
    'branchId': branchId,
    'dayOfWeek': day.value,
    'startTime': startTime,
    'endTime': endTime,
  };
}

/// Swagger `StaffTimeOffRequest`: refused when the person has bookings in
/// that period. Picked in Kuwait time, sent in UTC.
class StaffTimeOffRequest {
  final int serviceStaffId;
  final DateTime start;
  final DateTime end;
  final String? reason;

  const StaffTimeOffRequest({
    required this.serviceStaffId,
    required this.start,
    required this.end,
    this.reason,
  });

  Map<String, dynamic> toJson() => {
    'serviceStaffId': serviceStaffId,
    'startDateTime': ApiFormat.fromKuwait(start),
    'endDateTime': ApiFormat.fromKuwait(end),
    if (reason != null && reason!.trim().isNotEmpty) 'reason': reason,
  };
}

/// Query of `GET business/service-staff`.
class ServiceStaffQuery {
  final PageQuery page;
  final bool? isActive;
  final int? catalogItemId;
  final int? branchId;

  const ServiceStaffQuery({
    this.page = const PageQuery(),
    this.isActive,
    this.catalogItemId,
    this.branchId,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (isActive != null) 'isActive': isActive,
    if (catalogItemId != null) 'catalogItemId': catalogItemId,
    if (branchId != null) 'branchId': branchId,
  };
}
