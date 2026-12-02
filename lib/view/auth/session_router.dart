import 'package:flutter/widgets.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/view/auth/business_suspended_page.dart';
import 'package:rafeg/view/auth/account_unavailable_page.dart';
import 'package:rafeg/view/auth/change_password_page.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/auth/register/registration_submitted_page.dart';
import 'package:rafeg/view/auth/session_loading_page.dart';
import 'package:rafeg/view/auth/user_role.dart';
import 'package:rafeg/view/delivery/account/driver_password_page.dart';

/// Where the app goes for the current session: on start, after login and
/// after a required password change.
class SessionRouter {
  SessionRouter._();

  /// The first screen when the app opens. With a saved session, `auth/me`
  /// is loaded first ([SessionLoadingPage]), which then calls [resume].
  static Widget start() {
    if (!HelperAuth.isLoggedIn) return const LoginPage();
    if (HelperAuth.me == null) return const SessionLoadingPage();
    return resume();
  }

  /// A saved session once `auth/me` has loaded (a failed `me` goes back to
  /// the login page instead).
  static Widget resume() {
    if (HelperAuth.mustChangePassword) return _forcedPasswordChange();
    return home();
  }

  /// Right after a successful login (`auth/me` was loaded with it).
  /// [password] is the one just typed, so a required change doesn't ask for
  /// it again.
  static Widget afterLogin({required String password}) {
    if (HelperAuth.mustChangePassword) {
      return _forcedPasswordChange(password);
    }
    return home();
  }

  /// The first-login change: the driver has their own design (Figma
  /// `2469:752`).
  static Widget _forcedPasswordChange([String? password]) {
    if (UserRole.current == UserRole.delivery) {
      return DriverPasswordPage(forced: true, currentPassword: password);
    }
    return ChangePasswordPage(forced: true, currentPassword: password);
  }

  /// The user's interface from `auth/me` ([UserRole.current]): a service
  /// provider's business → its interface; any other account → "web only"
  /// and sign out (guide section 2). A
  /// business still under review gets the "under review" page. An account
  /// without an interface in the app yet (the driver for now) gets a
  /// holding page. A rejected business gets the same page with the reason
  /// and "edit and resubmit"; a suspended one only "suspended" + logout
  /// (both decided by Eng. Ola).
  static Widget home() {
    final role = UserRole.current;
    final business = HelperAuth.me?.business;
    if (role == UserRole.provider && business?.isSuspended == true) {
      return const BusinessSuspendedPage();
    }
    if (role == UserRole.provider &&
        (business?.isPendingReview == true || business?.isRejected == true)) {
      return const RegistrationSubmittedPage();
    }
    if (role == null) return const AccountUnavailablePage(webOnly: true);
    return role.home ?? const AccountUnavailablePage();
  }
}
