import 'package:rafeg/core/data/response/json_read.dart';

// UNCONFIRMED keys: Swagger documents no response for subscription, add-ons,
// limits, payments or receipts. Each model tries the candidate keys below in
// order (`JsonRead`). Replace them with the real keys as soon as a sample is
// in the debug log, then drop the extra candidates.

/// A text in both languages; [of] picks by the app language, falling back to
/// the other one.
class Bilingual {
  final String ar;
  final String en;

  const Bilingual(this.ar, this.en);

  static const empty = Bilingual('', '');

  bool get isEmpty => ar.isEmpty && en.isEmpty;

  String of(String lang) =>
      lang == 'en' ? (en.isNotEmpty ? en : ar) : (ar.isNotEmpty ? ar : en);

  /// `{base}Ar` / `{base}En` (e.g. `nameAr`), else a plain `{base}`, else the
  /// same keys inside a nested object (e.g. `plan: {nameAr}`).
  static Bilingual read(
    JsonRead read,
    String base, {
    List<String> nested = const [],
  }) {
    String plain(String key) {
      final value = read.any([key]);
      return value is String ? value : '';
    }

    final ar = plain('${base}Ar');
    final en = plain('${base}En');
    if (ar.isNotEmpty || en.isNotEmpty) return Bilingual(ar, en);
    final single = plain(base);
    if (single.isNotEmpty) return Bilingual(single, single);
    final child = nested.isEmpty ? null : read.child(nested);
    return child == null ? empty : Bilingual.read(child, base);
  }

  /// The first of [bases] that has a value.
  static Bilingual first(
    JsonRead read,
    List<String> bases, {
    List<String> nested = const [],
  }) {
    for (final base in bases) {
      final value = Bilingual.read(read, base, nested: nested);
      if (!value.isEmpty) return value;
    }
    return empty;
  }
}

/// One price of a plan; subscribing sends its id as `planPriceId`.
/// CONFIRMED (real `public/plans` sample): `{id, nameAr, nameEn,
/// durationType: Day|Month|Year, durationValue, price, isTrial}`.
class PlanPrice {
  final int id;

  /// The period's own name, e.g. `شهري` / `تجربة مجانية`.
  final Bilingual name;

  /// `Day`, `Month` or `Year`.
  final String durationType;
  final int durationValue;
  final double price;
  final bool isTrial;

  const PlanPrice({
    required this.id,
    required this.name,
    required this.durationType,
    required this.durationValue,
    required this.price,
    this.isTrial = false,
  });

  bool get isFree => price == 0;

  static PlanPrice? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) return null;
    final price = json['price'];
    final value = json['durationValue'];
    return PlanPrice(
      id: id,
      name: Bilingual('${json['nameAr'] ?? ''}', '${json['nameEn'] ?? ''}'),
      durationType: '${json['durationType'] ?? ''}',
      durationValue: value is int ? value : 0,
      price: price is num ? price.toDouble() : 0,
      isTrial: json['isTrial'] == true,
    );
  }
}

/// A plan limit. In `public/plans` (CONFIRMED): `{limitType, maxValue}`,
/// `maxValue = null` = no limit; types seen for a service provider:
/// `Branches`, `Staff`, `CatalogItems`, `ActiveOffers`, `ServiceStaff`.
/// `business/limits` adds what is used (UNCONFIRMED keys below `maxValue`).
class PlanLimit {
  final String type;

  /// null = no limit.
  final int? max;
  final int? used;
  final int? remaining;

  /// false = the add button of that kind is hidden.
  final bool canAdd;

  const PlanLimit({
    required this.type,
    this.max,
    this.used,
    this.remaining,
    this.canAdd = true,
  });

  bool get unlimited => max == null;

  factory PlanLimit.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return PlanLimit(
      type: read.text(['limitType', 'type']),
      max: read.integer(['maxValue', 'max', 'limit']),
      used: read.integer(['used', 'usedCount', 'current']),
      remaining: read.integer(['remaining', 'left']),
      canAdd: read.flag(['canAdd'], true),
    );
  }
}

/// `GET business/limits` (any member). `hasActiveSubscription` is named by
/// Eng. Ola: without a subscription nothing can be added, so an owner is sent
/// to the plans. null = the key wasn't in the response (then nothing is
/// forced). The limits list's place is UNCONFIRMED: a bare list, or under
/// `limits` / `items`.
class LimitsOverview {
  final bool? hasActiveSubscription;
  final List<PlanLimit> limits;

  const LimitsOverview({this.hasActiveSubscription, this.limits = const []});

  factory LimitsOverview.fromJson(dynamic data) {
    if (data is List) {
      return LimitsOverview(
        limits: [
          for (final item in JsonRead.items(data)) PlanLimit.fromJson(item),
        ],
      );
    }
    if (data is! Map<String, dynamic>) return const LimitsOverview();
    final read = JsonRead(data);
    final flag = read.any(['hasActiveSubscription']);
    return LimitsOverview(
      hasActiveSubscription: flag is bool ? flag : null,
      limits: [
        for (final item in read.children(['limits', 'items']))
          PlanLimit.fromJson(item.map),
      ],
    );
  }
}

/// A plan from `public/plans` (CONFIRMED sample): `{id, nameAr, nameEn,
/// descriptionAr, descriptionEn, businessType, commissionPercent, prices,
/// limits}`. Trial and free are per price, not per plan.
class PlanModel {
  final int id;
  final Bilingual name;
  final Bilingual description;
  final double commissionPercent;
  final List<PlanPrice> prices;
  final List<PlanLimit> limits;

  const PlanModel({
    required this.id,
    required this.name,
    this.description = Bilingual.empty,
    this.commissionPercent = 0,
    this.prices = const [],
    this.limits = const [],
  });

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return PlanModel(
      id: read.integer(['id']) ?? 0,
      name: Bilingual.read(read, 'name'),
      description: Bilingual.read(read, 'description'),
      commissionPercent: read.number(['commissionPercent']),
      prices: [
        for (final price
            in read
                .children(['prices'])
                .map((price) => PlanPrice.fromJson(price.map))
                .whereType<PlanPrice>())
          price,
      ],
      limits: [
        for (final limit in read.children(['limits']))
          PlanLimit.fromJson(limit.map),
      ],
    );
  }
}

/// An automatic discount (`public/discounts`); `planId = null` = every paid
/// plan.
class DiscountModel {
  final Bilingual name;
  final int? planId;
  final double? percent;
  final double? amount;
  final DateTime? endsAt;

  const DiscountModel({
    required this.name,
    this.planId,
    this.percent,
    this.amount,
    this.endsAt,
  });

  factory DiscountModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final isPercent = read
        .text(['discountType', 'type'])
        .toLowerCase()
        .contains('percent');
    final value = read.optionalNumber(['discountValue', 'value']);
    return DiscountModel(
      name: Bilingual.read(read, 'name'),
      planId: read.integer(['planId']),
      percent:
          isPercent ? value : read.optionalNumber(['percentage', 'percent']),
      amount: isPercent ? null : (value ?? read.optionalNumber(['amount'])),
      endsAt: read.kuwaitDate(['endDate', 'endsAt', 'validTo', 'endDateTime']),
    );
  }
}

/// A subscription (current, scheduled, or a history row).
///
/// CONFIRMED for `business/subscription/history` items (real sample): `{id,
/// planId, planNameAr, planNameEn, planPriceId, priceNameAr, priceNameEn,
/// status, startDate, endDate, isTrial, originalPrice, discountAmount,
/// upgradeCredit, paidAmount, commissionPercent, autoRenew, createdAt,
/// cancelledAt, cancellationReason}`. `business/subscription` (current /
/// scheduled / pending) is still unconfirmed, so the old candidates stay
/// after the confirmed keys.
class SubscriptionModel {
  final int? id;
  final int? planId;
  final int? planPriceId;
  final Bilingual planName;

  /// The price's own name, e.g. `تجربة مجانية` / `شهري`.
  final Bilingual periodName;
  final String status;
  final DateTime? start;
  final DateTime? end;
  final bool isTrial;

  /// What was paid (`paidAmount`). Shown as is: never recomputed.
  final double? price;
  final double? originalPrice;
  final double? discountAmount;
  final double? upgradeCredit;
  final double? commissionPercent;
  final bool autoRenew;
  final DateTime? createdAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;

  const SubscriptionModel({
    required this.id,
    required this.planName,
    this.planId,
    this.planPriceId,
    this.periodName = Bilingual.empty,
    this.status = '',
    this.start,
    this.end,
    this.isTrial = false,
    this.price,
    this.originalPrice,
    this.discountAmount,
    this.upgradeCredit,
    this.commissionPercent,
    this.autoRenew = false,
    this.createdAt,
    this.cancelledAt,
    this.cancellationReason,
  });

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final planName = Bilingual.read(read, 'planName');
    final priceName = Bilingual.read(read, 'priceName');
    return SubscriptionModel(
      id: read.integer(['id', 'subscriptionId']),
      planId: read.integer(['planId']),
      planPriceId: read.integer(['planPriceId']),
      planName:
          planName.isEmpty
              ? Bilingual.read(read, 'name', nested: ['plan'])
              : planName,
      periodName:
          priceName.isEmpty
              ? Bilingual.read(read, 'periodName', nested: ['planPrice'])
              : priceName,
      status: read.text(['status', 'subscriptionStatus']),
      start: read.kuwaitDate(['startDate', 'startsAt', 'startDateTime']),
      end: read.kuwaitDate(['endDate', 'endsAt', 'endDateTime', 'expiresAt']),
      isTrial: read.flag(['isTrial']),
      price: read.optionalNumber([
        'paidAmount',
        'price',
        'amount',
        'totalAmount',
      ]),
      originalPrice: read.optionalNumber(['originalPrice']),
      discountAmount: read.optionalNumber(['discountAmount']),
      upgradeCredit: read.optionalNumber(['upgradeCredit']),
      commissionPercent: read.optionalNumber(['commissionPercent']),
      autoRenew: read.flag(['autoRenew']),
      createdAt: read.kuwaitDate(['createdAt']),
      cancelledAt: read.kuwaitDate(['cancelledAt']),
      cancellationReason: read.optionalText(['cancellationReason']),
    );
  }
}

/// The payment to open, from a subscribe / add-on purchase response or the
/// subscription's request awaiting payment. `paymentId` is a number (Eng.
/// Ola).
class PaymentStart {
  final int id;
  final String url;

  const PaymentStart(this.id, this.url);

  /// The `payment` object of [data] (or [data] itself); null when there is
  /// nothing to pay (a free or trial plan, an unpriced add-on).
  static PaymentStart? from(dynamic data) {
    if (data is! Map<String, dynamic>) return null;
    final read = JsonRead(data);
    final payment = read.child(['payment', 'Payment']) ?? read;
    final id = payment.integer(['paymentId', 'id']);
    final url = payment.optionalText(['paymentUrl', 'url', 'invoiceUrl']);
    if (id == null || url == null) return null;
    return PaymentStart(id, url);
  }
}

/// `GET business/subscription`: the current subscription, the scheduled one
/// (a downgrade) and the request awaiting payment.
class SubscriptionOverview {
  final SubscriptionModel? current;
  final SubscriptionModel? scheduled;
  final SubscriptionModel? pending;
  final PaymentStart? pendingPayment;

  const SubscriptionOverview({
    this.current,
    this.scheduled,
    this.pending,
    this.pendingPayment,
  });

  static const _pendingKeys = [
    'pendingRequest',
    'pending',
    'pendingPayment',
    'awaitingPayment',
    'pendingSubscription',
  ];

  factory SubscriptionOverview.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SubscriptionOverview();
    final read = JsonRead(json);
    SubscriptionModel? model(List<String> keys) {
      final child = read.child(keys);
      return child == null ? null : SubscriptionModel.fromJson(child.map);
    }

    return SubscriptionOverview(
      current: model(['current', 'currentSubscription', 'active']),
      scheduled: model(['scheduled', 'scheduledSubscription', 'next']),
      pending: model(_pendingKeys),
      pendingPayment: PaymentStart.from(read.child(_pendingKeys)?.map),
    );
  }
}

/// `business/subscription/quote`: shown exactly as returned (prices are
/// computed by the backend only).
class QuoteModel {
  final double? subtotal;
  final double? discount;
  final double? credit;
  final double total;
  final DateTime? startsAt;

  const QuoteModel({
    required this.total,
    this.subtotal,
    this.discount,
    this.credit,
    this.startsAt,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return QuoteModel(
      subtotal: read.optionalNumber([
        'subtotal',
        'basePrice',
        'originalPrice',
        'price',
      ]),
      discount: read.optionalNumber(['discountAmount', 'discount']),
      credit: read.optionalNumber([
        'creditAmount',
        'credit',
        'proratedCredit',
        'remainingCredit',
      ]),
      total: read.number([
        'total',
        'totalAmount',
        'finalAmount',
        'amountDue',
        'finalPrice',
      ]),
      startsAt: read.kuwaitDate(['startDate', 'startsAt', 'effectiveDate']),
    );
  }
}

class AddOnModel {
  final int? id;
  final Bilingual name;
  final Bilingual description;

  /// The price for the remaining period (available ones) or what was paid.
  final double? price;
  final int? units;
  final int? maxUnits;

  const AddOnModel({
    required this.id,
    required this.name,
    this.description = Bilingual.empty,
    this.price,
    this.units,
    this.maxUnits,
  });

  factory AddOnModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return AddOnModel(
      id: read.integer(['addOnId', 'id']),
      name: Bilingual.read(read, 'name', nested: ['addOn']),
      description: Bilingual.read(read, 'description', nested: ['addOn']),
      price: read.optionalNumber([
        'price',
        'proratedPrice',
        'unitPrice',
        'amount',
        'paidAmount',
      ]),
      units: read.integer(['units', 'quantity', 'purchasedUnits']),
      maxUnits: read.integer(['maxUnits']),
    );
  }
}

/// `GET business/add-ons`: available and bought on the current subscription.
class AddOnsOverview {
  final List<AddOnModel> available;
  final List<AddOnModel> purchased;

  const AddOnsOverview({this.available = const [], this.purchased = const []});

  factory AddOnsOverview.fromJson(dynamic data) {
    if (data is List) {
      return AddOnsOverview(
        available: [
          for (final item in JsonRead.items(data)) AddOnModel.fromJson(item),
        ],
      );
    }
    if (data is! Map<String, dynamic>) return const AddOnsOverview();
    final read = JsonRead(data);
    List<AddOnModel> list(List<String> keys) => [
      for (final item in read.children(keys)) AddOnModel.fromJson(item.map),
    ];
    return AddOnsOverview(
      available: list(['available', 'availableAddOns', 'addOns', 'items']),
      purchased: list(['purchased', 'purchasedAddOns', 'owned', 'active']),
    );
  }
}

/// `payments/{id}`. Known statuses: `Pending` and `Paid` (guide); any other
/// is a failure, shown with the backend's wording.
class PaymentModel {
  final int? id;
  final String status;
  final double? amount;
  final String? receiptNumber;
  final DateTime? paidAt;

  const PaymentModel({
    required this.id,
    required this.status,
    this.amount,
    this.receiptNumber,
    this.paidAt,
  });

  bool get isPaid => status.toLowerCase() == 'paid';

  bool get isPending => status.toLowerCase() == 'pending';

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return PaymentModel(
      id: read.integer(['id', 'paymentId']),
      status: read.text(['status', 'paymentStatus']),
      amount: read.optionalNumber(['amount', 'totalAmount', 'paidAmount']),
      receiptNumber: read.optionalText(['receiptNumber', 'receiptNo']),
      paidAt: read.kuwaitDate(['paidAt', 'paidDate', 'updatedAt']),
    );
  }
}

/// A receipt line (plan, add-on…).
class ReceiptLine {
  final Bilingual name;
  final double? amount;

  const ReceiptLine(this.name, this.amount);

  factory ReceiptLine.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return ReceiptLine(
      Bilingual.first(read, ['description', 'name']),
      read.optionalNumber(['amount', 'total', 'price']),
    );
  }
}

/// `receipts/{receiptNumber}`, shown as statistics cards (Eng. Ola).
class ReceiptModel {
  final String number;
  final double? total;
  final double? subtotal;
  final double? discount;
  final DateTime? date;
  final String paymentMethod;
  final String status;
  final Bilingual description;
  final List<ReceiptLine> lines;

  const ReceiptModel({
    required this.number,
    this.total,
    this.subtotal,
    this.discount,
    this.date,
    this.paymentMethod = '',
    this.status = '',
    this.description = Bilingual.empty,
    this.lines = const [],
  });

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return ReceiptModel(
      number: read.text(['receiptNumber', 'number', 'receiptNo']),
      total: read.optionalNumber([
        'totalAmount',
        'total',
        'amount',
        'paidAmount',
      ]),
      subtotal: read.optionalNumber(['subtotal', 'subTotal']),
      discount: read.optionalNumber(['discountAmount', 'discount']),
      date: read.kuwaitDate(['issuedAt', 'paidAt', 'createdAt', 'date']),
      paymentMethod: read.text(['paymentMethod', 'method', 'gateway']),
      status: read.text(['status', 'paymentStatus']),
      description: Bilingual.read(read, 'description'),
      lines: [
        for (final line in read.children(['items', 'lines', 'details']))
          ReceiptLine.fromJson(line.map),
      ],
    );
  }
}
