import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/plans_page.dart';

/// Asks the owner to pick a plan when the backend refuses a request because
/// the business has no active subscription (409; the backend decides when,
/// from any screen: Eng. Ola). Wired in `main` through
/// `DioClient.onSubscriptionRequired`.
///
/// Only a user with `ManageSubscription` gets the dialog; anyone else just
/// sees the backend's message on the screen that made the request.
class SubscriptionGate {
  SubscriptionGate._();

  static bool _showing = false;

  static void show(String message) {
    if (_showing || !HelperAuth.can(BusinessPermission.manageSubscription)) {
      return;
    }
    final context = NavigationService.navigatorKey.currentContext;
    if (context == null) return;
    _showing = true;
    showAppDialog<void>(
      context: context,
      builder: (dialogContext) => _GateDialog(message: message),
    ).whenComplete(() => _showing = false);
  }
}

class _GateDialog extends StatelessWidget {
  final String message;

  const _GateDialog({required this.message});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.crown,
                size: 30,
                color: AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'subscription.gate.title'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            message.isNotEmpty ? message : 'subscription.none_note'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              13,
              color: AppColors.muted,
              lineHeight: 21,
            ),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: 'subscription.choose_plan'.tr(),
            onTap: () {
              Navigator.of(context).pop();
              final root = NavigationService.navigatorKey.currentContext;
              if (root != null) To(root, const PlansPage());
            },
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'subscription.gate.later'.tr(),
              style: AppTextStyles.cairo(13, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
