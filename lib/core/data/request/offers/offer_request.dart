import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/util/api_format.dart';

/// Swagger `OfferType`, limited to the three a service provider has (guide):
/// a discount on a service, a fixed price, a discount on the booking. Only
/// the chosen type's fields are shown.
enum OfferKind {
  itemDiscount('ItemDiscount'),
  fixedPrice('FixedPrice'),
  bookingDiscount('OrderDiscount');

  final String value;

  const OfferKind(this.value);

  String get labelKey => 'provider.offer_form.types.$name';

  /// Targets services ([OfferTargetRequest]): at least one is required
  /// (Eng. Ola). A booking discount (`OrderDiscount`) has none.
  bool get hasTargets => this != bookingDiscount;

  /// Whole categories may be targeted: a service discount only. A fixed
  /// price targets services only (Eng. Ola).
  bool get allowsCategories => this == itemDiscount;

  /// Percentage or fixed amount ([DiscountKind]).
  bool get hasDiscountType => this != fixedPrice;
}

/// Swagger `DiscountType`.
enum DiscountKind {
  percentage('Percentage'),
  fixedAmount('FixedAmount');

  final String value;

  const DiscountKind(this.value);
}

/// Swagger `OfferTargetRequest`: a service (or a category) the offer applies
/// to. `Reward` / `BundleItem` are for restaurant offer types.
class OfferTargetRequest {
  final int? catalogItemId;
  final int? catalogCategoryId;

  const OfferTargetRequest({this.catalogItemId, this.catalogCategoryId});

  Map<String, dynamic> toJson() => {
    if (catalogItemId != null) 'catalogItemId': catalogItemId,
    if (catalogCategoryId != null) 'catalogCategoryId': catalogCategoryId,
    'targetRole': 'Target',
    'quantity': 1,
  };
}

/// Swagger `OfferRequest` (POST / PUT `business/offers`). Dates are picked in
/// Kuwait time and sent in UTC; daily hours are `HH:mm` Kuwait time. Empty
/// [branchIds] = every branch; empty [activeDays] = every day. On PUT the
/// targets and branches are replaced.
class OfferRequest {
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final OfferKind kind;
  final DiscountKind? discountType;

  /// The discount, or the fixed price for [OfferKind.fixedPrice].
  final double? discountValue;
  final double? minOrderAmount;
  final double? maxDiscountAmount;

  /// Kuwait time.
  final DateTime start;
  final DateTime end;
  final List<WeekDay> activeDays;
  final String? dailyStartTime;
  final String? dailyEndTime;
  final int? maxUsesPerCustomer;
  final int? maxTotalUses;
  final List<OfferTargetRequest> targets;
  final List<int> branchIds;

  const OfferRequest({
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.kind,
    this.discountType,
    this.discountValue,
    this.minOrderAmount,
    this.maxDiscountAmount,
    required this.start,
    required this.end,
    this.activeDays = const [],
    this.dailyStartTime,
    this.dailyEndTime,
    this.maxUsesPerCustomer,
    this.maxTotalUses,
    this.targets = const [],
    this.branchIds = const [],
  });

  Map<String, dynamic> toJson() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    if (_filled(descriptionAr)) 'descriptionAr': descriptionAr,
    if (_filled(descriptionEn)) 'descriptionEn': descriptionEn,
    'offerType': kind.value,
    if (kind.hasDiscountType && discountType != null)
      'discountType': discountType!.value,
    if (discountValue != null) 'discountValue': discountValue,
    if (minOrderAmount != null) 'minOrderAmount': minOrderAmount,
    if (maxDiscountAmount != null) 'maxDiscountAmount': maxDiscountAmount,
    'startDate': ApiFormat.fromKuwait(start),
    'endDate': ApiFormat.fromKuwait(end),
    'activeDays': [for (final day in activeDays) day.value],
    if (_filled(dailyStartTime)) 'dailyStartTime': dailyStartTime,
    if (_filled(dailyEndTime)) 'dailyEndTime': dailyEndTime,
    if (maxUsesPerCustomer != null) 'maxUsesPerCustomer': maxUsesPerCustomer,
    if (maxTotalUses != null) 'maxTotalUses': maxTotalUses,
    'targets': [for (final target in targets) target.toJson()],
    'branchIds': branchIds,
  };

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

/// Query of `GET business/offers`.
class OffersQuery {
  final PageQuery page;

  /// Swagger `DiscountPeriod`: `Upcoming`, `Running`, `Ended`.
  final String? period;
  final OfferKind? kind;
  final int? branchId;

  const OffersQuery({
    this.page = const PageQuery(),
    this.period,
    this.kind,
    this.branchId,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (period != null) 'period': period,
    if (kind != null) 'offerType': kind!.value,
    if (branchId != null) 'branchId': branchId,
  };
}
