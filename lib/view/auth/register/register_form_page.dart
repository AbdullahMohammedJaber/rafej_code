import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/register/registration_submitted_page.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';

/// Service-provider sign-up, step 2 (guide section 9): the form, sent as
/// multipart to `public/business-registration` with the WhatsApp [otpCode].
/// Fields follow the guide's list: owner name, Arabic/English names,
/// categories (`public/platform-categories?businessType=ServiceProvider`),
/// contact phone, logo, password, license (number + image) and civil ID.
/// The backend signs the owner in at once; the request then awaits review.
/// Not in Figma; follows the auth screens' style.
class RegisterFormPage extends StatelessWidget {
  /// Verified number, already in the backend format (`965…`).
  final String phoneNumber;

  /// The same number as typed, to prefill the contact phone.
  final String localPhone;
  final String otpCode;

  const RegisterFormPage({
    super.key,
    required this.phoneNumber,
    required this.localPhone,
    required this.otpCode,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RegistrationCubit(),
      child: _RegisterFormView(page: this),
    );
  }
}

class _RegisterFormView extends StatefulWidget {
  final RegisterFormPage page;

  const _RegisterFormView({required this.page});

  @override
  State<_RegisterFormView> createState() => _RegisterFormViewState();
}

class _RegisterFormViewState extends State<_RegisterFormView> {
  final _formKey = GlobalKey<FormState>();
  final _ownerName = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  late final _contactPhone = TextEditingController(
    text: widget.page.localPhone,
  );
  final _licenseNumber = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final Set<int> _categoryIds = {};
  String? _logo;
  String? _licenseFile;
  String? _civilIdFile;
  bool _obscure = true;

  @override
  void dispose() {
    for (final controller in [
      _ownerName,
      _nameAr,
      _nameEn,
      _contactPhone,
      _licenseNumber,
      _password,
      _confirm,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'auth.validation.required'.tr() : null;

  String? _validateConfirm(String? value) {
    if ((value ?? '').isEmpty) return 'auth.validation.confirm_password'.tr();
    if (value != _password.text) {
      return 'auth.validation.password_mismatch'.tr();
    }
    return null;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<RegistrationCubit>().register(
      BusinessRegistrationRequest(
        ownerFullName: _ownerName.text.trim(),
        phoneNumber: widget.page.phoneNumber,
        password: _password.text,
        otpCode: widget.page.otpCode,
        nameAr: _nameAr.text.trim(),
        nameEn: _nameEn.text.trim(),
        commercialLicenseNumber: _licenseNumber.text.trim(),
        contactPhone: ApiFormat.phone(_contactPhone.text),
        platformCategoryIds: _categoryIds.toList(),
        logo: _logo == null ? null : File(_logo!),
        commercialLicenseFile: File(_licenseFile!),
        ownerCivilIdFile: File(_civilIdFile!),
      ),
    );
  }

  void _onState(BuildContext context, RegistrationState state) {
    if (state.submitStatus == SubmitStatus.failure) {
      // E.g. a wrong/expired code or invalid fields (all errors listed).
      showMessage(state.message, value: false);
    } else if (state.submitStatus == SubmitStatus.success) {
      if (state.message.isNotEmpty) showMessage(state.message, value: true);
      toRemoveAll(const RegistrationSubmittedPage());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: AppColors.surface,
          child: BlocConsumer<RegistrationCubit, RegistrationState>(
            listenWhen: (a, b) => a.submitStatus != b.submitStatus,
            listener: _onState,
            builder: (context, state) {
              return CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(
                    child: AuthHeader(height: 150, fitContent: true),
                  ),
                  SliverToBoxAdapter(child: _card(state)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _card(RegistrationState state) {
    final eye = Pressable(
      onTap: () => setState(() => _obscure = !_obscure),
      child: AnimatedToggleIcon(
        value: _obscure,
        on: SvgPicture.asset(AppAssets.eye, width: 14.72, height: 14.72),
        off: SvgPicture.asset(
          AppAssets.eye,
          width: 14.72,
          height: 14.72,
          colorFilter: const ColorFilter.mode(
            AppColors.primary,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
    const gap = SizedBox(height: 14.72);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        17.4,
        21.08,
        17.4,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.fieldBorder),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'auth.register.form_title'.tr(),
              style: AppTextStyles.cairo(
                16.65,
                weight: FontWeight.w800,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'auth.register.form_subtitle'.tr(),
              style: AppTextStyles.cairo(
                12.8,
                color: AppColors.muted,
                lineHeight: 19.2,
              ),
            ),
            _section('auth.register.owner_section'),
            AuthTextField(
              label: 'auth.register.owner_name'.tr(),
              iconData: LucideIcons.user,
              hint: 'auth.register.owner_name_hint'.tr(),
              controller: _ownerName,
              validator: _required,
              textInputAction: TextInputAction.next,
            ),
            _section('auth.register.business_section'),
            AuthTextField(
              label: 'auth.register.name_ar'.tr(),
              icon: AppAssets.store,
              hint: 'auth.register.name_ar_hint'.tr(),
              controller: _nameAr,
              validator: _required,
              textInputAction: TextInputAction.next,
            ),
            gap,
            AuthTextField(
              label: 'auth.register.name_en'.tr(),
              icon: AppAssets.store,
              hint: 'auth.register.name_en_hint'.tr(),
              controller: _nameEn,
              validator: _required,
              textInputAction: TextInputAction.next,
            ),
            gap,
            _categories(state),
            gap,
            AuthTextField(
              label: 'auth.register.contact_phone'.tr(),
              icon: AppAssets.phone,
              hint: 'auth.login.phone_hint'.tr(),
              controller: _contactPhone,
              // The number verified by the WhatsApp code: shown, not edited.
              readOnly: true,
              trailing: Text(
                '+965',
                textDirection: TextDirection.ltr,
                style: AppTextStyles.cairo(
                  11.04,
                  weight: FontWeight.w600,
                  color: AppColors.hint,
                ),
              ),
            ),
            gap,
            _ImageField(
              label: 'auth.register.logo'.tr(),
              optional: true,
              path: _logo,
              onPicked: (path) => setState(() => _logo = path),
            ),
            _section('auth.register.documents_section'),
            AuthTextField(
              label: 'auth.register.license_number'.tr(),
              iconData: LucideIcons.fileText,
              hint: 'auth.register.license_number_hint'.tr(),
              controller: _licenseNumber,
              validator: _required,
              textInputAction: TextInputAction.next,
            ),
            gap,
            _ImageField(
              label: 'auth.register.license_file'.tr(),
              path: _licenseFile,
              onPicked: (path) => setState(() => _licenseFile = path),
            ),
            gap,
            _ImageField(
              label: 'auth.register.civil_id_file'.tr(),
              path: _civilIdFile,
              onPicked: (path) => setState(() => _civilIdFile = path),
            ),
            _section('auth.register.password_section'),
            AuthTextField(
              label: 'auth.login.password'.tr(),
              icon: AppAssets.lock,
              hint: '••••••••',
              controller: _password,
              obscureText: _obscure,
              validator:
                  (v) =>
                      (v ?? '').isEmpty
                          ? 'auth.validation.password'.tr()
                          : null,
              textInputAction: TextInputAction.next,
              trailing: eye,
            ),
            gap,
            AuthTextField(
              label: 'auth.change_password.confirm_password'.tr(),
              icon: AppAssets.lock,
              hint: '••••••••',
              controller: _confirm,
              obscureText: _obscure,
              validator: _validateConfirm,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 22.08),
            GradientButton(
              label: 'auth.register.submit'.tr(),
              loading: state.submitStatus == SubmitStatus.loading,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String key) {
    return Padding(
      padding: const EdgeInsets.only(top: 22.08, bottom: 10),
      child: Text(
        key.tr(),
        style: AppTextStyles.cairo(
          13.8,
          weight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );
  }

  /// Optional multi-select (not required by the backend).
  Widget _categories(RegistrationState state) {
    final languageCode = context.locale.languageCode;
    final Widget body = switch (state.categoriesStatus) {
      LoadStatus.loading => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: AppLoader.button(color: AppColors.primary)),
      ),
      LoadStatus.failed => Row(
        children: [
          Expanded(
            child: Text(
              state.message,
              style: AppTextStyles.cairo(11.04, color: AppColors.error),
            ),
          ),
          Pressable(
            onTap: context.read<RegistrationCubit>().loadCategories,
            child: Text(
              'general.retry'.tr(),
              style: AppTextStyles.cairo(
                11.04,
                weight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
      LoadStatus.loaded => Wrap(
        spacing: 7.36,
        runSpacing: 7.36,
        children: [
          for (final category in state.categories)
            _CategoryChip(
              label: category.name(languageCode),
              selected: _categoryIds.contains(category.id),
              onTap:
                  () => setState(() {
                    if (!_categoryIds.remove(category.id)) {
                      _categoryIds.add(category.id);
                    }
                  }),
            ),
        ],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'auth.register.categories'.tr(),
          style: AppTextStyles.cairo(
            11.04,
            weight: FontWeight.w600,
            color: AppColors.muted,
            lineHeight: 14.72,
          ),
        ),
        const SizedBox(height: 7.36),
        body,
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color:
              selected
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.fieldBorder,
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.cairo(
            12,
            weight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

/// A photo from the camera or the gallery, with an inline error when a
/// required one is missing.
class _ImageField extends StatelessWidget {
  final String label;
  final bool optional;
  final String? path;
  final ValueChanged<String> onPicked;

  const _ImageField({
    required this.label,
    required this.path,
    required this.onPicked,
    this.optional = false,
  });

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator:
          (_) =>
              optional || path != null
                  ? null
                  : 'auth.validation.image_required'.tr(),
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            DashFieldLabel(label, optional: optional),
            const SizedBox(height: 5.52),
            DashImagePicker(
              path: path,
              height: 110,
              hint: 'auth.register.image_hint'.tr(),
              onTap: () async {
                final picked = await pickImageFromCameraOrGallery(context);
                if (picked == null) return;
                onPicked(picked);
                field.didChange(picked);
              },
            ),
            AuthFieldError(field.errorText),
          ],
        );
      },
    );
  }
}
