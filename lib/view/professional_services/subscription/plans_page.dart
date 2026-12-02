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
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/checkout_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

typedef _PlansCubit = DataCubit<List<PlanModel>>;
typedef _DiscountsCubit = DataCubit<List<DiscountModel>>;

/// The plans (`public/plans?businessType=ServiceProvider`) with their
/// limits and prices, and the automatic discounts active now
/// (`public/discounts`). Picking a price opens [CheckoutPage], which asks
/// the backend for the exact price. Pops with `true` after a subscription.
///
/// [required]: opened by the shell because the business has no active
/// subscription (right after approval): a notice explains that nothing can
/// be added until a plan is picked (Eng. Ola).
class PlansPage extends StatelessWidget {
  final bool required;

  const PlansPage({super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    final useCase = UserCaseState().subscriptionUseCase;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create:
              (_) => _PlansCubit(
                fetch: useCase.plans,
                parse:
                    (data) => [
                      for (final item in JsonRead.items(data))
                        PlanModel.fromJson(item),
                    ],
              ),
        ),
        BlocProvider(
          create:
              (_) => _DiscountsCubit(
                fetch: useCase.discounts,
                parse:
                    (data) => [
                      for (final item in JsonRead.items(data))
                        DiscountModel.fromJson(item),
                    ],
              ),
        ),
      ],
      child: DashPage(
        title: 'subscription.plans.title'.tr(),
        body: BlocBuilder<_PlansCubit, DataState<List<PlanModel>>>(
          builder:
              (context, state) => DataBody<List<PlanModel>>(
                state: state,
                onRefresh: () async {
                  final discounts = context.read<_DiscountsCubit>();
                  await context.read<_PlansCubit>().load();
                  await discounts.load();
                },
                builder:
                    (context, plans) =>
                        _PlansList(plans: plans, required: required),
              ),
        ),
      ),
    );
  }
}

class _PlansList extends StatelessWidget {
  final List<PlanModel> plans;
  final bool required;

  const _PlansList({required this.plans, this.required = false});

  @override
  Widget build(BuildContext context) {
    final discounts = context.watch<_DiscountsCubit>().state.value ?? const [];
    if (plans.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Text(
            'subscription.plans.empty'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(12.88, color: AppColors.muted),
          ),
        ],
      );
    }
    // The notice takes the first row when [required].
    final offset = required ? 1 : 0;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
      itemCount: plans.length + offset,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (index < offset) {
          return DashNotice(
            'subscription.required_note'.tr(),
            icon: LucideIcons.crown,
          );
        }
        final plan = plans[index - offset];
        // `planId = null` applies to every paid plan.
        final planDiscounts = [
          for (final discount in discounts)
            if (plan.prices.any((price) => !price.isFree) &&
                (discount.planId == null || discount.planId == plan.id))
              discount,
        ];
        return FadeSlideIn.staggered(
          index: index,
          offsetY: 16,
          child: _PlanCard(plan: plan, discounts: planDiscounts),
        );
      },
    );
  }
}

class _PlanCard extends StatefulWidget {
  final PlanModel plan;
  final List<DiscountModel> discounts;

  const _PlanCard({required this.plan, required this.discounts});

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  late PlanPrice? _price = widget.plan.prices.firstOrNull;

  Future<void> _choose() async {
    final price = _price;
    if (price == null) return;
    final subscribed = await To(
      context,
      CheckoutPage(plan: widget.plan, price: price),
    );
    if (subscribed == true && mounted) Navigator.of(context).pop(true);
  }

  String _discountText(DiscountModel discount, String lang) {
    final value =
        discount.percent != null
            ? _percent(discount.percent!)
            : discount.amount != null
            ? DashFormat.money(discount.amount!)
            : '';
    final name = discount.name.of(lang);
    return [name, value].where((part) => part.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final plan = widget.plan;
    final prices = plan.prices;
    return DashCard(
      padding: const EdgeInsets.all(15),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTileCrown(),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.name.of(lang),
                  style: AppTextStyles.cairo(
                    15,
                    weight: FontWeight.w800,
                    lineHeight: 22,
                  ),
                ),
              ),
              StatusBadge(
                label:
                    plan.commissionPercent > 0
                        ? 'subscription.plans.commission'.tr(
                          args: [_percent(plan.commissionPercent)],
                        )
                        : 'subscription.plans.no_commission'.tr(),
                tone:
                    plan.commissionPercent > 0
                        ? BadgeTone.warning
                        : BadgeTone.done,
                fontSize: 10,
              ),
            ],
          ),
          if (!plan.description.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              plan.description.of(lang),
              style: AppTextStyles.cairo(
                12,
                color: AppColors.muted,
                lineHeight: 19,
              ),
            ),
          ],
          for (final discount in widget.discounts) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.badgePercent,
                    size: 15,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _discountText(discount, lang),
                      style: AppTextStyles.cairo(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                  if (discount.endsAt != null)
                    Text(
                      'subscription.plans.until'.tr(
                        args: [subscriptionDate(context, discount.endsAt)],
                      ),
                      style: AppTextStyles.cairo(
                        10.5,
                        color: AppColors.secondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (plan.limits.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final limit in plan.limits)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.check,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        limitLabel(limit),
                        style: AppTextStyles.cairo(12, color: AppColors.ink),
                      ),
                    ),
                    Text(
                      limit.unlimited
                          ? 'subscription.unlimited'.tr()
                          : '${limit.max}',
                      style: AppTextStyles.cairo(
                        12,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          if (prices.isEmpty)
            Text(
              'subscription.plans.no_prices'.tr(),
              style: AppTextStyles.cairo(11.5, color: AppColors.hint),
            )
          else ...[
            for (final price in prices) ...[
              _PriceOption(
                label: periodLabel(context, price),
                duration: durationLabel(price),
                trial: price.isTrial,
                amount:
                    price.isFree
                        ? 'subscription.plans.free'.tr()
                        : DashFormat.money(price.price),
                selected: identical(price, _price),
                onTap: () => setState(() => _price = price),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            GradientButton(
              label: 'subscription.plans.choose'.tr(),
              onTap: _choose,
              height: 44,
            ),
          ],
        ],
      ),
    );
  }
}

/// `10%` / `2.5%`.
String _percent(double value) => '${value % 1 == 0 ? value.toInt() : value}%';

/// The plan's round crown chip.
class IconTileCrown extends StatelessWidget {
  const IconTileCrown({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        LucideIcons.crown,
        size: 18,
        color: AppColors.secondary,
      ),
    );
  }
}

class _PriceOption extends StatelessWidget {
  final String label;

  /// `14 يوم`, under the name.
  final String duration;
  final bool trial;
  final String amount;
  final bool selected;
  final VoidCallback onTap;

  const _PriceOption({
    required this.label,
    required this.duration,
    required this.trial,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color:
              selected
                  ? AppColors.primary.withValues(alpha: 0.06)
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.fieldBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 18,
              color: selected ? AppColors.primary : AppColors.hint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style: AppTextStyles.cairo(
                            12.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (trial) ...[
                        const SizedBox(width: 6),
                        StatusBadge(
                          label: 'subscription.plans.trial'.tr(),
                          tone: BadgeTone.info,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    duration,
                    style: AppTextStyles.cairo(10.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            Text(
              amount,
              style: AppTextStyles.cairo(
                13,
                weight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
