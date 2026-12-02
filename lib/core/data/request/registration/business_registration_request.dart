import 'dart:io';

import 'package:rafeg/util/api_format.dart';

/// Form (multipart) of `POST public/business-registration`, field names as
/// in Swagger. This app registers service providers only, so the business
/// type is fixed to `ServiceProvider`.
///
/// Before it: `auth/otp/send` with `otpType = Register`; [otpCode] is that
/// code (checked here, there is no verify call). For a service provider the
/// license (number + image) and the owner's civil ID are required.
class BusinessRegistrationRequest {
  static const String businessType = 'ServiceProvider';

  final String ownerFullName;
  final String phoneNumber;
  final String password;
  final String otpCode;
  final String nameAr;
  final String nameEn;
  final String commercialLicenseNumber;
  final String contactPhone;
  final List<int> platformCategoryIds;
  final File? logo;
  final File commercialLicenseFile;
  final File ownerCivilIdFile;

  const BusinessRegistrationRequest({
    required this.ownerFullName,
    required this.phoneNumber,
    required this.password,
    required this.otpCode,
    required this.nameAr,
    required this.nameEn,
    required this.commercialLicenseNumber,
    required this.contactPhone,
    required this.platformCategoryIds,
    this.logo,
    required this.commercialLicenseFile,
    required this.ownerCivilIdFile,
  });

  /// Files are turned into multipart parts by `DioClient`; the category ids
  /// are sent as repeated `PlatformCategoryIds` fields.
  Map<String, dynamic> toForm() => {
    'OwnerFullName': ownerFullName,
    'PhoneNumber': phoneNumber,
    'Password': password,
    'OtpCode': otpCode,
    'NameAr': nameAr,
    'NameEn': nameEn,
    'BusinessType': businessType,
    'CommercialLicenseNumber': commercialLicenseNumber,
    'ContactPhone': contactPhone,
    if (platformCategoryIds.isNotEmpty)
      'PlatformCategoryIds': [for (final id in platformCategoryIds) '$id'],
    if (logo != null) 'Logo': logo,
    'CommercialLicenseFile': commercialLicenseFile,
    'OwnerCivilIdFile': ownerCivilIdFile,
  };
}

/// Form (multipart) of `PUT business/registration`: edit the request and send
/// it again (when rejected or still pending). The files are optional: one
/// that is sent replaces the old. After saving the status returns to
/// `PendingReview`.
class ResubmitRegistrationRequest {
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? commercialLicenseNumber;

  /// The local 8 digits; sent as `965XXXXXXXX`.
  final String contactPhone;
  final String? instagramUrl;
  final String? websiteUrl;
  final List<int> platformCategoryIds;
  final File? logo;
  final File? commercialLicenseFile;
  final File? ownerCivilIdFile;

  const ResubmitRegistrationRequest({
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.commercialLicenseNumber,
    required this.contactPhone,
    this.instagramUrl,
    this.websiteUrl,
    this.platformCategoryIds = const [],
    this.logo,
    this.commercialLicenseFile,
    this.ownerCivilIdFile,
  });

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;

  Map<String, dynamic> toForm() => {
    'NameAr': nameAr,
    'NameEn': nameEn,
    if (_filled(descriptionAr)) 'DescriptionAr': descriptionAr,
    if (_filled(descriptionEn)) 'DescriptionEn': descriptionEn,
    if (_filled(commercialLicenseNumber))
      'CommercialLicenseNumber': commercialLicenseNumber,
    'ContactPhone': ApiFormat.phone(contactPhone),
    if (_filled(instagramUrl)) 'InstagramUrl': instagramUrl,
    if (_filled(websiteUrl)) 'WebsiteUrl': websiteUrl,
    if (platformCategoryIds.isNotEmpty)
      'PlatformCategoryIds': [for (final id in platformCategoryIds) '$id'],
    if (logo != null) 'Logo': logo,
    if (commercialLicenseFile != null)
      'CommercialLicenseFile': commercialLicenseFile,
    if (ownerCivilIdFile != null) 'OwnerCivilIdFile': ownerCivilIdFile,
  };
}
