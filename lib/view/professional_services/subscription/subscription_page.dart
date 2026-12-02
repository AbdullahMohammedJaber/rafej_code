import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/add_ons_page.dart';
import 'package:rafeg/view/professional_services/subscription/payment_page.dart';
import 'package:rafeg/view/professional_services/subscription/plans_page.dart';
import 'package:rafeg/view/professional_services/subscription/subscription_history_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

typedef _OverviewCubit = DataCubit<SubscriptionOverview>;
typedef _LimitsCubit = DataCubit<LimitsOverview>;

/// "اشتراكي" (profile menu, `ManageSubscription`): the current subscription
/// as the web's "معلومات الاشتراك" card, the request awaiting payment, the
/// scheduled downgrade (cancellable), the plan limits (`business/limits`)
/// and the way to the plans, add-ons and history.
class SubscriptionPage extends StatelessWidget {
  const SubscriptionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final useCase = UserCaseState().subscriptionUseCase;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create:
              (_) => _OverviewCubit(
                fetch: useCase.subscription,
                parse:
                    (data) =>
                        SubscriptionOverview.fromJson(JsonRead.object(data)),
              ),
        ),
        BlocProvider(
          create:
              (_) => _LimitsCubit(
                fetch: useCase.limits,
                parse: LimitsOverview.fromJson,
              ),
        ),
      ],
      child: const _SubscriptionView(),
    );
  }
}

class _SubscriptionView extends StatelessWidget {
  const _SubscriptionView();

  Future<void> _reload(BuildContext context) async {
    final limits = context.read<_LimitsCubit>();
    await context.read<_OverviewCubit>().load();
    await limits.load();
  }

  /// Opens a page, then reloads (a plan change, a purchase or a payment may
  /// have happened there).
  Future<void> _open(BuildContext context, Widget page) async {
    await To(context, page);
    if (context.mounted) _reload(context);
  }

  Future<void> _cancelScheduled(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'subscription.scheduled.cancel'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Text(
              'subscription.scheduled.cancel_confirm'.tr(),
              style: AppTextStyles.cairo(13.2, color: AppColors.muted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  'subscription.keep'.tr(),
                  style: AppTextStyles.cairo(13.2, color: AppColors.muted),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  'subscription.scheduled.cancel'.tr(),
                  style: AppTextStyles.cairo(
                    13.2,
                    weight: FontWeight.w700,
                    color: AppColors.redDeep,
                  ),
                ),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted) return;
    showBoatToast();
    final result = await UserCaseState().subscriptionUseCase.cancelScheduled();
    closeAllLoading();
    showMessage(
      result.isSuccess
          ? (result.messageAsString.isNotEmpty
              ? result.messageAsString
              : 'subscription.scheduled.cancelled'.tr())
          : SubmitCubit.messageOf(result),
      value: result.isSuccess,
    );
    // 404 / 409: it changed meanwhile; reload either way.
    if (context.mounted) _reload(context);
  }

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'subscription.title'.tr(),
      body: BlocBuilder<_OverviewCubit, DataState<SubscriptionOverview>>(
        builder:
            (context, state) => DataBody<SubscriptionOverview>(
              state: state,
              onRefresh: () => _reload(context),
              builder: (context, overview) => _content(context, overview),
            ),
      ),
    );
  }

  Widget _content(BuildContext context, SubscriptionOverview overview) {
    final lang = context.locale.languageCode;
    final current = overview.current;
    final pending = overview.pending;
    final payment = overview.pendingPayment;
    final scheduled = overview.scheduled;
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
      children: [
        StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            if (current == null)
              SubscriptionSection(
                icon: LucideIcons.crown,
                title: 'subscription.none_title'.tr(),
                highlighted: true,
                children: [
                  DashNotice('subscription.none_note'.tr()),
                  GradientButton(
                    label: 'subscription.choose_plan'.tr(),
                    onTap: () => _open(context, const PlansPage()),
                  ),
                ],
              )
            else
              _CurrentCard(
                subscription: current,
                onRenew: () => _open(context, const PlansPage()),
              ),
            if (pending != null || payment != null) ...[
              const SizedBox(height: 12),
              SubscriptionSection(
                icon: LucideIcons.hourglass,
                title: 'subscription.pending.title'.tr(),
                highlighted: true,
                children: [
                  if (pending != null && !pending.planName.isEmpty)
                    InfoRow(
                      icon: LucideIcons.crown,
                      label: 'subscription.plan'.tr(),
                      value: pending.planName.of(lang),
                    ),
                  if (pending?.price != null)
                    InfoRow(
                      icon: LucideIcons.wallet,
                      label: 'subscription.amount'.tr(),
                      value: DashFormat.money(pending!.price!),
                      valueColor: AppColors.secondary,
                    ),
                  if (payment != null)
                    GradientButton(
                      label: 'subscription.pending.pay'.tr(),
                      onTap:
                          () => _open(context, PaymentPage(payment: payment)),
                    ),
                ],
              ),
            ],
            if (scheduled != null) ...[
              const SizedBox(height: 12),
              SubscriptionSection(
                icon: LucideIcons.calendarClock,
                title: 'subscription.scheduled.title'.tr(),
                children: [
                  InfoRow(
                    icon: LucideIcons.crown,
                    label: 'subscription.plan'.tr(),
                    value: scheduled.planName.of(lang),
                  ),
                  InfoRow(
                    icon: LucideIcons.calendar,
                    label: 'subscription.starts'.tr(),
                    value: subscriptionDate(context, scheduled.start),
                  ),
                  OutlineAction(
                    icon: LucideIcons.calendarX,
                    label: 'subscription.scheduled.cancel'.tr(),
                    color: AppColors.redDeep,
                    onTap: () => _cancelScheduled(context),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlineAction(
                    icon: LucideIcons.puzzle,
                    label: 'subscription.add_ons.title'.tr(),
                    onTap: () => _open(context, const AddOnsPage()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlineAction(
                    icon: LucideIcons.history,
                    label: 'subscription.history.title'.tr(),
                    color: AppColors.slate,
                    onTap:
                        () => _open(context, const SubscriptionHistoryPage()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _LimitsCard(),
          ],
        ),
      ],
    );
  }
}

/// The web's "معلومات الاشتراك : اسم الباقة" card.
class _CurrentCard extends StatelessWidget {
  final SubscriptionModel subscription;
  final VoidCallback onRenew;

  const _CurrentCard({required this.subscription, required this.onRenew});

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final status =
        subscription.status.isEmpty ? null : statusOf(subscription.status);
    return SubscriptionSection(
      icon: LucideIcons.crown,
      title: '${'subscription.info'.tr()} : ${subscription.planName.of(lang)}',
      children: [
        if (status != null)
          InfoRow(
            icon: LucideIcons.badgeCheck,
            label: 'subscription.status_label'.tr(),
            valueWidget: StatusBadge(
              label: status.label,
              tone: status.tone,
              fontSize: 10,
            ),
          ),
        if (!subscription.periodName.isEmpty)
          InfoRow(
            icon: LucideIcons.repeat,
            label: 'subscription.period_label'.tr(),
            value: subscription.periodName.of(lang),
          ),
        InfoRow(
          icon: LucideIcons.calendar,
          label: 'subscription.starts'.tr(),
          value: subscriptionDate(context, subscription.start),
        ),
        InfoRow(
          icon: LucideIcons.calendarCheck,
          label: 'subscription.ends'.tr(),
          value: subscriptionDate(context, subscription.end),
        ),
        if (subscription.price != null)
          InfoRow(
            icon: LucideIcons.wallet,
            label: 'subscription.amount'.tr(),
            value: DashFormat.money(subscription.price!),
            valueColor: AppColors.secondary,
          ),
        GradientButton(
          label: 'subscription.renew'.tr(),
          onTap: onRenew,
          height: 44,
        ),
      ],
    );
  }
}

/// `business/limits`: what the plan allows and what is used. Hidden when
/// there's nothing to show (or it failed: it's secondary here).
class _LimitsCard extends StatelessWidget {
  const _LimitsCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<_LimitsCubit, DataState<LimitsOverview>>(
      builder: (context, state) {
        final limits = state.value?.limits ?? const <PlanLimit>[];
        if (limits.isEmpty) {
          return state.status == ListStatus.loading
              ? const SizedBox(height: 40)
              : const SizedBox.shrink();
        }
        return SubscriptionSection(
          icon: LucideIcons.gauge,
          title: 'subscription.limits'.tr(),
          children: [for (final limit in limits) LimitRow(limit: limit)],
        );
      },
    );
  }
}
