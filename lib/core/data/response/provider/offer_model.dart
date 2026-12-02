import 'package:flutter/material.dart' show TimeOfDay;
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';

/// An offer from `GET business/offers` (paged) or `GET business/offers/{id}`
/// (the full offer with its targets and branches, for the edit form).
///
/// UNCONFIRMED keys: Swagger documents no response; the candidates are the
/// request's own names (`OfferRequest`). Fix them from the first sample.
class OfferModel {
  final int? id;
  final Bilingual name;
  final Bilingual description;
  final OfferKind? kind;
  final String discountType;
  final double? discountValue;
  final double? minOrderAmount;
  final double? maxDiscountAmount;
  final DateTime? start;
  final DateTime? end;
  final List<WeekDay> activeDays;
  final TimeOfDay? dailyStart;
  final TimeOfDay? dailyEnd;
  final int? maxUsesPerCustomer;
  final int? maxTotalUses;
  final List<int> itemIds;
  final List<int> categoryIds;
  final List<int> branchIds;
  final bool isActive;
  final String? imageUrl;

  const OfferModel({
    required this.id,
    required this.name,
    this.description = Bilingual.empty,
    this.kind,
    this.discountType = '',
    this.discountValue,
    this.minOrderAmount,
    this.maxDiscountAmount,
    this.start,
    this.end,
    this.activeDays = const [],
    this.dailyStart,
    this.dailyEnd,
    this.maxUsesPerCustomer,
    this.maxTotalUses,
    this.itemIds = const [],
    this.categoryIds = const [],
    this.branchIds = const [],
    this.isActive = true,
    this.imageUrl,
  });

  bool get isPercentage => discountType.toLowerCase().contains('percent');

  static TimeOfDay? _time(String? value) {
    if (value == null || !value.contains(':')) return null;
    final parts = value.split(':');
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final type = read.text(['offerType', 'type']);
    OfferKind? kind;
    for (final value in OfferKind.values) {
      if (value.value == type) kind = value;
    }
    final days = read.any(['activeDays']);
    final targets = read.children(['targets', 'offerTargets']);
    final branches = read.any(['branchIds']);
    return OfferModel(
      id: read.integer(['id', 'offerId']),
      name: Bilingual.read(read, 'name'),
      description: Bilingual.read(read, 'description'),
      kind: kind,
      discountType: read.text(['discountType']),
      discountValue: read.optionalNumber(['discountValue', 'value']),
      minOrderAmount: read.optionalNumber(['minOrderAmount']),
      maxDiscountAmount: read.optionalNumber(['maxDiscountAmount']),
      start: read.kuwaitDate(['startDate', 'startsAt']),
      end: read.kuwaitDate(['endDate', 'endsAt']),
      activeDays: [
        if (days is List)
          for (final day in WeekDay.values)
            if (days.contains(day.value)) day,
      ],
      dailyStart: _time(read.optionalText(['dailyStartTime'])),
      dailyEnd: _time(read.optionalText(['dailyEndTime'])),
      maxUsesPerCustomer: read.integer(['maxUsesPerCustomer']),
      maxTotalUses: read.integer(['maxTotalUses']),
      itemIds: [
        for (final target in targets)
          if (target.integer(['catalogItemId']) case final id?) id,
      ],
      categoryIds: [
        for (final target in targets)
          if (target.integer(['catalogCategoryId']) case final id?) id,
      ],
      branchIds: [
        if (branches is List)
          for (final id in branches)
            if (id is int) id,
        if (branches is! List)
          for (final branch in read.children(['branches']))
            if (branch.integer(['id', 'branchId']) case final id?) id,
      ],
      isActive: read.flag(['isActive', 'active'], true),
      imageUrl: read.optionalText(['imageUrl', 'image']),
    );
  }
}
