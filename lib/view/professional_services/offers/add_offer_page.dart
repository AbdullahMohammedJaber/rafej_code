import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/data/response/created_id.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/data/response/provider/catalog_category_model.dart';
import 'package:rafeg/core/data/response/provider/offer_model.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/catalog/catalog_categories_cubit.dart';
import 'package:rafeg/managment/dashboard/branches_cubit.dart';
import 'package:rafeg/managment/provider/services_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds an offer (`POST business/offers`, `ManageOffers`), laid out in the
/// order of Swagger `OfferRequest`:
/// - `offerType`: a service provider has three (guide): `ItemDiscount`,
///   `FixedPrice`, `OrderDiscount`; only the chosen type's fields show;
/// - names (required, max 150), descriptions (optional, max 1000), image
///   (uploaded after create: `POST business/offers/{id}/image`);
/// - `discountType` + `discountValue` (0–99999.999; the fixed price for
///   `FixedPrice`), `maxDiscountAmount` (percentage only), `minOrderAmount`
///   (booking discount only);
/// - `targets`, `targetRole: Target` (Eng. Ola): a service discount and a
///   fixed price need at least one; a service discount takes services
///   (`catalogItemId`) or whole categories (`catalogCategoryId`), a fixed
///   price services only; a booking discount (`OrderDiscount`) none;
/// - `branchIds` (none = every branch);
/// - `startDate` / `endDate` (required, Kuwait time sent as UTC),
///   `activeDays` (none = every day), `dailyStartTime` / `dailyEndTime`
///   (`HH:mm` Kuwait);
/// - `maxUsesPerCustomer` (1–1000), `maxTotalUses` (1–1,000,000).
///
/// The rest of the rules are the backend's 400 messages. The services,
/// categories and branches lists use unconfirmed keys.
///
/// With [offer] (the full offer, `GET business/offers/{id}`) it edits it
/// (`PUT {id}`: the targets and branches are replaced), prefilled; a newly
/// picked image replaces the old one.
class AddOfferPage extends StatelessWidget {
  final OfferModel? offer;

  const AddOfferPage({super.key, this.offer});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SubmitCubit()),
        // Lazy: each list loads the first time its field shows.
        BlocProvider(create: (_) => ServicesCubit()),
        BlocProvider(create: (_) => CatalogCategoriesCubit()),
        BlocProvider(create: (_) => BranchesCubit()),
      ],
      child: SubmitListener(
        successKey: 'provider.offer_form.saved',
        child: _AddOfferView(offer: offer),
      ),
    );
  }
}

/// What a service offer applies to.
enum _TargetMode { services, categories }

class _AddOfferView extends StatefulWidget {
  final OfferModel? offer;

  const _AddOfferView({this.offer});

  @override
  State<_AddOfferView> createState() => _AddOfferViewState();
}

class _AddOfferViewState extends State<_AddOfferView> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _value = TextEditingController();
  final _minOrder = TextEditingController();
  final _maxDiscount = TextEditingController();
  final _usesPerCustomer = TextEditingController();
  final _totalUses = TextEditingController();
  OfferKind _kind = OfferKind.itemDiscount;
  DiscountKind _discount = DiscountKind.percentage;
  _TargetMode _targetMode = _TargetMode.services;
  final Set<int> _serviceIds = {};
  final Set<int> _categoryIds = {};
  final Set<int> _branchIds = {};
  DateTime? _start;
  DateTime? _end;
  final Set<WeekDay> _days = {};
  TimeOfDay? _dailyStart;
  TimeOfDay? _dailyEnd;
  String? _image;

  OfferModel? get _editing => widget.offer;

  @override
  void initState() {
    super.initState();
    final offer = _editing;
    if (offer == null) return;
    String number(num? value) =>
        value == null ? '' : (value % 1 == 0 ? '${value.toInt()}' : '$value');
    _nameAr.text = offer.name.ar;
    _nameEn.text = offer.name.en;
    _descriptionAr.text = offer.description.ar;
    _descriptionEn.text = offer.description.en;
    if (offer.kind != null) _kind = offer.kind!;
    _discount =
        offer.isPercentage ? DiscountKind.percentage : DiscountKind.fixedAmount;
    if (offer.discountType.isEmpty) _discount = DiscountKind.percentage;
    _value.text = number(offer.discountValue);
    _minOrder.text = number(offer.minOrderAmount);
    _maxDiscount.text = number(offer.maxDiscountAmount);
    _usesPerCustomer.text = number(offer.maxUsesPerCustomer);
    _totalUses.text = number(offer.maxTotalUses);
    _serviceIds.addAll(offer.itemIds);
    _categoryIds.addAll(offer.categoryIds);
    if (offer.itemIds.isEmpty && offer.categoryIds.isNotEmpty) {
      _targetMode = _TargetMode.categories;
    }
    _branchIds.addAll(offer.branchIds);
    _start = offer.start;
    _end = offer.end;
    _days.addAll(offer.activeDays);
    _dailyStart = offer.dailyStart;
    _dailyEnd = offer.dailyEnd;
  }

  bool get _percentage =>
      _kind.hasDiscountType && _discount == DiscountKind.percentage;

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _descriptionAr,
      _descriptionEn,
      _value,
      _minOrder,
      _maxDiscount,
      _usesPerCustomer,
      _totalUses,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// A fixed price targets services only, whatever was picked before.
  _TargetMode get _mode =>
      _kind.allowsCategories ? _targetMode : _TargetMode.services;

  List<OfferTargetRequest> get _targets {
    if (!_kind.hasTargets) return const [];
    return switch (_mode) {
      _TargetMode.services => [
        for (final id in _serviceIds) OfferTargetRequest(catalogItemId: id),
      ],
      _TargetMode.categories => [
        for (final id in _categoryIds)
          OfferTargetRequest(catalogCategoryId: id),
      ],
    };
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final start = _start;
    final end = _end;
    // The request can't be built without both dates (both required).
    if (start == null || end == null) {
      showMessage('provider.offer_form.pick_dates'.tr(), value: false);
      return;
    }
    if (_kind.hasTargets && _targets.isEmpty) {
      showMessage('provider.offer_form.pick_target'.tr(), value: false);
      return;
    }
    final request = OfferRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      descriptionAr: _descriptionAr.text.trim(),
      descriptionEn: _descriptionEn.text.trim(),
      kind: _kind,
      discountType: _discount,
      discountValue: double.tryParse(_value.text),
      minOrderAmount:
          _kind == OfferKind.bookingDiscount
              ? double.tryParse(_minOrder.text)
              : null,
      maxDiscountAmount:
          _percentage ? double.tryParse(_maxDiscount.text) : null,
      start: start,
      end: end,
      activeDays: [
        for (final day in WeekDay.values)
          if (_days.contains(day)) day,
      ],
      dailyStartTime: _dailyStart == null ? null : formatHhMm(_dailyStart!),
      dailyEndTime: _dailyEnd == null ? null : formatHhMm(_dailyEnd!),
      maxUsesPerCustomer: int.tryParse(_usesPerCustomer.text),
      maxTotalUses: int.tryParse(_totalUses.text),
      targets: _targets,
      branchIds: _branchIds.toList(),
    );
    final image = _image;
    final useCase = UserCaseState().offersUseCase;
    final editingId = _editing?.id;
    context.read<SubmitCubit>().run(
      () =>
          editingId == null
              ? useCase.create(request)
              : useCase.update(editingId, request),
      then:
          image == null
              ? null
              : (data) async {
                final id = editingId ?? createdId(data);
                if (id == null) return 'provider.offer_form.image_later'.tr();
                final upload = await useCase.uploadImage(id, File(image));
                return upload.isSuccess
                    ? ''
                    : '${'provider.offer_form.image_failed'.tr()}\n'
                        '${SubmitCubit.messageOf(upload)}';
              },
    );
  }

  // ---- Field builders -------------------------------------------------

  Widget _text(
    String key,
    TextEditingController controller, {
    required int maxLength,
    bool optional = false,
    int maxLines = 1,
    TextDirection? textDirection,
  }) {
    return DashField(
      large: true,
      label: 'provider.offer_form.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: 'provider.offer_form.${key}_hint'.tr(),
        maxLines: maxLines,
        textDirection: textDirection,
        inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
      ),
    );
  }

  Widget _amount(
    String key,
    TextEditingController controller, {
    bool optional = false,
    String? suffix,
    bool mutedSuffix = false,
  }) {
    return DashField(
      large: true,
      label: 'provider.offer_form.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: '0',
        suffix: suffix ?? 'dashboard.currency_symbol'.tr(),
        mutedSuffix: mutedSuffix,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [priceInputFormatter],
      ),
    );
  }

  /// A use limit; [digits] keeps it within Swagger's maximum's length.
  Widget _count(String key, TextEditingController controller, int digits) {
    return DashField(
      large: true,
      label: 'provider.offer_form.$key'.tr(),
      optional: true,
      child: DashTextInput(
        controller: controller,
        hint: 'provider.offer_form.unlimited'.tr(),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(digits),
        ],
      ),
    );
  }

  Widget _dateField(String key, DateTime? value, ValueChanged<DateTime> set) {
    return DashField(
      large: true,
      label: 'provider.offer_form.$key'.tr(),
      child: DashPickerField(
        value: value == null ? null : formatDateTime(value),
        hint: 'provider.offer_form.pick_date'.tr(),
        icon: LucideIcons.calendarClock,
        onTap: () async {
          final picked = await pickDateTime(context, value ?? _start);
          if (picked != null) setState(() => set(picked));
        },
      ),
    );
  }

  Widget _timeField(String key, TimeOfDay? value, ValueChanged<TimeOfDay> set) {
    return DashField(
      label: 'provider.offer_form.$key'.tr(),
      child: DashPickerField(
        value: value == null ? null : formatHhMm(value),
        hint: '--:--',
        icon: LucideIcons.clock,
        onTap: () async {
          final picked = await pickTime(
            context,
            value ?? const TimeOfDay(hour: 9, minute: 0),
          );
          if (picked != null) setState(() => set(picked));
        },
      ),
    );
  }

  /// Multi-select chips over a backend list: [ids] holds the picked ones.
  Widget _listChips<T>({
    required ListState<T> state,
    required VoidCallback onRetry,
    required List<({int id, String label})> Function(List<T> items) options,
    required Set<int> ids,
    required String emptyKey,
  }) {
    return DashLoadedChoices(
      loading: state.status == ListStatus.loading,
      error: state.status == ListStatus.failed ? state.message : null,
      onRetry: onRetry,
      builder: (context) {
        final list = options(state.items);
        if (list.isEmpty) return DashNotice(emptyKey.tr());
        return DashChoiceChips<({int id, String label})>(
          options: list,
          labelOf: (option) => option.label,
          isSelected: (option) => ids.contains(option.id),
          onTap:
              (option) => setState(
                () =>
                    ids.contains(option.id)
                        ? ids.remove(option.id)
                        : ids.add(option.id),
              ),
        );
      },
    );
  }

  Widget _servicesChips(String lang) {
    return BlocBuilder<ServicesCubit, ListState<ServiceModel>>(
      builder:
          (context, state) => _listChips<ServiceModel>(
            state: state,
            onRetry: context.read<ServicesCubit>().load,
            options:
                (items) => [
                  for (final service in items)
                    if (service.id != null)
                      (id: service.id!, label: service.name(lang)),
                ],
            ids: _serviceIds,
            emptyKey: 'provider.offer_form.no_services',
          ),
    );
  }

  Widget _categoriesChips(String lang) {
    return BlocBuilder<CatalogCategoriesCubit, ListState<CatalogCategoryModel>>(
      builder:
          (context, state) => _listChips<CatalogCategoryModel>(
            state: state,
            onRetry: context.read<CatalogCategoriesCubit>().load,
            options: (items) => CatalogCategoryModel.flatten(items, lang),
            ids: _categoryIds,
            emptyKey: 'provider.offer_form.no_categories',
          ),
    );
  }

  Widget _branchesChips(String lang) {
    return BlocBuilder<BranchesCubit, ListState<BranchModel>>(
      builder:
          (context, state) => _listChips<BranchModel>(
            state: state,
            onRetry: context.read<BranchesCubit>().load,
            options:
                (items) => [
                  for (final branch in items)
                    if (branch.id != null)
                      (id: branch.id!, label: branch.name(lang)),
                ],
            ids: _branchIds,
            emptyKey: 'provider.offer_form.no_branches',
          ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: AppTextStyles.cairo(
        11,
        weight: FontWeight.w600,
        color: AppColors.muted,
        lineHeight: 18,
      ),
    ),
  );

  // ---- Layout ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    final lang = context.locale.languageCode;
    return DashPage(
      title:
          (_editing == null
                  ? 'provider.offer_form.title'
                  : 'provider.offer_form.title_edit')
              .tr(),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            // 1. Offer type.
            DashSectionTitle(
              'provider.offer_form.section_type'.tr(),
              first: true,
            ),
            DashChoiceChips<OfferKind>(
              options: OfferKind.values,
              labelOf: (kind) => kind.labelKey.tr(),
              isSelected: (kind) => kind == _kind,
              onTap: (kind) => setState(() => _kind = kind),
            ),
            const SizedBox(height: 8),
            DashNotice('provider.offer_form.types_note.${_kind.name}'.tr()),

            // 2. Basic info.
            DashSectionTitle('provider.offer_form.section_basic'.tr()),
            _text('name_ar', _nameAr, maxLength: 150),
            gap,
            _text(
              'name_en',
              _nameEn,
              maxLength: 150,
              textDirection: TextDirection.ltr,
            ),
            gap,
            _text(
              'description_ar',
              _descriptionAr,
              maxLength: 1000,
              optional: true,
              maxLines: 3,
            ),
            gap,
            _text(
              'description_en',
              _descriptionEn,
              maxLength: 1000,
              optional: true,
              maxLines: 3,
              textDirection: TextDirection.ltr,
            ),
            gap,
            DashField(
              large: true,
              label: 'provider.offer_form.image'.tr(),
              optional: true,
              child: DashImagePicker(
                path: _image,
                hint: 'provider.offer_form.image_hint'.tr(),
                dashed: true,
                onTap: () async {
                  final path = await pickImageFromCameraOrGallery(context);
                  if (path != null) setState(() => _image = path);
                },
              ),
            ),

            // 3. The discount / price.
            DashSectionTitle('provider.offer_form.section_value'.tr()),
            if (_kind.hasDiscountType) ...[
              DashField(
                large: true,
                label: 'provider.offer_form.discount_type'.tr(),
                child: DashChoiceChips<DiscountKind>(
                  options: DiscountKind.values,
                  labelOf:
                      (kind) =>
                          'provider.offer_form.discount_types.${kind.name}'
                              .tr(),
                  isSelected: (kind) => kind == _discount,
                  onTap: (kind) => setState(() => _discount = kind),
                ),
              ),
              gap,
            ],
            _amount(
              _kind == OfferKind.fixedPrice ? 'fixed_price' : 'discount_value',
              _value,
              suffix: _percentage ? '%' : null,
              mutedSuffix: _percentage,
            ),
            if (_percentage) ...[
              gap,
              _amount('max_discount', _maxDiscount, optional: true),
              _note('provider.offer_form.max_discount_note'.tr()),
            ],
            if (_kind == OfferKind.bookingDiscount) ...[
              gap,
              _amount('min_booking', _minOrder, optional: true),
            ],

            // 4. What and where it applies.
            DashSectionTitle('provider.offer_form.section_scope'.tr()),
            if (_kind.hasTargets) ...[
              if (_kind.allowsCategories) ...[
                DashField(
                  large: true,
                  label: 'provider.offer_form.applies_to'.tr(),
                  child: DashChoiceChips<_TargetMode>(
                    options: _TargetMode.values,
                    labelOf:
                        (mode) =>
                            'provider.offer_form.target_modes.${mode.name}'
                                .tr(),
                    isSelected: (mode) => mode == _targetMode,
                    onTap: (mode) => setState(() => _targetMode = mode),
                  ),
                ),
                gap,
              ],
              DashField(
                large: true,
                label:
                    (_mode == _TargetMode.services
                            ? 'provider.offer_form.services'
                            : 'provider.offer_form.categories')
                        .tr(),
                child:
                    _mode == _TargetMode.services
                        ? _servicesChips(lang)
                        : _categoriesChips(lang),
              ),
              gap,
            ],
            DashField(
              large: true,
              label: 'provider.offer_form.branches'.tr(),
              optional: true,
              child: _branchesChips(lang),
            ),
            _note('provider.offer_form.branches_note'.tr()),

            // 5. When it runs.
            DashSectionTitle('provider.offer_form.section_period'.tr()),
            _dateField('start', _start, (value) => _start = value),
            gap,
            _dateField('end', _end, (value) => _end = value),
            gap,
            DashField(
              large: true,
              label: 'provider.offer_form.days'.tr(),
              optional: true,
              child: DashChoiceChips<WeekDay>(
                options: WeekDay.values,
                labelOf: (day) => day.labelKey.tr(),
                isSelected: _days.contains,
                onTap:
                    (day) => setState(
                      () =>
                          _days.contains(day)
                              ? _days.remove(day)
                              : _days.add(day),
                    ),
              ),
            ),
            _note('provider.offer_form.days_note'.tr()),
            gap,
            DashFieldLabel(
              'provider.offer_form.daily_hours'.tr(),
              optional: true,
              large: true,
            ),
            const SizedBox(height: 8),
            DashFieldPair(
              // Short labels and `HH:mm`: fits side by side even on small
              // phones.
              minRowWidth: 240,
              first: _timeField(
                'daily_start',
                _dailyStart,
                (value) => _dailyStart = value,
              ),
              second: _timeField(
                'daily_end',
                _dailyEnd,
                (value) => _dailyEnd = value,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _note('provider.offer_form.daily_hours_note'.tr()),
                ),
                if (_dailyStart != null || _dailyEnd != null)
                  Pressable(
                    onTap:
                        () => setState(() {
                          _dailyStart = null;
                          _dailyEnd = null;
                        }),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 0, 0),
                      child: Text(
                        'provider.offer_form.clear_hours'.tr(),
                        style: AppTextStyles.cairo(
                          12,
                          weight: FontWeight.w800,
                          color: AppColors.redDeep,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // 6. Use limits.
            DashSectionTitle('provider.offer_form.section_limits'.tr()),
            DashFieldPair(
              // Long labels: side by side only from ~400 px.
              minRowWidth: 400,
              first: _count('uses_per_customer', _usesPerCustomer, 4),
              second: _count('total_uses', _totalUses, 7),
            ),
            _note('provider.offer_form.limits_note'.tr()),
            const SizedBox(height: 28),
            DashFormActions(
              saveLabel: 'provider.offer_form.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
