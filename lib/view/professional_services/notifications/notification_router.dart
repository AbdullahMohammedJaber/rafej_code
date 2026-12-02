import 'package:flutter/widgets.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/professional_services/ads/ads_page.dart';
import 'package:rafeg/view/professional_services/bookings/bookings_page.dart';
import 'package:rafeg/view/professional_services/complaints/complaints_page.dart';
import 'package:rafeg/view/professional_services/subscription/subscription_page.dart';

/// What the app does with a notification (guide section 5, by `eventType` +
/// `referenceId`). The notification only alerts: each screen loads its own
/// data from its endpoint.
///
/// - [open]: the user tapped it (in the list, or a push from the system
///   tray): open the screen it is about. Events without a screen (or without
///   the permission) just stay where they are.
/// - [onReceived]: a push arrived while the app is open. Only the events that
///   change the whole session act here; the open screens refresh themselves
///   through `PushNotifications.events`.
class NotificationRouter {
  NotificationRouter._();

  /// The driver's interface handles its own events (`DeliveryOffer`,
  /// `DeliveryCancelled`); set by the driver's shell while it's open.
  static Future<void> Function(AppNotification item)? driverHandler;

  /// The admin's decision on the business (`BusinessApproved`,
  /// `BusinessRejected`, `BusinessSuspended`, `BusinessReactivated`).
  static bool isBusinessEvent(String type) => type.startsWith('Business');

  static Future<void> open(BuildContext context, AppNotification item) async {
    final type = item.eventType;
    final id = item.referenceId;

    if (driverHandler != null) {
      await driverHandler!(item);
      return;
    }

    if (isBusinessEvent(type)) {
      await _reloadSession();
      return;
    }
    if (!context.mounted) return;
    if (type.contains('Booking') &&
        HelperAuth.can(BusinessPermission.manageBookings)) {
      await To(context, const BookingsPage(standalone: true));
    } else if (type.startsWith('Subscription') &&
        HelperAuth.can(BusinessPermission.manageSubscription)) {
      await To(context, const SubscriptionPage());
    } else if (type.startsWith('Ad') &&
        id != null &&
        HelperAuth.can(BusinessPermission.manageAds)) {
      await To(context, AdDetailsPage(id: id));
    } else if (type.startsWith('Complaint') && id != null) {
      await To(context, ComplaintDetailsPage(id: id));
    }
  }

  /// A push received with the app in the foreground. The guide's
  /// "refresh, then `me`, then rebuild by status" for the business events:
  /// e.g. the "under review" page moves on by itself once approved.
  static Future<void> onReceived(AppNotification item) async {
    if (driverHandler == null && isBusinessEvent(item.eventType)) {
      await _reloadSession();
    }
  }

  static Future<void>? _reloading;

  /// Refresh (new permissions and status in the token), reload `me`, then
  /// rebuild from [SessionRouter.resume]. Two pushes in a row share one run.
  static Future<void> _reloadSession() {
    return _reloading ??= () async {
      try {
        await DioClient().renewSession();
        await UserCaseState().authUseCase.me();
        if (HelperAuth.isLoggedIn && HelperAuth.me != null) {
          toRemoveAll(SessionRouter.resume());
        }
      } finally {
        _reloading = null;
      }
    }();
  }
}
