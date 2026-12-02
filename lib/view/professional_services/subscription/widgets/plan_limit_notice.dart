import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/subscription/plans_page.dart';

/// Rebuilds [builder] whenever `business/limits` reloads, with the add
/// rule for [types] (`SubscriptionLimits.canAdd`). Loads the limits once if
/// they aren't yet.
class LimitsBuilder extends StatefulWidget {
  final Widget Function(BuildContext context) builder;

  const LimitsBuilder({super.key, required this.builder});

  @override
  State<LimitsBuilder> createState() => _LimitsBuilderState();
}

class _LimitsBuilderState extends State<LimitsBuilder> {
  @override
  void initState() {
    super.initState();
    if (SubscriptionStatus.limits.value == null) SubscriptionStatus.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LimitsOverview?>(
      valueListenable: SubscriptionStatus.limits,
      builder: (context, _, __) => widget.builder(context),
    );
  }
}

/// "Plan limit reached, upgrade your plan" (guide section 14), shown in
/// place of a hidden add button. The owner (`ManageSubscription`) gets a
/// button to the plans; the others are told to ask the owner.
class PlanLimitNotice extends StatelessWidget {
  final EdgeInsets padding;

  const PlanLimitNotice({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(15, 12, 15, 0),
  });

  @override
  Widget build(BuildContext context) {
    final owner = HelperAuth.can(BusinessPermission.manageSubscription);
    final noPlan = SubscriptionStatus.missing;
    return Padding(
      padding: padding,
      child: Pressable(
        onTap: () async {
          if (!owner) return;
          await To(context, PlansPage(required: noPlan));
          SubscriptionStatus.refresh();
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.crown,
                size: 18,
                color: AppColors.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  noPlan
                      ? (owner
                              ? 'subscription.required_note'
                              : 'dashboard.home.no_plan_staff')
                          .tr()
                      : (owner
                              ? 'subscription.limit_reached'
                              : 'subscription.limit_reached_staff')
                          .tr(),
                  style: AppTextStyles.cairo(
                    11.5,
                    weight: FontWeight.w600,
                    color: AppColors.ink,
                    lineHeight: 18,
                  ),
                ),
              ),
              if (owner) ...[
                const SizedBox(width: 8),
                Text(
                  'subscription.upgrade'.tr(),
                  style: AppTextStyles.cairo(
                    11.5,
                    weight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
