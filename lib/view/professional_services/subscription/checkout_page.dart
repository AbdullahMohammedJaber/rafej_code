import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/subscription/subscription_request.dart';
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
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/payment_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

typedef _QuoteCubit = DataCubit<QuoteModel>;

/// Confirms a plan: the price comes from `business/subscription/quote`
/// (exactly what subscribing charges; never computed in the app), with an
/// optional discount code, then `POST business/subscription`. A free or
/// trial plan is active at once; a paid one opens [PaymentPage]. Pops with
/// `true` once subscribed.
class CheckoutPage extends StatefulWidget {
  final PlanModel plan;
  final PlanPrice price;

  const CheckoutPage({super.key, required this.plan, required this.price});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _codeController = TextEditingController();

  /// The code the current quote was computed with.
  String? _code;
  late final _QuoteCubit _quote = _QuoteCubit(
    fetch: () => UserCaseState().subscriptionUseCase.quote(_request),
    parse: (data) => QuoteModel.fromJson(JsonRead.object(data) ?? const {}),
  );

  SubscribeRequest get _request =>
      SubscribeRequest(planPriceId: widget.price.id, discountCode: _code);

  @override
  void dispose() {
    _codeController.dispose();
    _quote.close();
    super.dispose();
  }

  /// Re-quotes with the typed code; a refused code is shown and dropped.
  Future<void> _applyCode() async {
    FocusScope.of(context).unfocus();
    final code = _codeController.text.trim();
    if (code == (_code ?? '')) return;
    final previous = _code;
    setState(() => _code = code.isEmpty ? null : code);
    final ok = await _quote.load();
    if (!mounted) return;
    if (ok) {
      if (code.isNotEmpty) {
        showMessage('subscription.checkout.code_applied'.tr(), value: true);
      }
      return;
    }
    showMessage(_quote.state.message, value: false);
    setState(() => _code = previous);
    _codeController.text = previous ?? '';
    await _quote.load();
  }

  void _confirm(BuildContext context) {
    FocusScope.of(context).unfocus();
    context.read<SubmitCubit>().run(
      () => UserCaseState().subscriptionUseCase.subscribe(_request),
    );
  }

  Future<void> _afterSubscribe(BuildContext context, SubmitState state) async {
    final payment = PaymentStart.from(state.data);
    if (payment == null) {
      // Free / trial: already active.
      Navigator.of(context).pop(true);
      return;
    }
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PaymentPage(payment: payment)),
    );
    if (context.mounted) Navigator.of(context).pop(paid == true);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _quote),
        BlocProvider(create: (_) => SubmitCubit()),
      ],
      child: SubmitListener(
        successKey: 'subscription.checkout.done',
        onSuccess: _afterSubscribe,
        child: Builder(
          builder:
              (context) => DashPage(
                title: 'subscription.checkout.title'.tr(),
                body: ListView(
                  padding: EdgeInsets.fromLTRB(
                    15,
                    15,
                    15,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    for (final (index, child)
                        in <Widget>[
                          SubscriptionSection(
                            icon: LucideIcons.crown,
                            title: widget.plan.name.of(lang),
                            children: [
                              InfoRow(
                                icon: LucideIcons.repeat,
                                label: 'subscription.period_label'.tr(),
                                value: periodLabel(context, widget.price),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DashField(
                            label: 'subscription.checkout.code'.tr(),
                            optional: true,
                            child: Row(
                              children: [
                                Expanded(
                                  child: DashTextInput(
                                    controller: _codeController,
                                    hint:
                                        'subscription.checkout.code_hint'.tr(),
                                    icon: LucideIcons.ticket,
                                    textDirection: TextDirection.ltr,
                                    inputFormatters: [
                                      LengthLimitingTextInputFormatter(30),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 90,
                                  child: OutlineAction(
                                    icon: LucideIcons.check,
                                    label: 'subscription.checkout.apply'.tr(),
                                    onTap: _applyCode,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          BlocBuilder<_QuoteCubit, DataState<QuoteModel>>(
                            builder:
                                (context, state) => AppStateSwitcher(
                                  child: _summary(context, state),
                                ),
                          ),
                        ].indexed)
                      child is SizedBox
                          ? child
                          : FadeSlideIn.staggered(
                            index: index,
                            offsetY: 16,
                            child: child,
                          ),
                  ],
                ),
              ),
        ),
      ),
    );
  }

  Widget _summary(BuildContext context, DataState<QuoteModel> state) {
    final quote = state.value;
    if (quote == null) {
      if (state.status == ListStatus.failed) {
        return Column(
          key: const ValueKey('failed'),
          children: [
            DashNotice(state.message, color: AppColors.redDeep),
            TextButton.icon(
              onPressed: _quote.load,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: Text('general.retry'.tr()),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ],
        );
      }
      return const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(30),
        child: Center(child: AppLoader.page()),
      );
    }
    final loading = state.status == ListStatus.loading;
    return Column(
      key: const ValueKey('quote'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubscriptionSection(
          icon: LucideIcons.receipt,
          title: 'subscription.checkout.summary'.tr(),
          children: [
            if (quote.subtotal != null)
              InfoRow(
                icon: LucideIcons.tag,
                label: 'subscription.checkout.subtotal'.tr(),
                value: DashFormat.money(quote.subtotal!),
              ),
            if (quote.discount != null && quote.discount! > 0)
              InfoRow(
                icon: LucideIcons.badgePercent,
                label: 'subscription.checkout.discount'.tr(),
                value: '- ${DashFormat.money(quote.discount!)}',
                valueColor: AppColors.redDeep,
              ),
            if (quote.credit != null && quote.credit! > 0)
              InfoRow(
                icon: LucideIcons.wallet,
                label: 'subscription.checkout.credit'.tr(),
                value: '- ${DashFormat.money(quote.credit!)}',
                valueColor: AppColors.primary,
              ),
            if (quote.startsAt != null)
              InfoRow(
                icon: LucideIcons.calendar,
                label: 'subscription.starts'.tr(),
                value: subscriptionDate(context, quote.startsAt),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    'subscription.checkout.total'.tr(),
                    style: AppTextStyles.cairo(13, weight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    DashFormat.money(quote.total),
                    style: AppTextStyles.cairo(
                      16,
                      weight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DashNotice(
          'subscription.checkout.online_note'.tr(),
          icon: LucideIcons.creditCard,
          color: AppColors.slate,
        ),
        const SizedBox(height: 16),
        GradientButton(
          label: 'subscription.checkout.confirm'.tr(),
          loading: loading,
          onTap: () => _confirm(context),
        ),
      ],
    );
  }
}
