import 'package:rafeg/core/data/response/paged_response.dart';

/// Swagger `CreateAdRequest` / `UpdateAdRequest` (JSON). Required: titles
/// (150), descriptions (1000), `categoryIds`, `adPackageId`,
/// `adPackagePriceId`; a contact phone (20) or a link (500) is needed
/// (guide); `areaIds` empty = all of Kuwait; `keywords` optional.
/// The revision request (`POST {id}/revision`) is the same without the
/// package (`toJson(withPackage: false)`).
class AdRequest {
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;

  /// The local 8 digits, sent as `965XXXXXXXX`; empty = none.
  final String contactPhone;
  final String linkUrl;
  final List<int> categoryIds;
  final List<int> areaIds;
  final List<String> keywords;
  final int? packageId;
  final int? packagePriceId;

  const AdRequest({
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    this.contactPhone = '',
    this.linkUrl = '',
    this.categoryIds = const [],
    this.areaIds = const [],
    this.keywords = const [],
    this.packageId,
    this.packagePriceId,
  });

  Map<String, dynamic> toJson({bool withPackage = true}) => {
    'titleAr': titleAr,
    'titleEn': titleEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'contactPhone':
        contactPhone.trim().isEmpty ? null : '965${contactPhone.trim()}',
    'linkUrl': linkUrl.trim().isEmpty ? null : linkUrl.trim(),
    'categoryIds': categoryIds,
    'areaIds': areaIds,
    'keywords': keywords,
    if (withPackage) 'adPackageId': packageId,
    if (withPackage) 'adPackagePriceId': packagePriceId,
  };
}

/// Query of `GET business/ads`.
class AdsQuery {
  final PageQuery page;
  final String? status;

  const AdsQuery({this.page = const PageQuery(), this.status});

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (status != null) 'status': status,
  };
}
