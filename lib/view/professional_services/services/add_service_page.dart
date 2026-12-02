import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/provider/catalog_category_model.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/managment/catalog/catalog_categories_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/services/add_category_page.dart';
import 'package:rafeg/view/professional_services/services/option_group_page.dart';
import 'package:rafeg/view/professional_services/services/service_settings_page.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/managment/catalog/service_form_cubit.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds a service = a catalog item (`POST business/catalog/items`,
/// `ManageCatalog`), laid out in the order of Swagger `CatalogItemRequest`:
/// - category (`categoryId`, required: min 1) from
///   `GET business/catalog/categories`;
/// - names (required, max 150), descriptions (optional, max 1000);
/// - `basePrice` (0–99999.999) and `durationMinutes` (5–1440, required for a
///   service provider);
/// - `allowStaffSelection`; images (uploaded after create); `optionGroups`.
///
/// `preparationMinutes` is for restaurants: never sent. Limits are enforced
/// by the inputs where possible; the rest is the backend's 400 messages. A
/// new item is visible; hiding it is the separate status call.
///
/// Pops with `true` once the service is created.
///
/// With [details] (`GET business/catalog/items/{id}`) it edits the service
/// (`PUT {id}`), prefilled; its current images can be deleted
/// (`DELETE {id}/images/{imageId}`) or made the main one
/// (`PUT {id}/images/order`) right away, and new ones are uploaded after
/// saving.
class AddServicePage extends StatelessWidget {
  final ServiceDetails? details;

  const AddServicePage({super.key, this.details});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ServiceFormCubit()),
        BlocProvider(create: (_) => CatalogCategoriesCubit()),
      ],
      child: _AddServiceView(details: details),
    );
  }
}

class _AddServiceView extends StatefulWidget {
  final ServiceDetails? details;

  const _AddServiceView({this.details});

  @override
  State<_AddServiceView> createState() => _AddServiceViewState();
}

class _AddServiceViewState extends State<_AddServiceView> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _descriptionAr = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _price = TextEditingController();
  final _duration = TextEditingController();
  int? _categoryId;
  bool _staffSelection = false;

  /// Local paths, uploaded after the service is created; the first is the
  /// main image.
  final List<String> _images = [];
  final List<CatalogOptionGroupRequest> _groups = [];

  /// Editing: the current images (managed right away).
  late List<({int? id, String url})> _remote = [...?widget.details?.images];

  ServiceDetails? get _editing => widget.details;

  @override
  void initState() {
    super.initState();
    final details = _editing;
    if (details == null) return;
    final service = details.service;
    _nameAr.text = service.nameAr;
    _nameEn.text = service.nameEn;
    _descriptionAr.text = service.descriptionAr;
    _descriptionEn.text = service.descriptionEn;
    _price.text = service.price.toStringAsFixed(3);
    if (service.durationMinutes != null) {
      _duration.text = '${service.durationMinutes}';
    }
    _categoryId = details.categoryId;
    _staffSelection = details.allowStaffSelection;
    _groups.addAll(details.optionGroups);
  }

  void _show(ApiResult<dynamic> result, String successKey) => showMessage(
    result.isSuccess
        ? (result.messageAsString.isNotEmpty
            ? result.messageAsString
            : successKey.tr())
        : SubmitCubit.messageOf(result),
    value: result.isSuccess,
  );

  Future<void> _deleteRemote(({int? id, String url}) image) async {
    final itemId = _editing?.service.id;
    if (itemId == null || image.id == null) return;
    showBoatToast();
    final result = await UserCaseState().catalogUseCase.deleteItemImage(
      itemId,
      image.id!,
    );
    closeAllLoading();
    if (!mounted) return;
    if (result.isSuccess) {
      setState(() => _remote = [..._remote]..remove(image));
    }
    _show(result, 'provider.ads.image_deleted');
  }

  Future<void> _makeMain(({int? id, String url}) image) async {
    final itemId = _editing?.service.id;
    if (itemId == null || image.id == null) return;
    final order = [
      image,
      for (final other in _remote)
        if (other != image) other,
    ];
    showBoatToast();
    final result = await UserCaseState().catalogUseCase.reorderItemImages(
      itemId,
      [
        for (final item in order)
          if (item.id != null) item.id!,
      ],
    );
    closeAllLoading();
    if (!mounted) return;
    if (result.isSuccess) setState(() => _remote = order);
    _show(result, 'provider.ads.images_ordered');
  }

  Future<void> _addImage() async {
    final path = await pickImageFromCameraOrGallery(context);
    if (path != null) setState(() => _images.add(path));
  }

  Future<void> _editGroup([int? index]) async {
    final group = await To(
      context,
      OptionGroupPage(initial: index == null ? null : _groups[index]),
    );
    if (group is! CatalogOptionGroupRequest) return;
    setState(() {
      if (index == null) {
        _groups.add(group);
      } else {
        _groups[index] = group;
      }
    });
  }

  /// No category yet: add one, then reload the list and pick it when it's
  /// the only one.
  Future<void> _addCategory() async {
    final added = await To(context, const AddCategoryPage());
    if (added != true || !mounted) return;
    final cubit = context.read<CatalogCategoriesCubit>();
    await cubit.load();
    if (!mounted || _categoryId != null) return;
    final options = CatalogCategoryModel.flatten(
      cubit.state.items,
      context.locale.languageCode,
    );
    if (options.length == 1) setState(() => _categoryId = options.first.id);
  }

  /// The category chips (main and sub-categories), a loader, the load
  /// error with a retry, or an "add a category first" prompt.
  Widget _categoryBody() {
    return BlocBuilder<CatalogCategoriesCubit, ListState<CatalogCategoryModel>>(
      builder: (context, state) {
        final cubit = context.read<CatalogCategoriesCubit>();
        switch (state.status) {
          case ListStatus.loading:
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          case ListStatus.failed:
            return Row(
              children: [
                Expanded(
                  child: Text(
                    state.message,
                    style: AppTextStyles.cairo(12, color: AppColors.redDeep),
                  ),
                ),
                Pressable(
                  onTap: cubit.load,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      'general.retry'.tr(),
                      style: AppTextStyles.cairo(
                        12,
                        weight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            );
          case ListStatus.loaded:
            final options = CatalogCategoryModel.flatten(
              state.items,
              context.locale.languageCode,
            );
            if (options.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashNotice('provider.service_form.no_categories'.tr()),
                  const SizedBox(height: 8),
                  _OutlinedAdd(
                    label: 'provider.service_form.add_category'.tr(),
                    onTap: _addCategory,
                  ),
                ],
              );
            }
            return DashChoiceChips<({int id, String label})>(
              options: options,
              labelOf: (option) => option.label,
              isSelected: (option) => option.id == _categoryId,
              onTap: (option) => setState(() => _categoryId = option.id),
            );
        }
      },
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _descriptionAr,
      _descriptionEn,
      _price,
      _duration,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final request = CatalogItemRequest(
      categoryId: _categoryId,
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      descriptionAr: _descriptionAr.text.trim(),
      descriptionEn: _descriptionEn.text.trim(),
      basePrice: double.tryParse(_price.text),
      durationMinutes: int.tryParse(_duration.text),
      allowStaffSelection: _staffSelection,
      optionGroups: [
        for (final (index, group) in _groups.indexed)
          CatalogOptionGroupRequest(
            id: group.id,
            nameAr: group.nameAr,
            nameEn: group.nameEn,
            minSelections: group.minSelections,
            maxSelections: group.maxSelections,
            sortOrder: index,
            options: group.options,
          ),
      ],
    );
    final images = [for (final path in _images) File(path)];
    final cubit = context.read<ServiceFormCubit>();
    final id = _editing?.service.id;
    if (id != null) {
      cubit.update(id, request, images);
    } else {
      cubit.create(request, images);
    }
  }

  void _onState(BuildContext context, ServiceFormState state) {
    switch (state.status) {
      case SubmitStatus.loading:
        showBoatToast();
      case SubmitStatus.success:
        closeAllLoading();
        final saved =
            state.message.isNotEmpty
                ? state.message
                : 'provider.service_form.saved'.tr();
        if (state.warning.isEmpty) {
          showMessage(saved, value: true);
        } else {
          AppToast.warning('$saved\n${state.warning}');
        }
        if (_editing != null) {
          Navigator.of(context).pop(true);
          return;
        }
        // Guide section 11, step 2: each service's booking settings.
        final id = state.itemId;
        if (id != null) {
          ToRemove(
            context,
            ServiceSettingsPage(itemId: id, isNewService: true),
          );
        } else {
          Navigator.of(context).pop(true);
        }
      case SubmitStatus.failure:
        closeAllLoading();
        showMessage(state.message, value: false);
      case SubmitStatus.idle:
        break;
    }
  }

  Widget _input(
    String key,
    TextEditingController controller, {
    required int maxLength,
    bool optional = false,
    int maxLines = 1,
    TextDirection? textDirection,
  }) {
    return DashField(
      large: true,
      label: 'provider.service_form.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: 'provider.service_form.${key}_hint'.tr(),
        maxLines: maxLines,
        textDirection: textDirection,
        inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
      ),
    );
  }

  Widget _note(String key) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      'provider.service_form.$key'.tr(),
      style: AppTextStyles.cairo(
        11,
        weight: FontWeight.w600,
        color: AppColors.muted,
        lineHeight: 18,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return BlocListener<ServiceFormCubit, ServiceFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _onState,
      child: DashPage(
        title:
            (_editing == null
                    ? 'provider.service_form.title_add'
                    : 'provider.service_form.title_edit')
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
              // 1. Basic info: category + names.
              DashSectionTitle(
                'provider.service_form.section_basic'.tr(),
                first: true,
              ),
              DashField(
                large: true,
                label: 'provider.service_form.category'.tr(),
                child: _categoryBody(),
              ),
              gap,
              _input('name_ar', _nameAr, maxLength: 150),
              gap,
              _input(
                'name_en',
                _nameEn,
                maxLength: 150,
                textDirection: TextDirection.ltr,
              ),
              // 2. Descriptions (optional).
              DashSectionTitle(
                'provider.service_form.section_description'.tr(),
              ),
              _input(
                'description_ar',
                _descriptionAr,
                maxLength: 1000,
                optional: true,
                maxLines: 3,
              ),
              gap,
              _input(
                'description_en',
                _descriptionEn,
                maxLength: 1000,
                optional: true,
                maxLines: 3,
                textDirection: TextDirection.ltr,
              ),
              // 3. Price and duration.
              DashSectionTitle('provider.service_form.section_price'.tr()),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DashField(
                      large: true,
                      label: 'provider.service_form.price'.tr(),
                      child: DashTextInput(
                        controller: _price,
                        hint: '0.000',
                        suffix: 'dashboard.currency_symbol'.tr(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [priceInputFormatter],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DashField(
                      large: true,
                      label: 'provider.service_form.duration'.tr(),
                      child: DashTextInput(
                        controller: _duration,
                        hint: 'provider.service_form.duration_hint'.tr(),
                        suffix: 'provider.service_form.minutes'.tr(),
                        mutedSuffix: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              _note('duration_note'),
              // 4. Booking.
              DashSectionTitle('provider.service_form.section_booking'.tr()),
              DashSwitchRow(
                large: true,
                label: 'provider.service_form.staff_selection'.tr(),
                activeLabel: '',
                inactiveLabel: '',
                value: _staffSelection,
                onChanged: (value) => setState(() => _staffSelection = value),
              ),
              _note('staff_selection_note'),
              // 5. Images and options (optional).
              DashSectionTitle('provider.service_form.section_extras'.tr()),
              DashField(
                large: true,
                label: 'provider.service_form.images'.tr(),
                optional: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_remote.isNotEmpty) ...[
                      _RemoteImages(
                        images: _remote,
                        onDelete: _deleteRemote,
                        onMain: _makeMain,
                      ),
                      const SizedBox(height: 10),
                    ],
                    _ImagesGrid(
                      images: _images,
                      onAdd: _addImage,
                      onRemove:
                          (index) => setState(() => _images.removeAt(index)),
                    ),
                  ],
                ),
              ),
              gap,
              DashField(
                large: true,
                label: 'provider.service_form.option_groups'.tr(),
                optional: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'provider.service_form.option_groups_note'.tr(),
                        style: AppTextStyles.cairo(
                          11,
                          weight: FontWeight.w600,
                          color: AppColors.muted,
                          lineHeight: 18,
                        ),
                      ),
                    ),
                    for (final (index, group) in _groups.indexed) ...[
                      _GroupTile(
                        group: group,
                        onTap: () => _editGroup(index),
                        onRemove: () => setState(() => _groups.removeAt(index)),
                      ),
                      const SizedBox(height: 8),
                    ],
                    _OutlinedAdd(
                      label: 'provider.service_form.add_option_group'.tr(),
                      onTap: _editGroup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              DashFormActions(
                saveLabel: 'provider.service_form.save'.tr(),
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editing: the current images; the first is the main one.
class _RemoteImages extends StatelessWidget {
  final List<({int? id, String url})> images;
  final ValueChanged<({int? id, String url})> onDelete;
  final ValueChanged<({int? id, String url})> onMain;

  const _RemoteImages({
    required this.images,
    required this.onDelete,
    required this.onMain,
  });

  Widget _round(IconData icon, VoidCallback onTap) => Pressable(
    onTap: onTap,
    child: CircleAvatar(
      radius: 12,
      backgroundColor: Colors.black54,
      child: Icon(icon, size: 13, color: Colors.white),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (index, image) in images.indexed)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  image.url,
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                  errorBuilder:
                      (_, __, ___) => Container(
                        width: 84,
                        height: 84,
                        color: AppColors.neutralFill,
                      ),
                ),
              ),
              if (image.id != null)
                PositionedDirectional(
                  top: 4,
                  end: 4,
                  child: Row(
                    children: [
                      if (index > 0) ...[
                        _round(LucideIcons.star, () => onMain(image)),
                        const SizedBox(width: 4),
                      ],
                      _round(LucideIcons.trash2, () => onDelete(image)),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// The picked images as square thumbnails (the first tagged as the main one)
/// and an add tile.
class _ImagesGrid extends StatelessWidget {
  final List<String> images;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const _ImagesGrid({
    required this.images,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    const size = 92.0;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (index, path) in images.indexed)
          SizedBox(
            width: size,
            height: size,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(path), fit: BoxFit.cover),
                  if (index == 0)
                    PositionedDirectional(
                      start: 0,
                      end: 0,
                      bottom: 0,
                      child: Container(
                        color: AppColors.primary.withValues(alpha: 0.85),
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'provider.service_form.main_image'.tr(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.cairo(
                            10,
                            weight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  PositionedDirectional(
                    top: 4,
                    end: 4,
                    child: Pressable(
                      onTap: () => onRemove(index),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Color(0x99000000),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.x,
                          size: 12,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Pressable(
          onTap: onAdd,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.neutralFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.fieldBorder),
            ),
            child: const Icon(
              LucideIcons.imagePlus,
              size: 26,
              color: AppColors.hint,
            ),
          ),
        ),
      ],
    );
  }
}

/// One option group: its name, how many to pick and its options.
class _GroupTile extends StatelessWidget {
  final CatalogOptionGroupRequest group;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _GroupTile({
    required this.group,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    String name(String ar, String en) =>
        lang == 'en' && en.isNotEmpty ? en : ar;
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: DashCard(
        padding: const EdgeInsets.all(12),
        radius: 12,
        child: Row(
          children: [
            const Icon(
              LucideIcons.listChecks,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name(group.nameAr, group.nameEn),
                    style: AppTextStyles.cairo(13, weight: FontWeight.w700),
                  ),
                  Text(
                    [
                      for (final option in group.options)
                        name(option.nameAr, option.nameEn),
                    ].join('، '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cairo(
                      11,
                      weight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    (group.minSelections == 0
                            ? 'provider.option_group.summary_optional'
                            : 'provider.option_group.summary_required')
                        .tr(
                          namedArgs: {
                            'min': '${group.minSelections}',
                            'max': '${group.maxSelections}',
                          },
                        ),
                    style: AppTextStyles.cairo(
                      10,
                      weight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            Pressable(
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.trash2,
                  size: 18,
                  color: AppColors.redDeep,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An outlined "+ label" button.
class _OutlinedAdd extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlinedAdd({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.plus, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
