import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';

/// A service = a catalog item from `GET business/catalog/items`.
///
/// UNCONFIRMED keys (no sample yet): mostly `CatalogItemRequest`'s own
/// names. Fix them from the first real response in the debug log. No
/// discount here: discounts are offers.
class ServiceModel {
  final int? id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final double price;
  final int? durationMinutes;
  final bool isActive;
  final String? category;
  final String? imageUrl;

  const ServiceModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    required this.price,
    this.durationMinutes,
    required this.isActive,
    this.category,
    this.imageUrl,
  });

  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  String description(String languageCode) =>
      languageCode == 'en' && descriptionEn.isNotEmpty
          ? descriptionEn
          : descriptionAr;

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return ServiceModel(
      id: read.integer(['id', 'itemId', 'catalogItemId']),
      nameAr: read.text(['nameAr', 'name']),
      nameEn: read.text(['nameEn', 'name']),
      descriptionAr: read.text(['descriptionAr', 'description']),
      descriptionEn: read.text(['descriptionEn', 'description']),
      price: read.number(['basePrice', 'price']),
      durationMinutes: read.integer(['durationMinutes', 'duration']),
      isActive: read.flag(['isActive', 'active'], true),
      category: read.optionalText([
        'categoryNameAr',
        'categoryName',
        'category',
      ]),
      imageUrl: read.optionalText(['mainImageUrl', 'imageUrl', 'image']),
    );
  }
}

/// The full service from `GET business/catalog/items/{id}` (with images and
/// option groups), for the edit form.
///
/// UNCONFIRMED keys: the request's names (`CatalogItemRequest`); option
/// groups and options keep their `id`, so PUT edits them instead of
/// replacing them.
class ServiceDetails {
  final ServiceModel service;
  final int? categoryId;
  final bool allowStaffSelection;
  final List<CatalogOptionGroupRequest> optionGroups;
  final List<({int? id, String url})> images;

  const ServiceDetails({
    required this.service,
    this.categoryId,
    this.allowStaffSelection = false,
    this.optionGroups = const [],
    this.images = const [],
  });

  /// Both names were read: the form can start from real values.
  bool get readable => service.nameAr.isNotEmpty && service.nameEn.isNotEmpty;

  factory ServiceDetails.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final images = <({int? id, String url})>[];
    final rawImages = read.any(['images', 'imageUrls']);
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is String) images.add((id: null, url: item));
        if (item is Map<String, dynamic>) {
          final image = JsonRead(item);
          final url = image.optionalText(['url', 'imageUrl', 'path']);
          if (url != null) images.add((id: image.integer(['id']), url: url));
        }
      }
    }
    return ServiceDetails(
      service: ServiceModel.fromJson(json),
      categoryId:
          read.integer(['categoryId']) ??
          read.child(['category'])?.integer(['id']),
      allowStaffSelection: read.flag(['allowStaffSelection']),
      optionGroups: [
        for (final group in read.children(['optionGroups', 'groups']))
          CatalogOptionGroupRequest(
            id: group.integer(['id']),
            nameAr: group.text(['nameAr', 'name']),
            nameEn: group.text(['nameEn', 'name']),
            minSelections: group.integer(['minSelections']) ?? 0,
            maxSelections: group.integer(['maxSelections']) ?? 1,
            sortOrder: group.integer(['sortOrder']),
            options: [
              for (final option in group.children(['options']))
                CatalogOptionRequest(
                  id: option.integer(['id']),
                  nameAr: option.text(['nameAr', 'name']),
                  nameEn: option.text(['nameEn', 'name']),
                  extraPrice: option.number(['extraPrice', 'price']),
                  isDefault: option.flag(['isDefault']),
                  sortOrder: option.integer(['sortOrder']),
                ),
            ],
          ),
      ],
      images: images,
    );
  }
}
