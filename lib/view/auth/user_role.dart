import 'package:flutter/widgets.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/view/delivery/driver_shell.dart';
import 'package:rafeg/view/professional_services/professional_services_shell.dart';

/// The app's two interfaces (guide section 2), picked from `auth/me` after
/// every login and refresh: a `driverId` → the driver; `business.businessType
/// = ServiceProvider` → the service provider (owner or employee). Any other
/// account (admin, restaurant, store, delivery company, advertiser,
/// customer) has no interface here: "use the web dashboard", then sign out.
enum UserRole {
  provider,
  delivery;

  /// The interface for the loaded `me`. When `me` couldn't load (offline)
  /// the saved login roles keep a business member in the service provider's
  /// interface (permissions stay empty until `me` loads, so nothing can be
  /// done there).
  static UserRole? get current {
    final me = HelperAuth.me;
    if (me != null) {
      if (me.driverId != null) return delivery;
      if (me.business?.businessType == 'ServiceProvider') return provider;
      return null;
    }
    // Login roles (real samples): `Driver`, `BusinessMember`.
    final roles = HelperAuth.roles;
    if (roles.contains('Driver')) return delivery;
    return roles.contains('BusinessMember') ? provider : null;
  }

  /// The role's main screen, or null while it isn't implemented.
  Widget? get home => switch (this) {
    UserRole.provider => const ProfessionalServicesShell(),
    UserRole.delivery => const DriverShell(),
  };
}
