/// `data` of `auth/login` (and `auth/refresh`), as returned by the test
/// server:
/// `{accessToken, accessTokenExpiresAt, refreshToken, fullName, roles: [..],
///   mustChangePassword}`.
///
/// The access token lasts 30 minutes, the refresh token 30 days. Every
/// refresh returns a new refresh token and the old one stops working.
/// [roles] picks the interface (`BusinessMember` → service provider); the
/// permissions come from `auth/me`.
///
/// The raw `data` map is kept in [raw] and persisted, so fields the backend
/// adds later can be read without a migration.
class AuthResponse {
  final String? accessToken;
  final String? refreshToken;
  final String? fullName;

  /// The account's roles, e.g. `["BusinessMember"]`.
  final List<String> roles;

  /// Employees and drivers must change their password on their first login
  /// (`auth/change-password`) before anything else.
  final bool mustChangePassword;
  final Map<String, dynamic> raw;

  AuthResponse({
    this.accessToken,
    this.refreshToken,
    this.fullName,
    this.roles = const [],
    this.mustChangePassword = false,
    this.raw = const {},
  });

  /// [json] is either the whole envelope `{success, ..., data}` or its `data`.
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    String? str(dynamic value) =>
        value == null || '$value'.isEmpty ? null : '$value';

    final roles = data['roles'];
    return AuthResponse(
      accessToken: str(data['accessToken']),
      refreshToken: str(data['refreshToken']),
      fullName: str(data['fullName']),
      roles: roles is List ? roles.map((e) => '$e').toList() : const [],
      mustChangePassword: data['mustChangePassword'] == true,
      raw: data,
    );
  }
}
