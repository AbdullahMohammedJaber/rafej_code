import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/data/response/registration/registration_info.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// A rejected owner edits the request and sends it again
/// (`PUT business/registration`, decided by Eng. Ola). Prefilled from
/// `GET business/registration` ([initial]). The files are optional: a new
/// one replaces the old. After saving the status returns to
/// `PendingReview`. Not in Figma.
///
/// Pops with `true` once sent.
class ResubmitRegistrationPage extends StatelessWidget {
  final RegistrationInfo? initial;

  const ResubmitRegistrationPage({super.key, this.initial});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: SubmitListener(
        successKey: 'auth.register.resubmit.saved',
        child: _ResubmitView(initial: initial),
      ),
    );
  }
}

class _ResubmitView extends StatefulWidget {
  final RegistrationInfo? initial;

  const _ResubmitView({required this.initial});

  @override
  State<_ResubmitView> createState() => _ResubmitViewState();
}

class _ResubmitViewState extends State<_ResubmitView> {
  late final _nameAr = TextEditingController(text: widget.initial?.nameAr);
  late final _nameEn = TextEditingController(text: widget.initial?.nameEn);
  late final _descriptionAr = TextEditingController(
    text: widget.initial?.descriptionAr,
  );
  late final _descriptionEn = TextEditingController(
    text: widget.initial?.descriptionEn,
  );
  late final _phone = TextEditingController(text: widget.initial?.contactPhone);
  late final _license = TextEditingController(
    text: widget.initial?.commercialLicenseNumber,
  );
  late final _instagram = TextEditingController(
    text: widget.initial?.instagramUrl,
  );
  late final _website = TextEditingController(text: widget.initial?.websiteUrl);
  late final Set<int> _categories = {...?widget.initial?.platformCategoryIds};
  List<PlatformCategory> _allCategories = const [];
  String? _logo;
  String? _licenseFile;
  String? _civilIdFile;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final result =
        await UserCaseState().registrationUseCase.serviceProviderCategories();
    if (mounted && result.isSuccess) {
      setState(() => _allCategories = result.data ?? const []);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _descriptionAr,
      _descriptionEn,
      _phone,
      _license,
      _instagram,
      _website,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final error = PhoneValidation.validate(_phone.text.trim());
    if (error != null) {
      showMessage(error, value: false);
      return;
    }
    File? file(String? path) => path == null ? null : File(path);
    final request = ResubmitRegistrationRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      descriptionAr: _descriptionAr.text.trim(),
      descriptionEn: _descriptionEn.text.trim(),
      commercialLicenseNumber: _license.text.trim(),
      contactPhone: _phone.text.trim(),
      instagramUrl: _instagram.text.trim(),
      websiteUrl: _website.text.trim(),
      platformCategoryIds: _categories.toList(),
      logo: file(_logo),
      commercialLicenseFile: file(_licenseFile),
      ownerCivilIdFile: file(_civilIdFile),
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().registrationUseCase.resubmit(request),
    );
  }

  Widget _text(
    String key,
    TextEditingController controller, {
    bool optional = false,
    int maxLines = 1,
    bool ltr = false,
  }) {
    return DashField(
      large: true,
      label: 'auth.register.resubmit.$key'.tr(),
      optional: optional,
      child: DashTextInput(
        controller: controller,
        hint: 'auth.register.resubmit.${key}_hint'.tr(),
        maxLines: maxLines,
        textDirection: ltr ? TextDirection.ltr : null,
      ),
    );
  }

  Widget _file(String key, String? path, ValueChanged<String> set) {
    return DashField(
      large: true,
      label: 'auth.register.resubmit.$key'.tr(),
      optional: true,
      child: DashImagePicker(
        path: path,
        height: 110,
        hint: 'auth.register.resubmit.keep_file'.tr(),
        onTap: () async {
          final picked = await pickImageFromCameraOrGallery(context);
          if (picked != null) setState(() => set(picked));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    final lang = context.locale.languageCode;
    final reason = widget.initial?.rejectionReason;
    return DashPage(
      title: 'auth.register.resubmit.title'.tr(),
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
            if (reason != null) ...[
              DashNotice(
                '${'auth.register.resubmit.reason'.tr()}: $reason',
                color: AppColors.redDeep,
              ),
              gap,
            ],
            _file('logo', _logo, (path) => _logo = path),
            gap,
            _text('name_ar', _nameAr),
            gap,
            _text('name_en', _nameEn, ltr: true),
            gap,
            _text(
              'description_ar',
              _descriptionAr,
              optional: true,
              maxLines: 3,
            ),
            gap,
            _text(
              'description_en',
              _descriptionEn,
              optional: true,
              maxLines: 3,
              ltr: true,
            ),
            gap,
            DashField(
              large: true,
              label: 'auth.register.resubmit.contact_phone'.tr(),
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
            gap,
            if (_allCategories.isNotEmpty) ...[
              DashField(
                large: true,
                label: 'auth.register.resubmit.categories'.tr(),
                child: DashChoiceChips<PlatformCategory>(
                  options: _allCategories,
                  labelOf: (category) => category.name(lang),
                  isSelected: (category) => _categories.contains(category.id),
                  onTap:
                      (category) => setState(
                        () =>
                            _categories.contains(category.id)
                                ? _categories.remove(category.id)
                                : _categories.add(category.id),
                      ),
                ),
              ),
              gap,
            ],
            _text('license_number', _license, ltr: true),
            gap,
            _file('license_file', _licenseFile, (path) => _licenseFile = path),
            gap,
            _file('civil_id', _civilIdFile, (path) => _civilIdFile = path),
            gap,
            _text('instagram', _instagram, optional: true, ltr: true),
            gap,
            _text('website', _website, optional: true, ltr: true),
            gap,
            DashFormActions(
              saveLabel: 'auth.register.resubmit.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
