import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/util/api_format.dart';

/// Swagger `BookingStatus` (sent and received as a string).
enum BookingState {
  pendingPayment('PendingPayment'),
  pendingConfirmation('PendingConfirmation'),
  confirmed('Confirmed'),
  completed('Completed'),
  cancelledByCustomer('CancelledByCustomer'),
  cancelledByBusiness('CancelledByBusiness'),
  rejected('Rejected'),
  expired('Expired'),
  noShow('NoShow');

  final String value;

  const BookingState(this.value);
}

/// Query of `GET business/bookings`. For a calendar: [from] / [to] (Kuwait
/// time here, sent in UTC, by appointment time). [activeOnly] = pending
/// confirmation and confirmed. Search by booking number or customer phone.
class BookingsQuery {
  final PageQuery page;
  final BookingState? status;
  final bool activeOnly;
  final int? branchId;
  final int? serviceStaffId;
  final DateTime? from;
  final DateTime? to;

  const BookingsQuery({
    this.page = const PageQuery(),
    this.status,
    this.activeOnly = false,
    this.branchId,
    this.serviceStaffId,
    this.from,
    this.to,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (status != null) 'status': status!.value,
    if (activeOnly) 'activeOnly': true,
    if (branchId != null) 'branchId': branchId,
    if (serviceStaffId != null) 'serviceStaffId': serviceStaffId,
    if (from != null) 'fromDate': ApiFormat.fromKuwait(from!),
    if (to != null) 'toDate': ApiFormat.fromKuwait(to!),
  };
}

/// Swagger `BookingSettingsRequest` (PUT `business/booking-settings`; every
/// field is required, so the form always sends the whole set).
class BookingSettingsRequest {
  /// 5–120, a multiple of 5.
  final int slotIntervalMinutes;

  /// 0–10080 (a week).
  final int minNoticeMinutes;

  /// 1–365.
  final int maxAdvanceDays;

  /// true: bookings confirm themselves; false: the business confirms them.
  final bool autoConfirm;

  /// 5–1440; after it an unconfirmed booking expires.
  final int confirmationTimeoutMinutes;
  final bool allowMultipleServices;

  const BookingSettingsRequest({
    required this.slotIntervalMinutes,
    required this.minNoticeMinutes,
    required this.maxAdvanceDays,
    required this.autoConfirm,
    required this.confirmationTimeoutMinutes,
    required this.allowMultipleServices,
  });

  Map<String, dynamic> toJson() => {
    'slotIntervalMinutes': slotIntervalMinutes,
    'minNoticeMinutes': minNoticeMinutes,
    'maxAdvanceDays': maxAdvanceDays,
    'autoConfirm': autoConfirm,
    'confirmationTimeoutMinutes': confirmationTimeoutMinutes,
    'allowMultipleServices': allowMultipleServices,
  };
}

/// Swagger `ServiceLocationType`.
enum ServiceLocation {
  atBusiness('AtBusiness'),
  atCustomer('AtCustomer'),
  both('Both');

  final String value;

  const ServiceLocation(this.value);

  bool get atHome => this != atBusiness;
}

/// Swagger `ServiceSettingsRequest` (PUT
/// `business/catalog/items/{itemId}/service-settings`). For a home service
/// the fee (0 = free) and the max distance are required.
class ServiceSettingsRequest {
  final ServiceLocation location;
  final double? homeServiceFee;
  final double? maxDistanceKm;

  /// 0–120: a break after the service before the next appointment.
  final int bufferMinutes;

  const ServiceSettingsRequest({
    required this.location,
    this.homeServiceFee,
    this.maxDistanceKm,
    this.bufferMinutes = 0,
  });

  Map<String, dynamic> toJson() => {
    'locationType': location.value,
    if (location.atHome && homeServiceFee != null)
      'homeServiceFee': homeServiceFee,
    if (location.atHome && maxDistanceKm != null)
      'maxDistanceKm': maxDistanceKm,
    'bufferMinutes': bufferMinutes,
  };
}
