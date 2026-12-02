import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';

/// A branch from `GET business/branches` / `GET business/branches/{id}`.
///
/// UNCONFIRMED keys (no sample yet): mostly `BranchRequest`'s own names.
/// Fix them from the first real response in the debug log.
class BranchModel {
  final int? id;
  final String nameAr;
  final String nameEn;
  final bool isActive;
  final String area;
  final String block;
  final String street;
  final String building;
  final String? phone;

  /// For the edit form (details; UNCONFIRMED keys = the request's names).
  final int? areaId;
  final String avenue;
  final String addressNotes;
  final double? latitude;
  final double? longitude;

  /// From the details only (empty in the list).
  final List<WorkingHourItem> workingHours;

  /// Whether [workingHours] could be read: without it, saving the hours
  /// would replace a week the app doesn't know.
  final bool hoursKnown;

  const BranchModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.isActive,
    this.area = '',
    this.block = '',
    this.street = '',
    this.building = '',
    this.phone,
    this.areaId,
    this.avenue = '',
    this.addressNotes = '',
    this.latitude,
    this.longitude,
    this.workingHours = const [],
    this.hoursKnown = false,
  });

  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  /// `Area - Block - Street - Building`, as shown on the card.
  String get fullAddress => [
    area,
    block,
    street,
    building,
  ].where((part) => part.isNotEmpty).join(' - ');

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final hours = read.any(['workingHours', 'periods', 'hours']);
    return BranchModel(
      id: read.integer(['id', 'branchId']),
      nameAr: read.text(['nameAr', 'name']),
      nameEn: read.text(['nameEn', 'name']),
      isActive: read.flag(['isActive', 'isOpen', 'active']),
      area: read.text(['areaNameAr', 'areaName', 'area']),
      block: read.text(['block']),
      street: read.text(['street']),
      building: read.text(['building']),
      phone: read.optionalText(['phone', 'phoneNumber']),
      areaId: read.integer(['areaId']) ?? read.child(['area'])?.integer(['id']),
      avenue: read.text(['avenue']),
      addressNotes: read.text(['addressNotes', 'notes']),
      latitude: read.optionalNumber(['latitude', 'lat']),
      longitude: read.optionalNumber(['longitude', 'lng']),
      workingHours: [
        for (final period in read.children([
          'workingHours',
          'periods',
          'hours',
        ]))
          if (_day(period.text(['dayOfWeek', 'day'])) case final day?)
            WorkingHourItem(
              day: day,
              openTime: _hhmm(period.text(['openTime', 'startTime', 'from'])),
              closeTime: _hhmm(period.text(['closeTime', 'endTime', 'to'])),
            ),
      ],
      hoursKnown: hours is List,
    );
  }

  static WeekDay? _day(String value) {
    for (final day in WeekDay.values) {
      if (day.value == value) return day;
    }
    return null;
  }

  /// `09:00:00` (a TimeSpan) → `09:00`.
  static String _hhmm(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;
}
