import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// A receipt (`GET receipts/{receiptNumber}`), shown as statistics cards
/// (Eng. Ola), in the dashboard's stat-card style.
class ReceiptPage extends StatelessWidget {
  final String receiptNumber;

  const ReceiptPage({super.key, required this.receiptNumber});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => DataCubit<ReceiptModel>(
            fetch:
                () =>
                    UserCaseState().subscriptionUseCase.receipt(receiptNumber),
            parse:
                (data) =>
                    ReceiptModel.fromJson(JsonRead.object(data) ?? const {}),
          ),
      child: DashPage(
        title: 'subscription.receipt.title'.tr(),
        body: BlocBuilder<DataCubit<ReceiptModel>, DataState<ReceiptModel>>(
          builder:
              (context, state) => DataBody<ReceiptModel>(
                state: state,
                onRefresh: () => context.read<DataCubit<ReceiptModel>>().load(),
                builder: (context, receipt) => _ReceiptView(receipt: receipt),
              ),
        ),
      ),
    );
  }
}

class _ReceiptView extends StatelessWidget {
  final ReceiptModel receipt;

  const _ReceiptView({required this.receipt});

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final status = receipt.status.isEmpty ? null : statusOf(receipt.status);
    final cards = [
      if (receipt.total != null)
        StatCard(
          icon: LucideIcons.wallet,
          color: AppColors.secondary,
          value: DashFormat.money(receipt.total!),
          label: 'subscription.receipt.total'.tr(),
        ),
      StatCard(
        icon: LucideIcons.receipt,
        color: AppColors.primary,
        value: receipt.number.isEmpty ? '—' : receipt.number,
        label: 'subscription.receipt.number'.tr(),
      ),
      StatCard(
        icon: LucideIcons.calendar,
        color: AppColors.blue,
        value: subscriptionDate(context, receipt.date),
        label: 'subscription.receipt.date'.tr(),
      ),
      if (status != null)
        StatCard(
          icon: LucideIcons.circleCheck,
          color: status.tone.color,
          value: status.label,
          label: 'subscription.receipt.status'.tr(),
        ),
      if (receipt.paymentMethod.isNotEmpty)
        StatCard(
          icon: LucideIcons.creditCard,
          color: AppColors.purple,
          value: receipt.paymentMethod,
          label: 'subscription.receipt.method'.tr(),
        ),
      if (receipt.subtotal != null)
        StatCard(
          icon: LucideIcons.calculator,
          color: AppColors.slate,
          value: DashFormat.money(receipt.subtotal!),
          label: 'subscription.receipt.subtotal'.tr(),
        ),
      if (receipt.discount != null && receipt.discount! > 0)
        StatCard(
          icon: LucideIcons.badgePercent,
          color: AppColors.redDeep,
          value: DashFormat.money(receipt.discount!),
          label: 'subscription.receipt.discount'.tr(),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
      children: [
        // Two cards per row, as on the dashboard.
        for (var i = 0; i < cards.length; i += 2) ...[
          FadeSlideIn.staggered(
            index: i ~/ 2,
            offsetY: 16,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[i]),
                  const SizedBox(width: 12),
                  Expanded(
                    child:
                        i + 1 < cards.length
                            ? cards[i + 1]
                            : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (!receipt.description.isEmpty || receipt.lines.isNotEmpty)
          FadeSlideIn.staggered(
            index: (cards.length + 1) ~/ 2,
            offsetY: 16,
            child: SubscriptionSection(
              icon: LucideIcons.fileText,
              title: 'subscription.receipt.details'.tr(),
              children: [
                if (!receipt.description.isEmpty)
                  Text(
                    receipt.description.of(lang),
                    style: AppTextStyles.cairo(12.5, color: AppColors.muted),
                  ),
                for (final line in receipt.lines)
                  InfoRow(
                    icon: LucideIcons.dot,
                    label: line.name.of(lang),
                    value:
                        line.amount == null
                            ? null
                            : DashFormat.money(line.amount!),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
