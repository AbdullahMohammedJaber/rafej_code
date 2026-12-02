import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/util/api_format.dart';

/// A booking from `GET business/bookings` (guide section 12).
///
/// UNCONFIRMED keys: the guide names only `holdExpiresAt` and
/// `amountDueAtVenue`; the rest are guesses tried in order. Fix them from the
/// first real response in the debug log.
class BookingModel {
  /// The backend's id for the action calls; null for mock data.
  final int? backendId;

  /// The booking number as shown.
  final String number;
  final String customerName;

  /// The local 8 digits.
  final String phone;
  final String service;

  /// Who gives the service (a service provider), when chosen.
  final String? staffName;

  /// The appointment, Kuwait time.
  final DateTime startsAt;
  final BookingState status;

  /// A pending booking must be confirmed before this (Kuwait time); after it
  /// the booking becomes `Expired`.
  final DateTime? holdExpiresAt;

  /// Paid at the shop (no online payment for bookings).
  final double amountDueAtVenue;

  /// The customer's address, for a home service only.
  final String? address;
  final String? notes;

  const BookingModel({
    this.backendId,
    required this.number,
    required this.customerName,
    required this.phone,
    required this.service,
    this.staffName,
    required this.startsAt,
    required this.status,
    this.holdExpiresAt,
    required this.amountDueAtVenue,
    this.address,
    this.notes,
  });

  bool get isPending => status == BookingState.pendingConfirmation;

  /// Confirm / reject: pending and still within its hold.
  bool canAnswer(DateTime now) =>
      isPending && (holdExpiresAt == null || now.isBefore(holdExpiresAt!));

  /// Cancel (with a reason): a confirmed booking.
  bool get canCancel => status == BookingState.confirmed;

  /// Done / no-show: a confirmed booking whose appointment has started.
  bool canFinish(DateTime now) =>
      status == BookingState.confirmed && !now.isBefore(startsAt);

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final customer = read.child(['customer']);
    final services = read.children(['services', 'items', 'bookingServices']);
    String serviceName(JsonRead item) => item.text([
      'serviceNameAr',
      'catalogItemNameAr',
      'nameAr',
      'serviceName',
      'name',
    ]);
    final status = read.text(['status']);
    final digits = (customer?.text(['phoneNumber', 'phone']) ??
            read.text(['customerPhone', 'customerPhoneNumber', 'phoneNumber']))
        .replaceAll(RegExp(r'\D'), '');
    final id = read.integer(['id', 'bookingId']);
    return BookingModel(
      backendId: id,
      number: read.text(['bookingNumber', 'number', 'code'], '#${id ?? ''}'),
      customerName:
          customer?.text(['fullName', 'name']) ??
          read.text(['customerName', 'customerFullName']),
      phone: digits.startsWith('965') ? digits.substring(3) : digits,
      service:
          services.isNotEmpty
              ? services
                  .map(serviceName)
                  .where((name) => name.isNotEmpty)
                  .join('، ')
              : read.text(['serviceNameAr', 'serviceName', 'service']),
      staffName:
          services.isNotEmpty
              ? services.first.optionalText([
                'serviceStaffNameAr',
                'staffNameAr',
                'serviceStaffName',
                'staffName',
              ])
              : read.optionalText(['serviceStaffNameAr', 'serviceStaffName']),
      startsAt:
          read.kuwaitDate([
            'startDateTime',
            'startsAt',
            'appointmentAt',
            'startTime',
          ]) ??
          ApiFormat.nowKuwait(),
      status: BookingState.values.firstWhere(
        (state) => state.value == status,
        orElse: () => BookingState.pendingConfirmation,
      ),
      holdExpiresAt: read.kuwaitDate(['holdExpiresAt']),
      amountDueAtVenue: read.number([
        'amountDueAtVenue',
        'totalAmount',
        'total',
      ]),
      address: read.optionalText(['addressText', 'address', 'fullAddress']),
      notes: read.optionalText(['customerNotes', 'notes']),
    );
  }

  BookingModel copyWith({BookingState? status}) {
    return BookingModel(
      backendId: backendId,
      number: number,
      customerName: customerName,
      phone: phone,
      service: service,
      staffName: staffName,
      startsAt: startsAt,
      status: status ?? this.status,
      holdExpiresAt: holdExpiresAt,
      amountDueAtVenue: amountDueAtVenue,
      address: address,
      notes: notes,
    );
  }
}
