import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';

/// A team member from `GET business/staff` (paged).
///
/// CONFIRMED (real sample): `{id, userId, fullName, phoneNumber, staffRole,
/// branchId, branchNameAr, branchNameEn, isActive, mustChangePassword,
/// isLocked, createdAt, linkedExistingAccount}`.
class EmployeeModel {
  final int? id;
  final String? userId;
  final String name;
  final StaffRole? role;

  /// The role as the backend sent it, when it isn't a known [StaffRole].
  final String roleText;

  /// `965XXXXXXXX`, digits only.
  final String? phone;
  final int? branchId;
  final String? branchNameAr;
  final String? branchNameEn;
  final bool isActive;

  /// Hasn't changed the temporary password yet.
  final bool mustChangePassword;
  final bool isLocked;
  final DateTime? createdAt;

  const EmployeeModel({
    required this.id,
    required this.name,
    this.userId,
    this.role,
    this.roleText = '',
    this.phone,
    this.branchId,
    this.branchNameAr,
    this.branchNameEn,
    this.isActive = true,
    this.mustChangePassword = false,
    this.isLocked = false,
    this.createdAt,
  });

  /// The branch name in the UI language, or null for a business-wide role.
  String? branch(String languageCode) =>
      languageCode == 'ar'
          ? (branchNameAr ?? branchNameEn)
          : (branchNameEn ?? branchNameAr);

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final role = read.text(['staffRole']);
    return EmployeeModel(
      id: read.integer(['id']),
      userId: read.optionalText(['userId']),
      name: read.text(['fullName']),
      role: StaffRole.parse(role),
      roleText: role,
      phone: read.optionalText(['phoneNumber']),
      branchId: read.integer(['branchId']),
      branchNameAr: read.optionalText(['branchNameAr']),
      branchNameEn: read.optionalText(['branchNameEn']),
      isActive: read.flag(['isActive'], true),
      mustChangePassword: read.flag(['mustChangePassword']),
      isLocked: read.flag(['isLocked']),
      createdAt: read.kuwaitDate(['createdAt']),
    );
  }
}
