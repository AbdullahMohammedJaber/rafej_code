import 'package:flutter/foundation.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';

/// The business's plan state from `GET business/limits` (any member),
/// shared by the shell (sends an owner without a subscription to the plans)
/// and the home screen (plan status card).
///
/// Eng. Ola: after approval the owner must pick a plan at once; without an
/// active subscription nothing can be added. `limits.hasActiveSubscription`
/// is the check.
class SubscriptionStatus {
  SubscriptionStatus._();

  /// null until loaded (or when the last load failed with nothing before).
  static final limits = ValueNotifier<LimitsOverview?>(null);

  /// True only when the backend said so (`hasActiveSubscription: false`).
  static bool get missing => limits.value?.hasActiveSubscription == false;

  /// Reloads; keeps the last value on failure.
  static Future<void> refresh() async {
    final result = await UserCaseState().subscriptionUseCase.limits();
    if (result.isSuccess) limits.value = LimitsOverview.fromJson(result.data);
  }

  /// On logout, so another account never sees this one's state.
  static void clear() => limits.value = null;

  /// Whether the add button of a limit [type] (`LimitType`) shows: hidden
  /// when the business has no active subscription or the limit says
  /// `canAdd = false` (guide section 14; the backend answers 409 anyway).
  /// True while the limits aren't loaded or the type isn't in them.
  static bool canAdd(String type) {
    final overview = limits.value;
    if (overview == null) return true;
    if (overview.hasActiveSubscription == false) return false;
    for (final limit in overview.limits) {
      if (limit.type == type) return limit.canAdd;
    }
    return true;
  }
}

/// The plan limit types (CONFIRMED from `public/plans` for a service
/// provider) matched to the add buttons they gate (guide section 14).
class LimitType {
  LimitType._();

  static const branches = 'Branches';
  static const staff = 'Staff';
  static const catalogItems = 'CatalogItems';
  static const activeOffers = 'ActiveOffers';
  static const serviceStaff = 'ServiceStaff';
}
