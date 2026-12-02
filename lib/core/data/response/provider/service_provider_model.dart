import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';

WeekDay? _day(String? value) {
  for (final day in WeekDay.values) {
    if (day.value == value) return day;
  }
  return null;
}

/// A service provider (guide section 11: a name and photo customers see,
/// not a login) from `GET business/service-staff` / `{id}`.
///
/// UNCONFIRMED keys except `hasWorkingHours` (named by the guide): the
/// candidates are the request's names (`ServiceStaffRequest`,
/// `StaffWorkingHourItem`). Fix them from the first sample.
class ServiceProviderModel {
  final int? id;
  final Bilingual name;
  final Bilingual title;
  final Bilingual bio;

  /// `Male` / `Female` as sent.
  final String gender;

  /// From the details: the services they give with their own price /
  /// duration (`StaffServiceItem` names).
  final List<StaffServiceItem> services;
  final String? photoUrl;
  final bool isActive;

  /// false = warn: the provider can't be booked (guide section 11).
  final bool? hasWorkingHours;
  final int? servicesCount;

  /// From the details only.
  final List<StaffWorkingHourItem> workingHours;

  /// Whether [workingHours] could be read: saving replaces the whole week.
  final bool hoursKnown;

  const ServiceProviderModel({
    required this.id,
    required this.name,
    this.title = Bilingual.empty,
    this.bio = Bilingual.empty,
    this.gender = '',
    this.services = const [],
    this.photoUrl,
    this.isActive = true,
    this.hasWorkingHours,
    this.servicesCount,
    this.workingHours = const [],
    this.hoursKnown = false,
  });

  factory ServiceProviderModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final hoursRaw = read.any(['workingHours', 'periods', 'hours']);
    final hours = <StaffWorkingHourItem>[];
    for (final item in read.children(['workingHours', 'periods', 'hours'])) {
      final day = _day(item.optionalText(['dayOfWeek', 'day']));
      final branchId = item.integer(['branchId']);
      final start = item.optionalText(['startTime', 'openTime', 'from']);
      final end = item.optionalText(['endTime', 'closeTime', 'to']);
      if (day == null || branchId == null || start == null || end == null) {
        continue;
      }
      hours.add(
        StaffWorkingHourItem(
          branchId: branchId,
          day: day,
          startTime: start.length > 5 ? start.substring(0, 5) : start,
          endTime: end.length > 5 ? end.substring(0, 5) : end,
        ),
      );
    }
    final services = read.any(['services', 'serviceItems']);
    return ServiceProviderModel(
      id: read.integer(['id', 'serviceStaffId']),
      name: Bilingual.read(read, 'name'),
      title: Bilingual.read(read, 'title'),
      bio: Bilingual.read(read, 'bio'),
      gender: read.text(['gender']),
      services: [
        for (final item in read.children(['services', 'serviceItems']))
          if ((item.integer(['catalogItemId', 'itemId']) ??
                  item.child(['catalogItem'])?.integer(['id'])) !=
              null)
            StaffServiceItem(
              catalogItemId:
                  item.integer(['catalogItemId', 'itemId']) ??
                  item.child(['catalogItem'])!.integer(['id'])!,
              priceOverride: item.optionalNumber(['priceOverride']),
              durationOverride: item.integer(['durationOverride']),
            ),
      ],
      photoUrl: read.optionalText(['photoUrl', 'imageUrl', 'photo']),
      isActive: read.flag(['isActive', 'active'], true),
      hasWorkingHours:
          read.any(['hasWorkingHours']) is bool
              ? read.any(['hasWorkingHours']) as bool
              : null,
      servicesCount:
          read.integer(['servicesCount', 'serviceCount']) ??
          (services is List ? services.length : null),
      workingHours: hours,
      hoursKnown: hoursRaw is List,
    );
  }
}

/// A service provider's time off (`GET business/service-staff/time-offs`).
/// UNCONFIRMED keys (the request's names, `StaffTimeOffRequest`).
class TimeOffModel {
  final int? id;
  final int? serviceStaffId;
  final Bilingual staffName;
  final DateTime? start;
  final DateTime? end;
  final String? reason;

  const TimeOffModel({
    required this.id,
    this.serviceStaffId,
    this.staffName = Bilingual.empty,
    this.start,
    this.end,
    this.reason,
  });

  factory TimeOffModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return TimeOffModel(
      id: read.integer(['id']),
      serviceStaffId: read.integer(['serviceStaffId']),
      staffName: Bilingual.first(read, ['serviceStaffName', 'staffName']),
      start: read.kuwaitDate(['startDateTime', 'startDate', 'startsAt']),
      end: read.kuwaitDate(['endDateTime', 'endDate', 'endsAt']),
      reason: read.optionalText(['reason', 'reasonAr']),
    );
  }
}

/// A temporary closure (`GET business/closures`). UNCONFIRMED keys (the
/// request's names, `BranchClosureRequest`); `branchId = null` = every
/// branch.
class ClosureModel {
  final int? id;
  final int? branchId;
  final Bilingual branchName;
  final DateTime? start;
  final DateTime? end;
  final Bilingual reason;

  const ClosureModel({
    required this.id,
    this.branchId,
    this.branchName = Bilingual.empty,
    this.start,
    this.end,
    this.reason = Bilingual.empty,
  });

  factory ClosureModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return ClosureModel(
      id: read.integer(['id']),
      branchId: read.integer(['branchId']),
      branchName: Bilingual.read(read, 'branchName', nested: ['branch']),
      start: read.kuwaitDate(['startDateTime', 'startDate', 'startsAt']),
      end: read.kuwaitDate(['endDateTime', 'endDate', 'endsAt']),
      reason: Bilingual.read(read, 'reason'),
    );
  }
}
