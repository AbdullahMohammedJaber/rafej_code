/// `public/areas`: a governorate with its areas (shape taken from the test
/// server: `[{id, nameAr, nameEn, areas: [{id, nameAr, nameEn}]}]`).
class Governorate {
  final int id;
  final String nameAr;
  final String nameEn;
  final List<Area> areas;

  const Governorate({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.areas,
  });

  /// The name in the app language.
  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  factory Governorate.fromJson(Map<String, dynamic> json) => Governorate(
    id: (json['id'] as num?)?.toInt() ?? 0,
    nameAr: '${json['nameAr'] ?? ''}',
    nameEn: '${json['nameEn'] ?? ''}',
    areas: [
      for (final item in (json['areas'] as List? ?? const []))
        if (item is Map<String, dynamic>) Area.fromJson(item),
    ],
  );

  /// `data` of the envelope: a plain list.
  static List<Governorate> listFromJson(dynamic json) {
    final data = json is Map ? json['data'] : json;
    return [
      for (final item in (data as List? ?? const []))
        if (item is Map<String, dynamic>) Governorate.fromJson(item),
    ];
  }
}

class Area {
  final int id;
  final String nameAr;
  final String nameEn;

  const Area({required this.id, required this.nameAr, required this.nameEn});

  /// The name in the app language.
  String name(String languageCode) =>
      languageCode == 'en' && nameEn.isNotEmpty ? nameEn : nameAr;

  factory Area.fromJson(Map<String, dynamic> json) => Area(
    id: (json['id'] as num?)?.toInt() ?? 0,
    nameAr: '${json['nameAr'] ?? ''}',
    nameEn: '${json['nameEn'] ?? ''}',
  );
}
