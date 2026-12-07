import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/provider/business_profile_model.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

typedef _ProfileCubit = DataCubit<BusinessProfileModel>;

/// The business profile (`GET business/profile`, any member; guide section
/// 10). With `EditProfile` it can be edited (`PUT`, Form). Not in Figma:
/// built in the subscription card style.
class BusinessProfilePage extends StatelessWidget {
  const BusinessProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => _ProfileCubit(
            fetch: UserCaseState().branchesUseCase.profile,
            parse:
                (data) => BusinessProfileModel.fromJson(JsonRead.object(data)),
          ),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_ProfileCubit>();
    final lang = context.locale.languageCode;
    return BlocBuilder<_ProfileCubit, DataState<BusinessProfileModel>>(
      builder: (context, state) {
        return DashPage(
          title: 'provider.business_profile.title'.tr(),
          body: DataBody<BusinessProfileModel>(
            state: state,
            onRefresh: () async {
              await cubit.load();
            },
            builder:
                (context, profile) => ListView(
                  padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
                  children: [
                    StaggeredColumn(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      offsetY: 16,
                      children: [
                        if (profile.coverUrl != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              profile.coverUrl!,
                              height: 130,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox(),
                            ),
                          ),
                        if (profile.coverUrl != null)
                          const SizedBox(height: 12),
                        SubscriptionSection(
                          icon: LucideIcons.store,
                          title: profile.name.of(lang),
                          children: [
                            if (profile.logoUrl != null)
                              Center(
                                child: ClipOval(
                                  child: Image.network(
                                    profile.logoUrl!,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (_, __, ___) => const SizedBox(),
                                  ),
                                ),
                              ),
                            InfoRow(
                              icon: LucideIcons.languages,
                              label: 'provider.business_profile.name_en'.tr(),
                              value: profile.name.en,
                            ),
                            if (profile.contactPhone.isNotEmpty)
                              InfoRow(
                                icon: LucideIcons.phone,
                                label: 'provider.business_profile.phone'.tr(),
                                value: '+965 ${profile.contactPhone}',
                              ),
                            if (profile.instagramUrl.isNotEmpty)
                              InfoRow(
                                icon: LucideIcons.atSign,
                                label:
                                    'provider.business_profile.instagram'.tr(),
                                value: profile.instagramUrl,
                              ),
                            if (profile.websiteUrl.isNotEmpty)
                              InfoRow(
                                icon: LucideIcons.globe,
                                label: 'provider.business_profile.website'.tr(),
                                value: profile.websiteUrl,
                              ),
                            if (profile.licenseNumber != null)
                              InfoRow(
                                icon: LucideIcons.fileBadge,
                                label: 'provider.business_profile.license'.tr(),
                                value: profile.licenseNumber!,
                              ),
                            if (profile.categoryNames.isNotEmpty)
                              InfoRow(
                                icon: LucideIcons.tags,
                                label:
                                    'provider.business_profile.categories'.tr(),
                                value: profile.categoryNames
                                    .map((name) => name.of(lang))
                                    .join('، '),
                              ),
                          ],
                        ),
                        if (!profile.description.isEmpty) ...[
                          const SizedBox(height: 12),
                          SubscriptionSection(
                            icon: LucideIcons.alignRight,
                            title: 'provider.business_profile.description'.tr(),
                            children: [
                              Text(
                                profile.description.of(lang),
                                style: AppTextStyles.cairo(
                                  12.5,
                                  color: AppColors.ink,
                                  lineHeight: 21,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (HelperAuth.can(BusinessPermission.editProfile)) ...[
                          const SizedBox(height: 16),
                          if (!profile.readable)
                            DashNotice(
                              'provider.business_profile.unreadable'.tr(),
                              icon: LucideIcons.triangleAlert,
                            )
                          else
                            OutlineAction(
                              icon: LucideIcons.pencil,
                              label: 'provider.business_profile.edit'.tr(),
                              onTap: () async {
                                final saved = await To(
                                  context,
                                  _EditProfilePage(profile: profile),
                                );
                                if (saved == true) cubit.load();
                              },
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
          ),
        );
      },
    );
  }
}

/// The edit form (`PUT business/profile`, `EditProfile`), started from the
/// current values (or saving would erase the description and links).
class _EditProfilePage extends StatelessWidget {
  final BusinessProfileModel profile;

  const _EditProfilePage({required this.profile});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: SubmitListener(
        successKey: 'provider.business_profile.saved',
        child: _EditProfileForm(profile: profile),
      ),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  final BusinessProfileModel profile;

  const _EditProfileForm({required this.profile});

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  late final _nameAr = TextEditingController(text: widget.profile.name.ar);
  late final _nameEn = TextEditingController(text: widget.profile.name.en);
  late final _descriptionAr = TextEditingController(
    text: widget.profile.description.ar,
  );
  late final _descriptionEn = TextEditingController(
    text: widget.profile.description.en,
  );
  late final _phone = TextEditingController(text: widget.profile.contactPhone);
  late final _instagram = TextEditingController(
    text: widget.profile.instagramUrl,
  );
  late final _website = TextEditingController(text: widget.profile.websiteUrl);
  late final Set<int> _categories = {...widget.profile.categoryIds};
  String? _logo;
  String? _cover;
  bool _removeLogo = false;
  bool _removeCover = false;

  List<PlatformCategory>? _allCategories;
  String? _categoriesError;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _categoriesError = null);
    final result =
        await UserCaseState().registrationUseCase.serviceProviderCategories();
    if (!mounted) return;
    setState(() {
      if (result.isSuccess) {
        _allCategories = result.data ?? const [];
      } else {
        _categoriesError = SubmitCubit.messageOf(result);
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _descriptionAr,
      _descriptionEn,
      _phone,
      _instagram,
      _website,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final phoneError = PhoneValidation.validate(_phone.text.trim());
    if (phoneError != null) {
      showMessage(phoneError, value: false);
      return;
    }
    final request = BusinessProfileRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      descriptionAr: _descriptionAr.text.trim(),
      descriptionEn: _descriptionEn.text.trim(),
      contactPhone: _phone.text.trim(),
      instagramUrl: _instagram.text.trim(),
      websiteUrl: _website.text.trim(),
      platformCategoryIds: _categories.toList(),
      logo: _logo == null ? null : File(_logo!),
      cover: _cover == null ? null : File(_cover!),
      removeLogo: _removeLogo && _logo == null,
      removeCover: _removeCover && _cover == null,
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().branchesUseCase.updateProfile(request),
    );
  }

  Widget _input(
    String key,
    TextEditingController controller, {
    int maxLength = 150,
    int maxLines = 1,
    bool optional = false,
    TextDirection? direction,
    TextInputType? keyboard,
  }) => DashField(
    label: 'provider.business_profile.$key'.tr(),
    optional: optional,
    child: DashTextInput(
      controller: controller,
      hint: 'provider.business_profile.${key}_hint'.tr(),
      maxLines: maxLines,
      textDirection: direction,
      keyboardType: keyboard,
      inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
    ),
  );

  Widget _image({
    required String label,
    required String? path,
    required String? url,
    required bool removed,
    required ValueChanged<String> onPicked,
    required VoidCallback onRemove,
  }) {
    final hasRemote = url != null && !removed;
    return DashField(
      label: label,
      optional: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashImagePicker(
            path: path,
            hint:
                hasRemote
                    ? 'provider.business_profile.replace_image'.tr()
                    : 'provider.business_profile.pick_image'.tr(),
            height: 110,
            onTap: () async {
              final picked = await pickImageFromCameraOrGallery(context);
              if (picked != null) onPicked(picked);
            },
          ),
          if (hasRemote && path == null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onRemove,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: AppColors.redDeep,
                ),
                label: Text(
                  'provider.business_profile.remove_image'.tr(),
                  style: AppTextStyles.cairo(12, color: AppColors.redDeep),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    final lang = context.locale.languageCode;
    return DashPage(
      title: 'provider.business_profile.edit'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          StaggeredColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            offsetY: 16,
            children: [
              _image(
                label: 'provider.business_profile.logo'.tr(),
                path: _logo,
                url: widget.profile.logoUrl,
                removed: _removeLogo,
                onPicked: (path) => setState(() => _logo = path),
                onRemove: () => setState(() => _removeLogo = true),
              ),
              gap,
              _image(
                label: 'provider.business_profile.cover'.tr(),
                path: _cover,
                url: widget.profile.coverUrl,
                removed: _removeCover,
                onPicked: (path) => setState(() => _cover = path),
                onRemove: () => setState(() => _removeCover = true),
              ),
              gap,
              _input('name_ar', _nameAr),
              gap,
              _input('name_en', _nameEn, direction: TextDirection.ltr),
              gap,
              _input(
                'description_ar',
                _descriptionAr,
                maxLength: 1000,
                maxLines: 4,
                optional: true,
              ),
              gap,
              _input(
                'description_en',
                _descriptionEn,
                maxLength: 1000,
                maxLines: 4,
                optional: true,
                direction: TextDirection.ltr,
              ),
              gap,
              DashField(
                label: 'provider.business_profile.phone'.tr(),
                child: DashTextInput(
                  controller: _phone,
                  hint: 'auth.login.phone_hint'.tr(),
                  keyboardType: TextInputType.phone,
                  inputFormatters: PhoneValidation.formatters,
                  textDirection: TextDirection.ltr,
                  suffix: '+965',
                  mutedSuffix: true,
                ),
              ),
              gap,
              _input(
                'instagram',
                _instagram,
                maxLength: 300,
                optional: true,
                direction: TextDirection.ltr,
                keyboard: TextInputType.url,
              ),
              gap,
              _input(
                'website',
                _website,
                maxLength: 300,
                optional: true,
                direction: TextDirection.ltr,
                keyboard: TextInputType.url,
              ),
              gap,
              DashField(
                label: 'provider.business_profile.categories'.tr(),
                optional: true,
                child: DashLoadedChoices(
                  loading: _allCategories == null && _categoriesError == null,
                  error: _categoriesError,
                  onRetry: _loadCategories,
                  builder:
                      (context) => DashChoiceChips<PlatformCategory>(
                        options: _allCategories ?? const [],
                        labelOf:
                            (category) =>
                                lang == 'en'
                                    ? category.nameEn
                                    : category.nameAr,
                        isSelected:
                            (category) => _categories.contains(category.id),
                        onTap:
                            (category) => setState(() {
                              if (!_categories.remove(category.id)) {
                                _categories.add(category.id);
                              }
                            }),
                      ),
                ),
              ),
              const SizedBox(height: 24),
              DashFormActions(
                saveLabel: 'provider.business_profile.save'.tr(),
                onSave: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
