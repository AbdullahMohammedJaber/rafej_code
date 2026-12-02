/// `data` of `GET auth/me` (real sample from the test server):
///
/// ```json
/// {userId, fullName, phoneNumber, roles: ["BusinessMember"], platformRole,
///  business: {id, nameAr, nameEn, businessType, status, logoUrl},
///  staffRole: "Owner", branchId, driverId, mustChangePassword,
///  permissions: []}
/// ```
///
/// Kept in memory only ([HelperAuth.me]): status and permissions can change,
/// so it's fetched again on app open, after login and after every refresh.
class MeResponse {
  final String? userId;
  final String? fullName;
  final String? phoneNumber;
  final List<String> roles;
  final String? platformRole;
  final MeBusiness? business;

  /// The role inside the business, e.g. `Owner`.
  final String? staffRole;

  /// The employee's branch (employees see only their own branch).
  final int? branchId;
  final int? driverId;
  final bool mustChangePassword;

  /// Used to show or hide pages and buttons.
  final List<String> permissions;

  const MeResponse({
    this.userId,
    this.fullName,
    this.phoneNumber,
    this.roles = const [],
    this.platformRole,
    this.business,
    this.staffRole,
    this.branchId,
    this.driverId,
    this.mustChangePassword = false,
    this.permissions = const [],
  });

  bool hasPermission(String permission) => permissions.contains(permission);

  /// [json] is either the whole envelope `{success, ..., data}` or its `data`.
  factory MeResponse.fromJson(Map<String, dynamic> json) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
    final business = data['business'];
    return MeResponse(
      userId: _str(data['userId']),
      fullName: _str(data['fullName']),
      phoneNumber: _str(data['phoneNumber']),
      roles: _strings(data['roles']),
      platformRole: _str(data['platformRole']),
      business:
          business is Map<String, dynamic>
              ? MeBusiness.fromJson(business)
              : null,
      staffRole: _str(data['staffRole']),
      branchId: _int(data['branchId']),
      driverId: _int(data['driverId']),
      mustChangePassword: data['mustChangePassword'] == true,
      permissions: _strings(data['permissions']),
    );
  }
}

/// The user's business in [MeResponse].
class MeBusiness {
  final int? id;
  final String? nameAr;
  final String? nameEn;

  /// `ServiceProvider` in this app.
  final String? businessType;

  /// `PendingReview` | `Approved` | `Rejected` | `Suspended`.
  final String? status;
  final String? logoUrl;

  const MeBusiness({
    this.id,
    this.nameAr,
    this.nameEn,
    this.businessType,
    this.status,
    this.logoUrl,
  });

  bool get isPendingReview => status == 'PendingReview';

  /// Rejected by the admin: the owner edits and resubmits (Eng. Ola).
  bool get isRejected => status == 'Rejected';

  /// Suspended: the member sees only "your business is suspended" + logout
  /// (Eng. Ola).
  bool get isSuspended => status == 'Suspended';

  String? name(String languageCode) =>
      languageCode == 'ar' ? (nameAr ?? nameEn) : (nameEn ?? nameAr);

  factory MeBusiness.fromJson(Map<String, dynamic> json) => MeBusiness(
    id: _int(json['id']),
    nameAr: _str(json['nameAr']),
    nameEn: _str(json['nameEn']),
    businessType: _str(json['businessType']),
    status: _str(json['status']),
    logoUrl: _str(json['logoUrl']),
  );
}

String? _str(dynamic value) =>
    value == null || '$value'.isEmpty ? null : '$value';

int? _int(dynamic value) =>
    value is int ? value : int.tryParse('${value ?? ''}');

List<String> _strings(dynamic value) =>
    value is List ? value.map((e) => '$e').toList() : const [];
