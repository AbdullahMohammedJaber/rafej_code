import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/provider/offer_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/view/professional_services/offers/add_offer_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/plan_limit_notice.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Swagger `DiscountPeriod`.
enum _Period { running, upcoming, ended }

extension on _Period {
  String get value => switch (this) {
    _Period.running => 'Running',
    _Period.upcoming => 'Upcoming',
    _Period.ended => 'Ended',
  };
}

/// The period filter, read by the fetch on every load.
class _Filter {
  _Period period = _Period.running;
}

class _OffersCubit extends ListCubit<OfferModel> {
  final _Filter filter;

  _OffersCubit._(this.filter)
    : super(
        fetch:
            () => UserCaseState().offersUseCase.offers(
              OffersQuery(
                page: const PageQuery(pageSize: PageQuery.maxPageSize),
                period: filter.period.value,
              ),
            ),
        parse: OfferModel.fromJson,
      );

  factory _OffersCubit() => _OffersCubit._(_Filter());
}

/// The offers (`GET business/offers`, any member may view; changes need
/// `ManageOffers`): filtered by period (running / upcoming / ended), each
/// with activate/stop (`PATCH {id}/status`, activating checks the
/// active-offers limit) and delete. Keys unconfirmed (`OfferModel`).
class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _OffersCubit(),
      child: const _OffersView(),
    );
  }
}

class _OffersView extends StatefulWidget {
  const _OffersView();

  @override
  State<_OffersView> createState() => _OffersViewState();
}

class _OffersViewState extends State<_OffersView> {
  _Period _period = _Period.running;

  _OffersCubit get _cubit => context.read<_OffersCubit>();

  void _select(_Period period) {
    setState(() => _period = period);
    _cubit.filter.period = period;
    _cubit.load();
  }

  Future<void> _delete(OfferModel offer) async {
    final lang = context.locale.languageCode;
    final ok = await confirmAction(
      context,
      title: 'provider.offers.delete_title'.tr(),
      body: 'provider.offers.delete_confirm'.tr(
        namedArgs: {'name': offer.name.of(lang)},
      ),
      action: 'provider.offers.delete'.tr(),
    );
    if (!ok) return;
    await runListAction(
      () => _cubit.act(() => UserCaseState().offersUseCase.delete(offer.id!)),
      'provider.offers.deleted',
    );
  }

  /// The edit form starts from the full offer (`GET {id}`); it doesn't open
  /// when the names or dates can't be read (PUT replaces the whole offer).
  Future<void> _edit(OfferModel offer) async {
    showBoatToast();
    final result = await UserCaseState().offersUseCase.offer(offer.id!);
    closeAllLoading();
    if (!mounted) return;
    if (!result.isSuccess) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      if (result.statusCode == 404) _cubit.load();
      return;
    }
    final json = JsonRead.object(result.data);
    final details = json == null ? null : OfferModel.fromJson(json);
    if (details == null ||
        details.name.ar.isEmpty ||
        details.start == null ||
        details.end == null) {
      showMessage('provider.offers.unreadable'.tr(), value: false);
      return;
    }
    final saved = await To(context, AddOfferPage(offer: details));
    if (saved == true) _cubit.load();
  }

  String _value(OfferModel offer) {
    final value = offer.discountValue;
    if (value == null) return '';
    if (offer.kind == OfferKind.fixedPrice) return DashFormat.money(value);
    return offer.isPercentage
        ? '${value % 1 == 0 ? value.toInt() : value}%'
        : DashFormat.money(value);
  }

  @override
  Widget build(BuildContext context) {
    final manage = HelperAuth.can(BusinessPermission.manageOffers);
    final lang = context.locale.languageCode;
    return LimitsBuilder(
      builder: (context) {
        final canAdd =
            manage && SubscriptionStatus.canAdd(LimitType.activeOffers);
        return DashPage(
          title: 'provider.offers.title'.tr(),
          onAdd:
              canAdd
                  ? () async {
                    await To(context, const AddOfferPage());
                    _cubit.load();
                    SubscriptionStatus.refresh();
                  }
                  : null,
          body: Column(
            children: [
              if (manage && !canAdd) const PlanLimitNotice(),
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
                  children: [
                    DashChoiceChips<_Period>(
                      options: _Period.values,
                      labelOf:
                          (period) =>
                              'provider.offers.periods.${period.name}'.tr(),
                      isSelected: (period) => period == _period,
                      onTap: _select,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BlocBuilder<_OffersCubit, ListState<OfferModel>>(
                  builder:
                      (context, state) => DashListBody<OfferModel>(
                        key: ValueKey(_period),
                        state: state,
                        onRefresh: _cubit.load,
                        emptyKey: 'provider.offers.empty',
                        itemBuilder: (context, offer) {
                          final editable = manage && offer.id != null;
                          final dates = [
                            if (offer.start != null)
                              DashFormat.date(offer.start!, lang),
                            if (offer.end != null)
                              DashFormat.date(offer.end!, lang),
                          ].join(' ← ');
                          return DashItemCard(
                            icon: LucideIcons.badgePercent,
                            imageUrl: offer.imageUrl,
                            title: offer.name.of(lang),
                            lines: [
                              [
                                if (offer.kind != null)
                                  offer.kind!.labelKey.tr(),
                                _value(offer),
                              ].where((part) => part.isNotEmpty).join(' · '),
                              dates,
                            ],
                            active: offer.isActive,
                            onActive:
                                editable
                                    ? (active) => runListAction(
                                      () => _cubit.act(
                                        () => UserCaseState().offersUseCase
                                            .setStatus(offer.id!, active),
                                      ),
                                      'provider.offers.status_saved',
                                    )
                                    : null,
                            actions: [
                              if (editable)
                                DashItemAction(
                                  LucideIcons.pencil,
                                  () => _edit(offer),
                                ),
                              if (editable)
                                DashItemAction(
                                  LucideIcons.trash2,
                                  () => _delete(offer),
                                  color: Colors.red,
                                ),
                            ],
                          );
                        },
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
