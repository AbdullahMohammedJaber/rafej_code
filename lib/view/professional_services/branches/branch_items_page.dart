import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// A service in one branch (`GET business/branches/{branchId}/items`): its
/// actual price there and its availability.
///
/// UNCONFIRMED keys (no sample yet). Fix them from the first response.
class BranchItemModel {
  final int? id;
  final Bilingual name;
  final double basePrice;

  /// null = the base price.
  final double? priceOverride;
  final ItemAvailability availability;
  final DateTime? unavailableUntil;

  const BranchItemModel({
    required this.id,
    required this.name,
    this.basePrice = 0,
    this.priceOverride,
    this.availability = ItemAvailability.available,
    this.unavailableUntil,
  });

  double get price => priceOverride ?? basePrice;

  factory BranchItemModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final mode = read.text(['availabilityMode', 'availability', 'mode']);
    var availability = ItemAvailability.available;
    for (final value in ItemAvailability.values) {
      if (value.value == mode) availability = value;
    }
    if (mode.isEmpty && read.any(['isAvailable']) == false) {
      availability = ItemAvailability.indefinitely;
    }
    return BranchItemModel(
      id: read.integer(['catalogItemId', 'itemId', 'id']),
      name: Bilingual.read(read, 'name', nested: ['item', 'catalogItem']),
      basePrice: read.number(['basePrice']),
      priceOverride: read.optionalNumber(['priceOverride', 'branchPrice']),
      availability: availability,
      unavailableUntil: read.kuwaitDate(['unavailableUntil', 'until']),
    );
  }
}

class _Filter {
  bool onlyUnavailable = false;
}

class _BranchItemsCubit extends ListCubit<BranchItemModel> {
  final _Filter filter;

  _BranchItemsCubit._(int branchId, this.filter)
    : super(
        fetch:
            () => UserCaseState().branchItemsUseCase.items(
              branchId,
              BranchItemsQuery(
                page: const PageQuery(pageSize: PageQuery.maxPageSize),
                onlyUnavailable: filter.onlyUnavailable,
              ),
            ),
        parse: BranchItemModel.fromJson,
      );

  factory _BranchItemsCubit(int branchId) =>
      _BranchItemsCubit._(branchId, _Filter());
}

/// The services of one branch (guide section 10, "prices and availability in
/// each branch"): a branch price (`PUT {itemId}/price`, empty = back to the
/// base price, `ManageCatalog`) and the availability (`PATCH
/// {itemId}/availability`: available / until the end of the day / until a
/// time / indefinitely, `ManageBranchAvailability`).
class BranchItemsPage extends StatelessWidget {
  final int branchId;
  final String branchName;

  const BranchItemsPage({
    super.key,
    required this.branchId,
    required this.branchName,
  });

  /// Shown on a branch card to whoever can change either.
  static bool isAllowed() =>
      HelperAuth.can(BusinessPermission.manageCatalog) ||
      HelperAuth.can(BusinessPermission.manageBranchAvailability);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _BranchItemsCubit(branchId),
      child: _BranchItemsView(branchId: branchId, branchName: branchName),
    );
  }
}

class _BranchItemsView extends StatefulWidget {
  final int branchId;
  final String branchName;

  const _BranchItemsView({required this.branchId, required this.branchName});

  @override
  State<_BranchItemsView> createState() => _BranchItemsViewState();
}

class _BranchItemsViewState extends State<_BranchItemsView> {
  _BranchItemsCubit get _cubit => context.read<_BranchItemsCubit>();

  Future<void> _editPrice(BranchItemModel item) async {
    final controller = TextEditingController(
      text: item.priceOverride?.toStringAsFixed(3) ?? '',
    );
    final result = await showAppDialog<({double? price})>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'provider.branch_items.price_title'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DashTextInput(
                  controller: controller,
                  hint: item.basePrice.toStringAsFixed(3),
                  suffix: 'dashboard.currency_symbol'.tr(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [priceInputFormatter],
                ),
                const SizedBox(height: 8),
                Text(
                  'provider.branch_items.price_note'.tr(),
                  style: AppTextStyles.cairo(11, color: AppColors.muted),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('dashboard.form.cancel'.tr()),
              ),
              TextButton(
                onPressed:
                    () => Navigator.of(
                      dialogContext,
                    ).pop((price: double.tryParse(controller.text.trim()))),
                child: Text('provider.branch_items.save'.tr()),
              ),
            ],
          ),
    );
    controller.dispose();
    if (result == null) return;
    await runListAction(
      () => _cubit.act(
        () => UserCaseState().branchItemsUseCase.setPrice(
          widget.branchId,
          item.id!,
          result.price,
        ),
      ),
      'provider.branch_items.price_saved',
    );
  }

  /// Selection mode: several services get one availability at once
  /// (`PATCH items/availability`, 1–200 ids).
  bool _selecting = false;
  final Set<int> _selected = {};

  /// The mode (and, for "until a time", the time); null when cancelled.
  Future<AvailabilityRequest?> _pickAvailability({
    ItemAvailability? current,
    DateTime? until,
    List<int> itemIds = const [],
  }) async {
    final mode = await showOptionsSheet<ItemAvailability>(
      context: context,
      title: 'provider.branch_items.availability_title'.tr(),
      options: ItemAvailability.values,
      labelOf: (mode) => mode.labelKey.tr(),
      selected: current,
    );
    if (mode == null || !mounted) return null;
    DateTime? time;
    if (mode == ItemAvailability.untilTime) {
      time = await pickDateTime(context, until);
      if (time == null) return null;
    }
    return AvailabilityRequest(mode, until: time, itemIds: itemIds);
  }

  Future<void> _editAvailability(BranchItemModel item) async {
    final request = await _pickAvailability(
      current: item.availability,
      until: item.unavailableUntil,
    );
    if (request == null) return;
    await runListAction(
      () => _cubit.act(
        () => UserCaseState().branchItemsUseCase.setAvailability(
          widget.branchId,
          item.id!,
          request,
        ),
      ),
      'provider.branch_items.availability_saved',
    );
  }

  Future<void> _bulkAvailability() async {
    if (_selected.isEmpty) return;
    final request = await _pickAvailability(
      itemIds: _selected.take(200).toList(),
    );
    if (request == null) return;
    final ok = await runListAction(
      () => _cubit.act(
        () => UserCaseState().branchItemsUseCase.setBulkAvailability(
          widget.branchId,
          request,
        ),
      ),
      'provider.branch_items.availability_saved',
    );
    if (ok && mounted) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final canPrice = HelperAuth.can(BusinessPermission.manageCatalog);
    final canAvailability = HelperAuth.can(
      BusinessPermission.manageBranchAvailability,
    );
    return DashPage(
      title: 'provider.branch_items.title'.tr(args: [widget.branchName]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: DashSwitchRow(
              label: 'provider.branch_items.only_unavailable'.tr(),
              value: _cubit.filter.onlyUnavailable,
              activeLabel: '',
              inactiveLabel: '',
              onChanged: (value) {
                setState(() => _cubit.filter.onlyUnavailable = value);
                _cubit.load();
              },
            ),
          ),
          if (canAvailability)
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 4, 15, 0),
              child: DashSwitchRow(
                label: 'provider.branch_items.select_many'.tr(),
                value: _selecting,
                activeLabel: '',
                inactiveLabel: '',
                onChanged:
                    (value) => setState(() {
                      _selecting = value;
                      _selected.clear();
                    }),
              ),
            ),
          Expanded(
            child: BlocBuilder<_BranchItemsCubit, ListState<BranchItemModel>>(
              builder:
                  (context, state) => DashListBody<BranchItemModel>(
                    state: state,
                    onRefresh: _cubit.load,
                    emptyKey: 'provider.branch_items.empty',
                    itemBuilder: (context, item) {
                      final available =
                          item.availability == ItemAvailability.available;
                      final id = item.id;
                      final picked = id != null && _selected.contains(id);
                      return DashItemCard(
                        onTap:
                            _selecting && id != null
                                ? () => setState(() {
                                  if (!_selected.remove(id)) _selected.add(id);
                                })
                                : null,
                        warning:
                            picked
                                ? 'provider.branch_items.selected'.tr()
                                : null,
                        icon: LucideIcons.scissors,
                        title: item.name.of(lang),
                        badge: StatusBadge(
                          label: item.availability.labelKey.tr(),
                          tone:
                              available ? BadgeTone.success : BadgeTone.danger,
                        ),
                        lines: [
                          [
                            DashFormat.money(item.price),
                            if (item.priceOverride != null)
                              'provider.branch_items.branch_price'.tr(),
                          ].join(' · '),
                          if (item.unavailableUntil != null && !available)
                            formatDateTime(item.unavailableUntil!),
                        ],
                        actions: [
                          if (!_selecting && canPrice && item.id != null)
                            DashItemAction(
                              LucideIcons.tag,
                              () => _editPrice(item),
                            ),
                          if (!_selecting && canAvailability && item.id != null)
                            DashItemAction(
                              LucideIcons.eyeOff,
                              () => _editAvailability(item),
                            ),
                        ],
                      );
                    },
                  ),
            ),
          ),
          if (_selecting)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 8, 15, 12),
                child: GradientButton(
                  label: 'provider.branch_items.apply_selected'.tr(
                    args: ['${_selected.length}'],
                  ),
                  onTap: _selected.isEmpty ? () {} : _bulkAvailability,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
