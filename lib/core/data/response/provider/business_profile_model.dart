import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';

/// `GET business/profile` (any member).
///
/// UNCONFIRMED keys: the candidates are the PUT form's names in camelCase
/// (`BusinessProfileRequest`). [readable] guards the edit form: without
/// the names the form would start empty and saving would erase the data.
class BusinessProfileModel {
  final Bilingual name;
  final Bilingual description;

  /// The local 8 digits (without 965).
  final String contactPhone;
  final String instagramUrl;
  final String websiteUrl;
  final List<int> categoryIds;
  final List<Bilingual> categoryNames;
  final String? logoUrl;
  final String? coverUrl;
  final String? licenseNumber;

  const BusinessProfileModel({
    required this.name,
    this.description = Bilingual.empty,
    this.contactPhone = '',
    this.instagramUrl = '',
    this.websiteUrl = '',
    this.categoryIds = const [],
    this.categoryNames = const [],
    this.logoUrl,
    this.coverUrl,
    this.licenseNumber,
  });

  /// Both names were read: the edit form can start from real values.
  bool get readable => name.ar.isNotEmpty && name.en.isNotEmpty;

  factory BusinessProfileModel.fromJson(Map<String, dynamic>? json) {
    final read = JsonRead(json ?? const {});
    final digits = read
        .text(['contactPhone', 'phone', 'phoneNumber'])
        .replaceAll(RegExp(r'\D'), '');
    final categories = read.children(['platformCategories', 'categories']);
    final ids = read.any(['platformCategoryIds', 'categoryIds']);
    return BusinessProfileModel(
      name: Bilingual.read(read, 'name'),
      description: Bilingual.read(read, 'description'),
      contactPhone:
          digits.startsWith('965') && digits.length > 8
              ? digits.substring(3)
              : digits,
      instagramUrl: read.text(['instagramUrl', 'instagram']),
      websiteUrl: read.text(['websiteUrl', 'website']),
      categoryIds: [
        if (ids is List)
          for (final id in ids)
            if (id is int) id,
        if (ids is! List)
          for (final category in categories)
            if (category.integer(['id', 'platformCategoryId']) != null)
              category.integer(['id', 'platformCategoryId'])!,
      ],
      categoryNames: [
        for (final category in categories) Bilingual.read(category, 'name'),
      ],
      logoUrl: read.optionalText(['logoUrl', 'logo']),
      coverUrl: read.optionalText(['coverUrl', 'coverImageUrl', 'cover']),
      licenseNumber: read.optionalText(['commercialLicenseNumber']),
    );
  }
}
