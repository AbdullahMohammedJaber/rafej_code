import 'dart:io';

import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/util/api_format.dart';

/// The Form of POST / PUT `business/catalog/categories` (PascalCase fields).
class CatalogCategoryRequest {
  final String nameAr;
  final String nameEn;

  /// Null = a main category.
  final int? parentCategoryId;
  final int? sortOrder;
  final File? image;

  /// Edit only: true deletes the current image.
  final bool removeImage;

  const CatalogCategoryRequest({
    required this.nameAr,
    required this.nameEn,
    this.parentCategoryId,
    this.sortOrder,
    this.image,
    this.removeImage = false,
  });

  Map<String, dynamic> toForm() => {
    'NameAr': nameAr,
    'NameEn': nameEn,
    if (parentCategoryId != null) 'ParentCategoryId': parentCategoryId,
    if (sortOrder != null) 'SortOrder': sortOrder,
    if (image != null) 'Image': image,
    if (removeImage) 'RemoveImage': true,
  };
}

/// Swagger `OptionRequest`: one choice of an option group.
class CatalogOptionRequest {
  /// On edit: the existing option's id; null = a new one.
  final int? id;
  final String nameAr;
  final String nameEn;
  final double extraPrice;
  final bool isDefault;
  final int? sortOrder;

  const CatalogOptionRequest({
    this.id,
    required this.nameAr,
    required this.nameEn,
    this.extraPrice = 0,
    this.isDefault = false,
    this.sortOrder,
  });

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'extraPrice': extraPrice,
    'isDefault': isDefault,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

/// Swagger `OptionGroupRequest`: at least one option; `minSelections` 0 =
/// optional.
class CatalogOptionGroupRequest {
  final int? id;
  final String nameAr;
  final String nameEn;
  final int minSelections;
  final int maxSelections;
  final int? sortOrder;
  final List<CatalogOptionRequest> options;

  const CatalogOptionGroupRequest({
    this.id,
    required this.nameAr,
    required this.nameEn,
    this.minSelections = 0,
    this.maxSelections = 1,
    this.sortOrder,
    required this.options,
  });

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'minSelections': minSelections,
    'maxSelections': maxSelections,
    if (sortOrder != null) 'sortOrder': sortOrder,
    'options': [for (final option in options) option.toJson()],
  };
}

/// Swagger `CatalogItemRequest` for a service provider: `durationMinutes` is
/// required for them (5–1440) and `allowStaffSelection` says whether the
/// customer picks the employee. `preparationMinutes` is for restaurants only,
/// so it's never sent. Missing values are left out: the backend answers with
/// its own 400 messages.
class CatalogItemRequest {
  final int? categoryId;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final double? basePrice;
  final int? durationMinutes;
  final bool allowStaffSelection;
  final int? sortOrder;

  /// On edit, the full list: groups/options with an id are edited, new ones
  /// added, missing ones deleted.
  final List<CatalogOptionGroupRequest> optionGroups;

  const CatalogItemRequest({
    this.categoryId,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.basePrice,
    this.durationMinutes,
    this.allowStaffSelection = false,
    this.sortOrder,
    this.optionGroups = const [],
  });

  Map<String, dynamic> toJson() => {
    if (categoryId != null) 'categoryId': categoryId,
    'nameAr': nameAr,
    'nameEn': nameEn,
    if (_filled(descriptionAr)) 'descriptionAr': descriptionAr,
    if (_filled(descriptionEn)) 'descriptionEn': descriptionEn,
    if (basePrice != null) 'basePrice': basePrice,
    if (durationMinutes != null) 'durationMinutes': durationMinutes,
    'allowStaffSelection': allowStaffSelection,
    if (sortOrder != null) 'sortOrder': sortOrder,
    'optionGroups': [for (final group in optionGroups) group.toJson()],
  };

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

/// Swagger `SortOrderRequest` / `CategoryOrderRequest`: `{items: [{id,
/// sortOrder}]}`, built from ids in their new order.
class SortOrderRequest {
  final List<int> ids;

  const SortOrderRequest(this.ids);

  Map<String, dynamic> toJson() => {
    'items': [
      for (final (index, id) in ids.indexed) {'id': id, 'sortOrder': index},
    ],
  };
}

/// Query of `GET business/catalog/items`.
class CatalogItemsQuery {
  final PageQuery page;
  final int? categoryId;
  final bool? isActive;

  const CatalogItemsQuery({
    this.page = const PageQuery(),
    this.categoryId,
    this.isActive,
  });

  CatalogItemsQuery next() => CatalogItemsQuery(
    page: page.next(),
    categoryId: categoryId,
    isActive: isActive,
  );

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (categoryId != null) 'categoryId': categoryId,
    if (isActive != null) 'isActive': isActive,
  };
}

/// Swagger `ItemAvailabilityMode`: a service's availability in one branch.
enum ItemAvailability {
  available('Available'),
  untilEndOfDay('UntilEndOfDay'),
  untilTime('UntilTime'),
  indefinitely('Indefinitely');

  final String value;

  const ItemAvailability(this.value);

  String get labelKey => 'provider.availability.$name';
}

/// Swagger `UpdateAvailabilityRequest` / `BulkAvailabilityRequest`. [until]
/// (Kuwait time, sent in UTC) only with [ItemAvailability.untilTime].
class AvailabilityRequest {
  final ItemAvailability mode;
  final DateTime? until;

  /// Bulk only (1–200 items).
  final List<int> itemIds;

  const AvailabilityRequest(this.mode, {this.until, this.itemIds = const []});

  Map<String, dynamic> toJson() => {
    'mode': mode.value,
    if (mode == ItemAvailability.untilTime && until != null)
      'until': ApiFormat.fromKuwait(until!),
    if (itemIds.isNotEmpty) 'itemIds': itemIds,
  };
}

/// Query of `GET business/branches/{branchId}/items`.
class BranchItemsQuery {
  final PageQuery page;
  final int? categoryId;
  final bool onlyUnavailable;

  const BranchItemsQuery({
    this.page = const PageQuery(),
    this.categoryId,
    this.onlyUnavailable = false,
  });

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (categoryId != null) 'categoryId': categoryId,
    if (onlyUnavailable) 'onlyUnavailable': true,
  };
}
