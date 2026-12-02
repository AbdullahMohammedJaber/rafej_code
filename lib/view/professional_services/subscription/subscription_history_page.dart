import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

typedef _HistoryCubit = ListCubit<SubscriptionModel>;

/// The web's "أرشيف الاشتراك": `GET business/subscription/history` (first
/// 100).
class SubscriptionHistoryPage extends StatelessWidget {
  const SubscriptionHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => _HistoryCubit(
            fetch:
                () => UserCaseState().subscriptionUseCase.history(
                  const PageQuery(pageSize: PageQuery.maxPageSize),
                ),
            parse: SubscriptionModel.fromJson,
          ),
      child: DashPage(
        title: 'subscription.history.title'.tr(),
        body: BlocBuilder<_HistoryCubit, ListState<SubscriptionModel>>(
          builder:
              (context, state) => DashListBody<SubscriptionModel>(
                state: state,
                onRefresh: context.read<_HistoryCubit>().load,
                emptyKey: 'subscription.history.empty',
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
                itemBuilder: (context, item) => _HistoryCard(item: item),
              ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final SubscriptionModel item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final status = item.status.isEmpty ? null : statusOf(item.status);
    bool positive(double? value) => value != null && value > 0;
    final hasBreakdown =
        positive(item.discountAmount) || positive(item.upgradeCredit);
    return SubscriptionSection(
      icon: LucideIcons.crown,
      title: item.planName.of(lang),
      trailing:
          status == null
              ? null
              : StatusBadge(
                label: status.label,
                tone: status.tone,
                fontSize: 10,
              ),
      children: [
        if (!item.periodName.isEmpty)
          InfoRow(
            icon: LucideIcons.clock,
            label: 'subscription.period_label'.tr(),
            value: item.periodName.of(lang),
          ),
        InfoRow(
          icon: LucideIcons.calendar,
          label: 'subscription.starts'.tr(),
          value: subscriptionDate(context, item.start),
        ),
        InfoRow(
          icon: LucideIcons.calendarCheck,
          label: 'subscription.ends'.tr(),
          value: subscriptionDate(context, item.end),
        ),
        // The backend's amounts as sent (never recomputed); the breakdown
        // only when something was taken off the original price.
        if (hasBreakdown && item.originalPrice != null)
          InfoRow(
            icon: LucideIcons.tag,
            label: 'subscription.history.original_price'.tr(),
            value: DashFormat.money(item.originalPrice!),
          ),
        if (positive(item.discountAmount))
          InfoRow(
            icon: LucideIcons.percent,
            label: 'subscription.history.discount'.tr(),
            value: '- ${DashFormat.money(item.discountAmount!)}',
          ),
        if (positive(item.upgradeCredit))
          InfoRow(
            icon: LucideIcons.arrowUpCircle,
            label: 'subscription.history.upgrade_credit'.tr(),
            value: '- ${DashFormat.money(item.upgradeCredit!)}',
          ),
        if (item.price != null)
          InfoRow(
            icon: LucideIcons.wallet,
            label: 'subscription.history.paid'.tr(),
            value:
                item.price == 0
                    ? 'subscription.plans.free'.tr()
                    : DashFormat.money(item.price!),
            valueColor: AppColors.secondary,
          ),
        if (item.cancelledAt != null)
          InfoRow(
            icon: LucideIcons.calendarX,
            label: 'subscription.history.cancelled_at'.tr(),
            value: subscriptionDate(context, item.cancelledAt),
            valueColor: AppColors.redDeep,
          ),
        if (item.cancellationReason != null)
          InfoRow(
            icon: LucideIcons.messageSquare,
            label: 'subscription.history.cancellation_reason'.tr(),
            value: item.cancellationReason,
          ),
      ],
    );
  }
}
