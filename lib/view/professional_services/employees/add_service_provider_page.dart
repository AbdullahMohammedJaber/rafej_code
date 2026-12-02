import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/created_id.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/provider/services_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds a service provider (`POST business/service-staff`, `ManageCatalog`):
/// the person customers book (a stylist, a therapist), not an app account.
/// Laid out in the order of Swagger `ServiceStaffRequest`:
/// - `nameAr` / `nameEn` (required, max 100), `gender` (`Male|Female`; not
///   nullable in Swagger, so it's picked here rather than left to a default);
/// - `titleAr` / `titleEn` (max 100), `bioAr` / `bioEn` (max 500);
/// - `services` (required, at least one): `{catalogItemId, priceOverride?
///   (0–100000), durationOverride? (5–1440)}`; empty overrides = the
///   service's own price / duration.
///
/// The photo is uploaded after the person exists (`POST {id}/photo`). Their
/// weekly hours and time off are separate calls, after adding. The services
/// list uses unconfirmed keys (`ServiceModel`).
///
/// With [provider] (its details, `GET business/service-staff/{id}`) it edits
/// it (`PUT {id}`, the services are replaced) prefilled; a newly picked
/// photo replaces the old one.
class AddServiceProviderPage extends StatelessWidget {
  final ServiceProviderModel? provider;

  const AddServiceProviderPage({super.key, this.provider});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SubmitCubit()),
        BlocProvider(create: (_) => ServicesCubit()),
      ],
      child: SubmitListener(
        successKey: 'provider.provider_form.saved',
        child: _AddServiceProviderView(provider: provider),
      ),
    );
  }
}

/// The optional own price / duration of one picked service.
class _ServiceOverride {
  final ServiceModel service;
  final price = TextEditingController();
  final duration = TextEditingController();

  _ServiceOverride(this.service);

  StaffServiceItem toItem() => StaffServiceItem(
    catalogItemId: service.id!,
    priceOverride: double.tryParse(price.text),
    durationOverride: int.tryParse(duration.text),
  );

  void dispose() {
    price.dispose();
    duration.dispose();
  }
}

class _AddServiceProviderView extends StatefulWidget {
  final ServiceProviderModel? provider;

  const _AddServiceProviderView({this.provider});

  @override
  State<_AddServiceProviderView> createState() =>
      _AddServiceProviderViewState();
}

class _AddServiceProviderViewState extends State<_AddServiceProviderView> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _titleAr = TextEditingController();
  final _titleEn = TextEditingController();
  final _bioAr = TextEditingController();
  final _bioEn = TextEditingController();
  Gender? _gender;
  String? _photo;

  /// The picked services by id, in the order they were picked.
  final Map<int, _ServiceOverride> _services = {};

  ServiceProviderModel? get _editing => widget.provider;

  /// Editing: the provider's services, matched to the services list once it
  /// loads ([_prefillServices]).
  bool _servicesPrefilled = false;

  @override
  void initState() {
    super.initState();
    final provider = _editing;
    if (provider == null) return;
    _nameAr.text = provider.name.ar;
    _nameEn.text = provider.name.en;
    _titleAr.text = provider.title.ar;
    _titleEn.text = provider.title.en;
    _bioAr.text = provider.bio.ar;
    _bioEn.text = provider.bio.en;
    for (final gender in Gender.values) {
      if (gender.value == provider.gender) _gender = gender;
    }
  }

  void _prefillServices(List<ServiceModel> all) {
    final provider = _editing;
    if (provider == null || _servicesPrefilled) return;
    _servicesPrefilled = true;
    setState(() {
      for (final item in provider.services) {
        for (final service in all) {
          if (service.id != item.catalogItemId) continue;
          final override = _ServiceOverride(service);
          if (item.priceOverride != null) {
            override.price.text = item.priceOverride!.toStringAsFixed(3);
          }
          if (item.durationOverride != null) {
            override.duration.text = '${item.durationOverride}';
          }
          _services[service.id!] = override;
        }
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _titleAr,
      _titleEn,
      _bioAr,
      _bioEn,
    ]) {
      controller.dispose();
    }
    for (final item in _services.values) {
      item.dispose();
    }
    super.dispose();
  }

  void _toggleService(ServiceModel service) {
    final id = service.id;
    if (id == null) return;
    setState(() {
      final removed = _services.remove(id);
      if (removed != null) {
        removed.dispose();
      } else {
        _services[id] = _ServiceOverride(service);
      }
    });
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final gender = _gender;
    // Swagger's `gender` isn't nullable: leaving it out would save the
    // backend's default, so it must be picked.
    if (gender == null) {
      showMessage('provider.provider_form.pick_gender'.tr(), value: false);
      return;
    }
    final request = ServiceStaffRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      titleAr: _titleAr.text.trim(),
      titleEn: _titleEn.text.trim(),
      bioAr: _bioAr.text.trim(),
      bioEn: _bioEn.text.trim(),
      gender: gender,
      services: [for (final item in _services.values) item.toItem()],
    );
    final photo = _photo;
    final useCase = UserCaseState().staffUseCase;
    final editingId = _editing?.id;
    context.read<SubmitCubit>().run(
      () =>
          editingId == null
              ? useCase.createProvider(request)
              : useCase.updateProvider(editingId, request),
      then:
          photo == null
              ? null
              : (data) async {
                final id = editingId ?? createdId(data);
                if (id == null) {
                  return 'provider.provider_form.photo_later'.tr();
                }
                final upload = await useCase.uploadProviderPhoto(
                  id,
                  File(photo),
                );
                return upload.isSuccess
                    ? ''
                    : '${'provider.provider_form.photo_failed'.tr()}\n'
                        '${SubmitCubit.messageOf(upload)}';
              },
    );
  }

  Widget _input(
    String key,
    TextEditingController controller, {
    required int maxLength,
    bool optional = false,
    int maxLines = 1,
    bool english = false,
  }) {
    return DashField(
      large: true,
      label: 'provider.provider_form.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: 'provider.provider_form.${key}_hint'.tr(),
        maxLines: maxLines,
        textDirection: english ? TextDirection.ltr : null,
        inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
      ),
    );
  }

  /// The service chips, then a card per picked service for its own price
  /// and duration.
  Widget _servicesBody(String lang) {
    return BlocConsumer<ServicesCubit, ListState<ServiceModel>>(
      listenWhen: (a, b) => b.status == ListStatus.loaded,
      listener: (context, state) => _prefillServices(state.items),
      builder:
          (context, state) => DashLoadedChoices(
            loading: state.status == ListStatus.loading,
            error: state.status == ListStatus.failed ? state.message : null,
            onRetry: context.read<ServicesCubit>().load,
            builder: (context) {
              final services = [
                for (final service in state.items)
                  if (service.id != null) service,
              ];
              if (services.isEmpty) {
                return DashNotice('provider.provider_form.no_services'.tr());
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashChoiceChips<ServiceModel>(
                    options: services,
                    labelOf: (service) => service.name(lang),
                    isSelected: (service) => _services.containsKey(service.id),
                    onTap: _toggleService,
                  ),
                  for (final item in _services.values) ...[
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      key: ObjectKey(item),
                      offsetY: 10,
                      child: _ServiceOverrideCard(
                        item: item,
                        lang: lang,
                        onRemove: () => _toggleService(item.service),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    final lang = context.locale.languageCode;
    return DashPage(
      title:
          (_editing == null
                  ? 'provider.provider_form.title'
                  : 'provider.provider_form.title_edit')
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
            // 1. Basic info.
            DashSectionTitle(
              'provider.provider_form.section_basic'.tr(),
              first: true,
            ),
            DashField(
              large: true,
              label: 'provider.provider_form.photo'.tr(),
              optional: true,
              child: DashImagePicker(
                path: _photo,
                hint:
                    (_editing?.photoUrl != null
                            ? 'provider.business_profile.replace_image'
                            : 'provider.provider_form.photo_hint')
                        .tr(),
                onTap: () async {
                  final path = await pickImageFromCameraOrGallery(context);
                  if (path != null) setState(() => _photo = path);
                },
              ),
            ),
            gap,
            _input('name_ar', _nameAr, maxLength: 100),
            gap,
            _input('name_en', _nameEn, maxLength: 100, english: true),
            gap,
            DashField(
              large: true,
              label: 'provider.provider_form.gender'.tr(),
              child: DashChoiceChips<Gender>(
                options: Gender.values,
                labelOf: (gender) => 'provider.gender.${gender.name}'.tr(),
                isSelected: (gender) => gender == _gender,
                onTap: (gender) => setState(() => _gender = gender),
              ),
            ),

            // 2. What customers read about them.
            DashSectionTitle('provider.provider_form.section_profile'.tr()),
            _input('title_ar', _titleAr, maxLength: 100, optional: true),
            gap,
            _input(
              'title_en',
              _titleEn,
              maxLength: 100,
              optional: true,
              english: true,
            ),
            gap,
            _input(
              'bio_ar',
              _bioAr,
              maxLength: 500,
              optional: true,
              maxLines: 3,
            ),
            gap,
            _input(
              'bio_en',
              _bioEn,
              maxLength: 500,
              optional: true,
              maxLines: 3,
              english: true,
            ),

            // 3. The services they give (required).
            DashSectionTitle('provider.provider_form.section_services'.tr()),
            _servicesBody(lang),
            const SizedBox(height: 6),
            Text(
              'provider.provider_form.services_note'.tr(),
              style: AppTextStyles.cairo(
                11,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 18,
              ),
            ),
            if (_editing == null) ...[
              gap,
              DashNotice(
                'provider.provider_form.hours_later'.tr(),
                icon: LucideIcons.calendarClock,
              ),
            ],
            const SizedBox(height: 28),
            DashFormActions(
              saveLabel: 'provider.provider_form.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// One picked service: its name, base price / duration as hints, and the
/// optional own price and duration for this person.
class _ServiceOverrideCard extends StatelessWidget {
  final _ServiceOverride item;
  final String lang;
  final VoidCallback onRemove;

  const _ServiceOverrideCard({
    required this.item,
    required this.lang,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final service = item.service;
    final baseDuration = service.durationMinutes;
    return DashCard(
      padding: const EdgeInsets.all(12),
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.scissors,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  service.name(lang),
                  style: AppTextStyles.cairo(13, weight: FontWeight.w800),
                ),
              ),
              Pressable(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(LucideIcons.x, size: 16, color: AppColors.hint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DashFieldPair(
            minRowWidth: 260,
            first: DashField(
              label: 'provider.provider_form.own_price'.tr(),
              optional: true,
              child: DashTextInput(
                controller: item.price,
                // The service's own price (the currency is the suffix).
                hint: service.price.toStringAsFixed(3),
                suffix: 'dashboard.currency_symbol'.tr(),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [priceInputFormatter],
              ),
            ),
            second: DashField(
              label: 'provider.provider_form.own_duration'.tr(),
              optional: true,
              child: DashTextInput(
                controller: item.duration,
                hint: baseDuration == null ? '—' : '$baseDuration',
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
    );
  }
}
