import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/subscription/subscription_request.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/payment_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';

typedef _AddOnsCubit = DataCubit<AddOnsOverview>;

/// Add-ons (`GET business/add-ons`): those available, priced for the time
/// left on the subscription, and those bought on it. Buying
/// (`POST {addOnId, units}`) opens [PaymentPage] when it has a price.
class AddOnsPage extends StatelessWidget {
  const AddOnsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => _AddOnsCubit(
            fetch: UserCaseState().subscriptionUseCase.addOns,
            parse: AddOnsOverview.fromJson,
          ),
      child: DashPage(
        title: 'subscription.add_ons.title'.tr(),
        body: BlocBuilder<_AddOnsCubit, DataState<AddOnsOverview>>(
          builder:
              (context, state) => DataBody<AddOnsOverview>(
                state: state,
                onRefresh: () => context.read<_AddOnsCubit>().load(),
                builder: (context, overview) => _AddOnsList(overview: overview),
              ),
        ),
      ),
    );
  }
}

class _AddOnsList extends StatelessWidget {
  final AddOnsOverview overview;

  const _AddOnsList({required this.overview});

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
      children: [
        StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            SectionLabel('subscription.add_ons.available'.tr()),
            if (overview.available.isEmpty)
              _empty('subscription.add_ons.none_available'.tr())
            else
              for (final addOn in overview.available) ...[
                _AvailableCard(addOn: addOn),
                const SizedBox(height: 12),
              ],
            const SizedBox(height: 8),
            SectionLabel('subscription.add_ons.purchased'.tr()),
            if (overview.purchased.isEmpty)
              _empty('subscription.add_ons.none_purchased'.tr())
            else
              SubscriptionSection(
                icon: LucideIcons.packageCheck,
                title: 'subscription.add_ons.purchased'.tr(),
                children: [
                  for (final addOn in overview.purchased)
                    InfoRow(
                      icon: LucideIcons.puzzle,
                      label: addOn.name.of(lang),
                      value: [
                        if (addOn.units != null)
                          'subscription.add_ons.units_count'.tr(
                            args: ['${addOn.units}'],
                          ),
                        if (addOn.price != null) DashFormat.money(addOn.price!),
                      ].join(' · '),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _empty(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTextStyles.cairo(12, color: AppColors.muted),
      ),
    );
  }
}

class _AvailableCard extends StatefulWidget {
  final AddOnModel addOn;

  const _AvailableCard({required this.addOn});

  @override
  State<_AvailableCard> createState() => _AvailableCardState();
}

class _AvailableCardState extends State<_AvailableCard> {
  int _units = 1;

  int get _maxUnits => (widget.addOn.maxUnits ?? PurchaseAddOnRequest.maxUnits)
      .clamp(1, PurchaseAddOnRequest.maxUnits);

  Future<void> _buy() async {
    final id = widget.addOn.id;
    if (id == null) return;
    final cubit = context.read<_AddOnsCubit>();
    showBoatToast();
    final result = await UserCaseState().subscriptionUseCase.buyAddOn(
      PurchaseAddOnRequest(addOnId: id, units: _units),
    );
    closeAllLoading();
    if (!mounted) return;
    if (!result.isSuccess) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      // 409: limit or price changed meanwhile.
      if (result.statusCode == 409 || result.statusCode == 404) cubit.load();
      return;
    }
    final payment = PaymentStart.from(result.data);
    if (payment == null) {
      showMessage(
        result.messageAsString.isNotEmpty
            ? result.messageAsString
            : 'subscription.add_ons.bought'.tr(),
        value: true,
      );
    } else {
      await To(context, PaymentPage(payment: payment));
    }
    cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final addOn = widget.addOn;
    return DashCard(
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(
                icon: LucideIcons.puzzle,
                color: AppColors.primary,
                size: 34,
                iconSize: 17,
                circle: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  addOn.name.of(lang),
                  style: AppTextStyles.cairo(14, weight: FontWeight.w700),
                ),
              ),
              if (addOn.price != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DashFormat.money(addOn.price!),
                      style: AppTextStyles.cairo(
                        14,
                        weight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                    Text(
                      'subscription.add_ons.per_unit'.tr(),
                      style: AppTextStyles.cairo(10, color: AppColors.muted),
                    ),
                  ],
                ),
            ],
          ),
          if (!addOn.description.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              addOn.description.of(lang),
              style: AppTextStyles.cairo(
                12,
                color: AppColors.muted,
                lineHeight: 19,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'subscription.add_ons.prorated_note'.tr(),
            style: AppTextStyles.cairo(10.5, color: AppColors.hint),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'subscription.add_ons.units'.tr(),
                style: AppTextStyles.cairo(12, weight: FontWeight.w600),
              ),
              const Spacer(),
              _StepButton(
                icon: LucideIcons.minus,
                onTap: _units > 1 ? () => setState(() => _units--) : null,
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$_units',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(14, weight: FontWeight.w800),
                ),
              ),
              _StepButton(
                icon: LucideIcons.plus,
                onTap:
                    _units < _maxUnits ? () => setState(() => _units++) : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'subscription.add_ons.buy'.tr(),
            onTap: addOn.id == null ? null : _buy,
            height: 42,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color:
              enabled
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : AppColors.neutralFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.primary : AppColors.hint,
        ),
      ),
    );
  }
}
