import 'dart:io';

import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/util/api_format.dart';

/// Swagger `BranchRequest` (POST / PUT `business/branches`).
///
/// The delivery and pickup options (`hasDelivery`, `allowPickup`,
/// `allowScheduledOrders`, `minOrderAmount`) belong to restaurants and stores
/// (guide section 10): the service provider never sends them.
///
/// Missing values are left out rather than checked in the app: the backend
/// answers with its own 400 messages.
class BranchRequest {
  final String nameAr;
  final String nameEn;
  final int? areaId;
  final String block;
  final String street;
  final String? avenue;
  final String building;
  final String? addressNotes;
  final double? latitude;
  final double? longitude;

  /// The local 8 digits; sent as `965XXXXXXXX`.
  final String? phone;

  const BranchRequest({
    required this.nameAr,
    required this.nameEn,
    this.areaId,
    required this.block,
    required this.street,
    this.avenue,
    required this.building,
    this.addressNotes,
    this.latitude,
    this.longitude,
    this.phone,
  });

  Map<String, dynamic> toJson() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    if (areaId != null) 'areaId': areaId,
    'block': block,
    'street': street,
    if (_filled(avenue)) 'avenue': avenue,
    'building': building,
    if (_filled(addressNotes)) 'addressNotes': addressNotes,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (_filled(phone)) 'phone': ApiFormat.phone(phone!),
  };

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

/// Swagger `DayOfWeek` (sent as a string), in the Kuwaiti week's order.
enum WeekDay {
  saturday('Saturday'),
  sunday('Sunday'),
  monday('Monday'),
  tuesday('Tuesday'),
  wednesday('Wednesday'),
  thursday('Thursday'),
  friday('Friday');

  final String value;

  const WeekDay(this.value);

  /// i18n key of the day's name.
  String get labelKey => 'dashboard.working_hours.days.$name';
}

/// Swagger `WorkingHourItem`: one period of one day, `HH:mm` in Kuwait time.
/// A [closeTime] before [openTime] runs into the next day (18:00 - 02:00).
class WorkingHourItem {
  final WeekDay day;
  final String openTime;
  final String closeTime;

  const WorkingHourItem({
    required this.day,
    required this.openTime,
    required this.closeTime,
  });

  Map<String, dynamic> toJson() => {
    'dayOfWeek': day.value,
    'openTime': openTime,
    'closeTime': closeTime,
  };
}

/// Swagger `UpdateWorkingHoursRequest`: the whole week, replacing the old
/// hours. A day with no period is closed; at most 3 periods a day.
class UpdateWorkingHoursRequest {
  /// The backend's limit of periods in one day.
  static const maxPeriodsPerDay = 3;

  final List<WorkingHourItem> periods;

  const UpdateWorkingHoursRequest(this.periods);

  Map<String, dynamic> toJson() => {
    'periods': [for (final period in periods) period.toJson()],
  };
}

/// Swagger `BranchClosureRequest`: a temporary closure (holiday,
/// maintenance). Times are sent in UTC.
class BranchClosureRequest {
  /// Null = every branch (owner and general manager only).
  final int? branchId;

  /// Kuwait time, as the user picked it.
  final DateTime start;
  final DateTime end;
  final String? reasonAr;
  final String? reasonEn;

  const BranchClosureRequest({
    this.branchId,
    required this.start,
    required this.end,
    this.reasonAr,
    this.reasonEn,
  });

  Map<String, dynamic> toJson() => {
    if (branchId != null) 'branchId': branchId,
    'startDateTime': ApiFormat.fromKuwait(start),
    'endDateTime': ApiFormat.fromKuwait(end),
    if (BranchRequest._filled(reasonAr)) 'reasonAr': reasonAr,
    if (BranchRequest._filled(reasonEn)) 'reasonEn': reasonEn,
  };
}

/// Query of `GET business/closures`.
class ClosuresQuery {
  final PageQuery page;
  final int? branchId;
  final bool includePast;

  const ClosuresQuery({
    this.page = const PageQuery(),
    this.branchId,
    this.includePast = false,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (branchId != null) 'branchId': branchId,
    if (includePast) 'includePast': true,
  };
}

/// Form (multipart) of `PUT business/profile` (`EditProfile`, Swagger field
/// names in PascalCase). Required: `NameAr`, `NameEn`, `ContactPhone`. The
/// business type, licence and documents can't change here. A new [logo] /
/// [cover] replaces the old; [removeLogo] / [removeCover] delete it. The
/// form must start from `GET business/profile`, or saving would erase the
/// description and links.
class BusinessProfileRequest {
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;

  /// The local 8 digits; sent as `965XXXXXXXX`.
  final String contactPhone;
  final String instagramUrl;
  final String websiteUrl;
  final List<int> platformCategoryIds;
  final File? logo;
  final File? cover;
  final bool removeLogo;
  final bool removeCover;

  const BusinessProfileRequest({
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    required this.contactPhone,
    this.instagramUrl = '',
    this.websiteUrl = '',
    this.platformCategoryIds = const [],
    this.logo,
    this.cover,
    this.removeLogo = false,
    this.removeCover = false,
  });

  Map<String, dynamic> toForm() => {
    'NameAr': nameAr,
    'NameEn': nameEn,
    'DescriptionAr': descriptionAr,
    'DescriptionEn': descriptionEn,
    'ContactPhone': ApiFormat.phone(contactPhone),
    'InstagramUrl': instagramUrl,
    'WebsiteUrl': websiteUrl,
    if (platformCategoryIds.isNotEmpty)
      'PlatformCategoryIds': [for (final id in platformCategoryIds) '$id'],
    if (logo != null) 'Logo': logo,
    if (cover != null) 'Cover': cover,
    if (removeLogo) 'RemoveLogo': 'true',
    if (removeCover) 'RemoveCover': 'true',
  };
}
