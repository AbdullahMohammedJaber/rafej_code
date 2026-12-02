/// An item of `GET public/platform-categories` (shape taken from the test
/// server): `{id, nameAr, nameEn, businessType, iconUrl}`.
class PlatformCategory {
  final int id;
  final String nameAr;
  final String nameEn;
  final String? businessType;
  final String? iconUrl;

  const PlatformCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.businessType,
    this.iconUrl,
  });

  /// The name in the app language.
  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  factory PlatformCategory.fromJson(Map<String, dynamic> json) {
    return PlatformCategory(
      id: json['id'] is int ? json['id'] as int : int.parse('${json['id']}'),
      nameAr: '${json['nameAr'] ?? ''}',
      nameEn: '${json['nameEn'] ?? ''}',
      businessType: json['businessType'] as String?,
      iconUrl: json['iconUrl'] as String?,
    );
  }

  /// `data` of the envelope: a plain list.
  static List<PlatformCategory> listFromJson(dynamic json) {
    final data = json is Map ? json['data'] : json;
    return [
      for (final item in (data as List? ?? const []))
        if (item is Map<String, dynamic>) PlatformCategory.fromJson(item),
    ];
  }
}
