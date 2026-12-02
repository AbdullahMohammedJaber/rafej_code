import 'package:rafeg/core/data/response/json_read.dart';

/// `GET business/registration`: the owner's request, its status and data.
///
/// UNCONFIRMED keys (no sample yet): mostly the PUT form's own names in
/// camelCase. Fix them from the first real response in the debug log.
class RegistrationInfo {
  /// `PendingReview` | `Approved` | `Rejected` | `Suspended`.
  final String status;
  final String? rejectionReason;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final String commercialLicenseNumber;

  /// The local 8 digits (the `965` prefix removed).
  final String contactPhone;
  final String instagramUrl;
  final String websiteUrl;
  final List<int> platformCategoryIds;
  final String? logoUrl;

  const RegistrationInfo({
    required this.status,
    this.rejectionReason,
    this.nameAr = '',
    this.nameEn = '',
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.commercialLicenseNumber = '',
    this.contactPhone = '',
    this.instagramUrl = '',
    this.websiteUrl = '',
    this.platformCategoryIds = const [],
    this.logoUrl,
  });

  bool get isRejected => status == 'Rejected';

  factory RegistrationInfo.fromJson(Map<String, dynamic> json) {
    // The business may come nested (`{status, business: {...}}`).
    final read = JsonRead(json);
    final business =
        read.child(['business', 'request', 'registration']) ?? read;
    final phone = business
        .text(['contactPhone', 'phoneNumber'])
        .replaceAll(RegExp(r'\D'), '');
    final ids = business.any(['platformCategoryIds', 'categoryIds']);
    return RegistrationInfo(
      status: read.text([
        'status',
        'registrationStatus',
      ], business.text(['status'])),
      rejectionReason:
          read.optionalText(['rejectionReason', 'rejectReason', 'reason']) ??
          business.optionalText(['rejectionReason', 'rejectReason']),
      nameAr: business.text(['nameAr']),
      nameEn: business.text(['nameEn']),
      descriptionAr: business.text(['descriptionAr']),
      descriptionEn: business.text(['descriptionEn']),
      commercialLicenseNumber: business.text(['commercialLicenseNumber']),
      contactPhone: phone.startsWith('965') ? phone.substring(3) : phone,
      instagramUrl: business.text(['instagramUrl']),
      websiteUrl: business.text(['websiteUrl']),
      platformCategoryIds:
          ids is List
              ? [
                for (final id in ids)
                  if (id is num) id.toInt(),
              ]
              : [
                for (final category in business.children([
                  'platformCategories',
                  'categories',
                ]))
                  if (category.integer(['id']) case final id?) id,
              ],
      logoUrl: business.optionalText(['logoUrl']),
    );
  }
}
