import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';

// UNCONFIRMED keys: Swagger documents no response for the ads. The flags
// (`canEdit`, `canSubmit`, `canDelete`, `canPay`, `canRequestRevision`) are
// named by the guide; the rest are the request's names. Fix them from the
// first sample.

/// Swagger `AdStatus`.
enum AdState {
  draft('Draft'),
  pendingReview('PendingReview'),
  approved('Approved'),
  active('Active'),
  expired('Expired'),
  rejected('Rejected'),
  suspended('Suspended');

  final String value;

  const AdState(this.value);

  String get labelKey => 'provider.ads.statuses.$name';

  static AdState? parse(String? value) {
    for (final state in values) {
      if (state.value == value) return state;
    }
    return null;
  }
}

class AdImage {
  final int? id;
  final String url;

  const AdImage(this.id, this.url);
}

List<int> _ids(JsonRead read, List<String> listKeys, List<String> objectKeys) {
  final raw = read.any(listKeys);
  if (raw is List && raw.every((item) => item is int)) return raw.cast<int>();
  return [
    for (final item in read.children(objectKeys))
      if (item.integer(['id']) != null) item.integer(['id'])!,
  ];
}

class AdModel {
  final int? id;
  final Bilingual title;
  final Bilingual description;
  final AdState? status;
  final String statusText;

  /// The local 8 digits.
  final String contactPhone;
  final String linkUrl;
  final List<int> categoryIds;
  final List<int> areaIds;
  final List<String> keywords;
  final int? packageId;
  final int? packagePriceId;
  final Bilingual packageName;
  final List<AdImage> images;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? rejectionReason;
  final bool hasPendingRevision;
  final bool canEdit;
  final bool canSubmit;
  final bool canDelete;
  final bool canPay;
  final bool canRequestRevision;

  const AdModel({
    required this.id,
    required this.title,
    this.description = Bilingual.empty,
    this.status,
    this.statusText = '',
    this.contactPhone = '',
    this.linkUrl = '',
    this.categoryIds = const [],
    this.areaIds = const [],
    this.keywords = const [],
    this.packageId,
    this.packagePriceId,
    this.packageName = Bilingual.empty,
    this.images = const [],
    this.startsAt,
    this.endsAt,
    this.rejectionReason,
    this.hasPendingRevision = false,
    this.canEdit = false,
    this.canSubmit = false,
    this.canDelete = false,
    this.canPay = false,
    this.canRequestRevision = false,
  });

  /// While in review it can be withdrawn (guide: back to draft).
  bool get canWithdraw => status == AdState.pendingReview;

  String? get coverUrl => images.isEmpty ? null : images.first.url;

  factory AdModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final status = read.text(['status']);
    final digits = read
        .text(['contactPhone', 'phone'])
        .replaceAll(RegExp(r'\D'), '');
    final images = <AdImage>[];
    final rawImages = read.any(['images', 'imageUrls']);
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is String) images.add(AdImage(null, item));
        if (item is Map<String, dynamic>) {
          final image = JsonRead(item);
          final url = image.optionalText(['url', 'imageUrl', 'path']);
          if (url != null) images.add(AdImage(image.integer(['id']), url));
        }
      }
    } else {
      final url = read.optionalText(['imageUrl', 'mainImageUrl']);
      if (url != null) images.add(AdImage(null, url));
    }
    final keywords = read.any(['keywords']);
    return AdModel(
      id: read.integer(['id', 'adId']),
      title: Bilingual.read(read, 'title'),
      description: Bilingual.read(read, 'description'),
      status: AdState.parse(status),
      statusText: status,
      contactPhone:
          digits.startsWith('965') && digits.length > 8
              ? digits.substring(3)
              : digits,
      linkUrl: read.text(['linkUrl', 'link']),
      categoryIds: _ids(read, ['categoryIds'], ['categories']),
      areaIds: _ids(read, ['areaIds'], ['areas']),
      keywords: [
        if (keywords is List)
          for (final word in keywords)
            if (word is String) word,
      ],
      packageId: read.integer(['adPackageId', 'packageId']),
      packagePriceId: read.integer(['adPackagePriceId', 'packagePriceId']),
      packageName: Bilingual.read(read, 'packageName', nested: ['package']),
      images: images,
      startsAt: read.kuwaitDate(['startsAt', 'startDate', 'activatedAt']),
      endsAt: read.kuwaitDate(['endsAt', 'endDate', 'expiresAt']),
      rejectionReason: read.optionalText([
        'rejectionReason',
        'rejectionReasonAr',
        'reviewNote',
      ]),
      hasPendingRevision: read.flag(['hasPendingRevision']),
      canEdit: read.flag(['canEdit']),
      canSubmit: read.flag(['canSubmit']),
      canDelete: read.flag(['canDelete']),
      canPay: read.flag(['canPay']),
      canRequestRevision: read.flag(['canRequestRevision']),
    );
  }
}

/// A price of an ad package (`adPackagePriceId`).
class AdPackagePrice {
  final int id;
  final Bilingual name;
  final int? days;
  final double? price;

  const AdPackagePrice({
    required this.id,
    this.name = Bilingual.empty,
    this.days,
    this.price,
  });
}

/// `GET business/ads/packages`: a package with its prices.
class AdPackage {
  final int id;
  final Bilingual name;
  final Bilingual description;
  final List<AdPackagePrice> prices;

  const AdPackage({
    required this.id,
    required this.name,
    this.description = Bilingual.empty,
    this.prices = const [],
  });

  static AdPackage? fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final id = read.integer(['id', 'adPackageId']);
    if (id == null) return null;
    return AdPackage(
      id: id,
      name: Bilingual.read(read, 'name'),
      description: Bilingual.read(read, 'description'),
      prices: [
        for (final price in read.children(['prices', 'packagePrices']))
          if (price.integer(['id']) != null)
            AdPackagePrice(
              id: price.integer(['id'])!,
              name: Bilingual.read(price, 'name'),
              days: price.integer(['durationDays', 'days', 'durationValue']),
              price: price.optionalNumber(['price', 'amount']),
            ),
      ],
    );
  }
}

/// `GET business/ads/{id}/stats`: impressions and clicks day by day, with
/// the totals and the click rate.
class AdStats {
  final int impressions;
  final int clicks;
  final double? clickRate;
  final List<({DateTime? day, int impressions, int clicks})> days;

  const AdStats({
    this.impressions = 0,
    this.clicks = 0,
    this.clickRate,
    this.days = const [],
  });

  factory AdStats.fromJson(Map<String, dynamic>? json) {
    final read = JsonRead(json ?? const {});
    final totals = read.child(['totals', 'summary']) ?? read;
    return AdStats(
      impressions:
          totals.integer(['impressions', 'totalImpressions', 'views']) ?? 0,
      clicks: totals.integer(['clicks', 'totalClicks']) ?? 0,
      clickRate: totals.optionalNumber([
        'clickRate',
        'ctr',
        'clickThroughRate',
      ]),
      days: [
        for (final day in read.children(['daily', 'days', 'items']))
          (
            day: DateTime.tryParse(day.text(['date', 'day'])),
            impressions: day.integer(['impressions', 'views']) ?? 0,
            clicks: day.integer(['clicks']) ?? 0,
          ),
      ],
    );
  }
}
