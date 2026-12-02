import 'package:rafeg/core/data/response/json_read.dart';

/// A catalog category from `GET business/catalog/categories` (a tree: main
/// categories with their sub-categories and item counts).
///
/// UNCONFIRMED keys (no sample yet): mostly `CatalogCategoryRequest`'s own
/// names. Fix them from the first real response in the debug log.
class CatalogCategoryModel {
  final int? id;
  final String nameAr;
  final String nameEn;
  final bool isActive;
  final List<CatalogCategoryModel> children;

  /// The guide: the tree comes "with item counts"; a category can only be
  /// deleted when empty (the backend decides).
  final int? itemsCount;
  final String? imageUrl;

  const CatalogCategoryModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.isActive = true,
    this.children = const [],
    this.itemsCount,
    this.imageUrl,
  });

  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  factory CatalogCategoryModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    return CatalogCategoryModel(
      id: read.integer(['id', 'categoryId']),
      nameAr: read.text(['nameAr', 'name']),
      nameEn: read.text(['nameEn', 'name']),
      isActive: read.flag(['isActive', 'active'], true),
      itemsCount: read.integer(['itemsCount', 'itemCount', 'itemsTotal']),
      imageUrl: read.optionalText(['imageUrl', 'image']),
      children: [
        for (final child in read.children([
          'children',
          'subCategories',
          'subcategories',
        ]))
          CatalogCategoryModel.fromJson(child.map),
      ],
    );
  }

  /// The tree as a flat list in display order, each sub-category labelled
  /// `Main › Sub`. Only categories with an id can be picked.
  static List<({int id, String label})> flatten(
    List<CatalogCategoryModel> tree,
    String languageCode, [
    String prefix = '',
  ]) => [
    for (final category in tree) ...[
      if (category.id != null)
        (id: category.id!, label: '$prefix${category.name(languageCode)}'),
      ...flatten(
        category.children,
        languageCode,
        '$prefix${category.name(languageCode)} › ',
      ),
    ],
  ];
}
