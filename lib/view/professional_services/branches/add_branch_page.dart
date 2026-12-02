import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/managment/branches/branch_form_cubit.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show LoadStatus, SubmitStatus;
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/device_location.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/branches/location_picker_page.dart';
import 'package:rafeg/view/professional_services/branches/working_hours_page.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds a branch (`POST business/branches`, `ManageBranches`) with the fields
/// of Swagger `BranchRequest`. The location (`latitude` / `longitude` only)
/// starts from the device's position and is adjusted on a map
/// ([LocationPickerPage]) (Eng. Ola). The
/// branch's delivery options are for restaurants and stores, so they aren't
/// shown. Required fields are checked by the backend (its 400 messages).
///
/// Pops with `true` once the branch is created. With [branch] (its
/// details, `GET business/branches/{id}`) it edits it instead
/// (`PUT business/branches/{id}`), prefilled; the working hours are their
/// own screen.
class AddBranchPage extends StatelessWidget {
  final BranchModel? branch;

  const AddBranchPage({super.key, this.branch});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BranchFormCubit(),
      child: _AddBranchView(branch: branch),
    );
  }
}

class _AddBranchView extends StatefulWidget {
  final BranchModel? branch;

  const _AddBranchView({this.branch});

  @override
  State<_AddBranchView> createState() => _AddBranchViewState();
}

class _AddBranchViewState extends State<_AddBranchView> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _block = TextEditingController();
  final _street = TextEditingController();
  final _avenue = TextEditingController();
  final _building = TextEditingController();
  final _notes = TextEditingController();
  final _phone = TextEditingController();
  Governorate? _governorate;
  Area? _area;
  LatLng? _location;

  BranchModel? get _editing => widget.branch;

  @override
  void initState() {
    super.initState();
    final branch = _editing;
    if (branch == null) return;
    _nameAr.text = branch.nameAr;
    _nameEn.text = branch.nameEn;
    _block.text = branch.block;
    _street.text = branch.street;
    _avenue.text = branch.avenue;
    _building.text = branch.building;
    _notes.text = branch.addressNotes;
    final digits = (branch.phone ?? '').replaceAll(RegExp(r'\D'), '');
    _phone.text =
        digits.startsWith('965') && digits.length > 8
            ? digits.substring(3)
            : digits;
    if (branch.latitude != null && branch.longitude != null) {
      _location = LatLng(branch.latitude!, branch.longitude!);
    }
  }

  /// Picks the branch's governorate and area once the areas load (edit).
  void _prefillArea(BranchFormState state) {
    final areaId = _editing?.areaId;
    if (areaId == null || _area != null) return;
    for (final governorate in state.governorates) {
      for (final area in governorate.areas) {
        if (area.id == areaId) {
          setState(() {
            _governorate = governorate;
            _area = area;
          });
          return;
        }
      }
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _block,
      _street,
      _avenue,
      _building,
      _notes,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _lang => context.locale.languageCode;

  /// The areas aren't loaded (failed): retry instead of an empty sheet.
  bool _ensureAreas() {
    final cubit = context.read<BranchFormCubit>();
    if (cubit.state.areasStatus == LoadStatus.loaded) return true;
    if (cubit.state.areasStatus == LoadStatus.failed) cubit.loadAreas();
    return false;
  }

  Future<void> _pickGovernorate() async {
    if (!_ensureAreas()) return;
    final picked = await showOptionsSheet<Governorate>(
      context: context,
      title: 'dashboard.branch_form.governorate'.tr(),
      options: context.read<BranchFormCubit>().state.governorates,
      labelOf: (item) => item.name(_lang),
      selected: _governorate,
    );
    if (picked == null || picked == _governorate) return;
    setState(() {
      _governorate = picked;
      _area = null;
    });
  }

  Future<void> _pickArea() async {
    final governorate = _governorate;
    if (governorate == null) {
      AppToast.info('dashboard.branch_form.governorate_first'.tr());
      return;
    }
    final picked = await showOptionsSheet<Area>(
      context: context,
      title: 'dashboard.branch_form.area'.tr(),
      options: governorate.areas,
      labelOf: (item) => item.name(_lang),
      selected: _area,
    );
    if (picked != null) setState(() => _area = picked);
  }

  /// The device's position as the starting value (first time only), then
  /// the map to move the pin.
  Future<void> _pickLocation() async {
    var initial = _location;
    if (initial == null) {
      showBoatToast();
      final position = await DeviceLocation.current();
      closeAllLoading();
      if (!mounted) return;
      if (position != null) {
        initial = LatLng(position.latitude, position.longitude);
      }
    }
    final picked = await To(context, LocationPickerPage(initial: initial));
    if (picked is LatLng && mounted) setState(() => _location = picked);
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final phone = _phone.text.trim();
    // Optional, but a typed number must be valid (PhoneValidation).
    if (phone.isNotEmpty) {
      final error = PhoneValidation.validate(phone);
      if (error != null) {
        showMessage(error, value: false);
        return;
      }
    }
    final request = BranchRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      areaId: _area?.id,
      block: _block.text.trim(),
      street: _street.text.trim(),
      avenue: _avenue.text.trim(),
      building: _building.text.trim(),
      addressNotes: _notes.text.trim(),
      latitude: _location?.latitude,
      longitude: _location?.longitude,
      phone: phone,
    );
    final cubit = context.read<BranchFormCubit>();
    final id = _editing?.id;
    if (id != null) {
      cubit.update(id, request);
    } else {
      cubit.create(request);
    }
  }

  void _onState(BuildContext context, BranchFormState state) {
    switch (state.submitStatus) {
      case SubmitStatus.loading:
        showBoatToast();
      case SubmitStatus.success:
        closeAllLoading();
        showMessage(
          state.message.isNotEmpty
              ? state.message
              : 'dashboard.branch_form.saved'.tr(),
          value: true,
        );
        if (_editing != null) {
          Navigator.of(context).pop(true);
          return;
        }
        // A new branch is closed until its hours are saved (guide).
        final id = state.branchId;
        if (id != null) {
          ToRemove(context, WorkingHoursPage(branchId: id, isNewBranch: true));
        } else {
          AppToast.warning('dashboard.branch_form.hours_later'.tr());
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
    bool optional = false,
    int maxLines = 1,
    TextDirection? textDirection,
  }) {
    return DashField(
      label: 'dashboard.branch_form.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: 'dashboard.branch_form.${key}_hint'.tr(),
        maxLines: maxLines,
        textDirection: textDirection,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 24);
    return MultiBlocListener(
      listeners: [
        BlocListener<BranchFormCubit, BranchFormState>(
          listenWhen: (a, b) => a.submitStatus != b.submitStatus,
          listener: _onState,
        ),
        BlocListener<BranchFormCubit, BranchFormState>(
          listenWhen: (a, b) => a.areasStatus != b.areasStatus,
          listener: (context, state) => _prefillArea(state),
        ),
      ],
      child: DashPage(
        title:
            (_editing == null
                    ? 'dashboard.branch_form.title_add'
                    : 'dashboard.branch_form.title_edit')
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
              _input('name_ar', _nameAr),
              gap,
              _input('name_en', _nameEn, textDirection: TextDirection.ltr),
              gap,
              BlocBuilder<BranchFormCubit, BranchFormState>(
                buildWhen: (a, b) => a.areasStatus != b.areasStatus,
                builder: (context, state) {
                  return DashField(
                    label: 'dashboard.branch_form.governorate'.tr(),
                    child: DashPickerField(
                      value: _governorate?.name(_lang),
                      hint:
                          switch (state.areasStatus) {
                            LoadStatus.loading =>
                              'dashboard.branch_form.areas_loading',
                            LoadStatus.failed =>
                              'dashboard.branch_form.areas_failed',
                            LoadStatus.loaded =>
                              'dashboard.branch_form.governorate_hint',
                          }.tr(),
                      icon:
                          state.areasStatus == LoadStatus.failed
                              ? LucideIcons.refreshCw
                              : LucideIcons.chevronDown,
                      onTap: _pickGovernorate,
                    ),
                  );
                },
              ),
              gap,
              DashField(
                label: 'dashboard.branch_form.area'.tr(),
                child: DashPickerField(
                  value: _area?.name(_lang),
                  hint: 'dashboard.branch_form.area_hint'.tr(),
                  onTap: _pickArea,
                ),
              ),
              gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _input('block', _block)),
                  const SizedBox(width: 16),
                  Expanded(child: _input('street', _street)),
                ],
              ),
              gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _input('avenue', _avenue, optional: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _input('building', _building)),
                ],
              ),
              gap,
              _input('address_notes', _notes, optional: true, maxLines: 3),
              gap,
              DashField(
                label: 'dashboard.branch_form.location'.tr(),
                child: _LocationTile(location: _location, onTap: _pickLocation),
              ),
              gap,
              DashField(
                label: 'dashboard.branch_form.phone'.tr(),
                optional: true,
                child: Row(
                  children: [
                    Expanded(
                      child: DashTextInput(
                        controller: _phone,
                        hint: 'auth.login.phone_hint'.tr(),
                        keyboardType: TextInputType.phone,
                        inputFormatters: PhoneValidation.formatters,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 80,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.fieldBorder),
                      ),
                      child: Text(
                        '+965',
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.cairo(14, lineHeight: 26.2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              DashFormActions(
                saveLabel: 'dashboard.branch_form.save'.tr(),
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Pick the location on the map", then the picked coordinates (tap again
/// to adjust).
class _LocationTile extends StatelessWidget {
  final LatLng? location;
  final VoidCallback onTap;

  const _LocationTile({required this.location, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final position = location;
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                position == null
                    ? 'dashboard.branch_form.location_hint'.tr()
                    : 'dashboard.branch_form.location_set'.tr(
                      namedArgs: {
                        'lat': position.latitude.toStringAsFixed(5),
                        'lng': position.longitude.toStringAsFixed(5),
                      },
                    ),
                style: AppTextStyles.cairo(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                  lineHeight: 22.5,
                ),
              ),
            ),
            Icon(
              position == null ? LucideIcons.map : LucideIcons.mapPin,
              size: 20,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
