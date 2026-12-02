import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/ads/ad_request.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/data/response/created_id.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/provider/ad_model.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/subscription/payment_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

extension _AdStateView on AdState? {
  BadgeTone get tone => switch (this) {
    AdState.active => BadgeTone.success,
    AdState.approved || AdState.pendingReview => BadgeTone.info,
    AdState.rejected || AdState.suspended => BadgeTone.danger,
    AdState.expired => BadgeTone.done,
    AdState.draft || null => BadgeTone.neutral,
  };
}

String _statusLabel(AdModel ad) => ad.status?.labelKey.tr() ?? ad.statusText;

/// Runs an ad action with the loading overlay and the backend's message.
Future<ApiResult<dynamic>> _run(
  Future<ApiResult<dynamic>> Function() action,
  String successKey,
) async {
  showBoatToast();
  final result = await action();
  closeAllLoading();
  showMessage(
    result.isSuccess
        ? (result.messageAsString.isNotEmpty
            ? result.messageAsString
            : successKey.tr())
        : SubmitCubit.messageOf(result),
    value: result.isSuccess,
  );
  return result;
}

class _AdsCubit extends ListCubit<AdModel> {
  _AdsCubit()
    : super(
        fetch:
            () => UserCaseState().adsUseCase.ads(
              const AdsQuery(page: PageQuery(pageSize: PageQuery.maxPageSize)),
            ),
        parse: AdModel.fromJson,
      );
}

/// The business's ads (guide section 13, `ManageAds`): written here, sent
/// for review, paid after approval (the subscription's payment flow), then
/// shown in the WhatsApp bot's results. Not in Figma. Keys unconfirmed
/// (`AdModel`).
class AdsPage extends StatelessWidget {
  const AdsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => _AdsCubit(), child: const _AdsView());
  }
}

class _AdsView extends StatelessWidget {
  const _AdsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_AdsCubit>();
    final lang = context.locale.languageCode;
    return DashPage(
      title: 'provider.ads.title'.tr(),
      onAdd: () async {
        final id = await To(context, const AdFormPage());
        await cubit.load();
        if (id is int && context.mounted) {
          // Images are added on the ad after it exists.
          await To(context, AdDetailsPage(id: id));
          cubit.load();
        }
      },
      body: BlocBuilder<_AdsCubit, ListState<AdModel>>(
        builder:
            (context, state) => DashListBody<AdModel>(
              state: state,
              onRefresh: cubit.load,
              emptyKey: 'provider.ads.empty',
              itemBuilder:
                  (context, ad) => DashItemCard(
                    icon: LucideIcons.megaphone,
                    imageUrl: ad.coverUrl,
                    title: ad.title.of(lang),
                    badge: StatusBadge(
                      label: _statusLabel(ad),
                      tone: ad.status.tone,
                    ),
                    lines: [
                      ad.packageName.of(lang),
                      if (ad.endsAt != null)
                        'provider.ads.ends'.tr(
                          args: [DashFormat.date(ad.endsAt!, lang)],
                        ),
                    ],
                    warning:
                        ad.hasPendingRevision
                            ? 'provider.ads.revision_pending'.tr()
                            : null,
                    onTap:
                        ad.id == null
                            ? null
                            : () async {
                              await To(context, AdDetailsPage(id: ad.id!));
                              cubit.load();
                            },
                  ),
            ),
      ),
    );
  }
}

typedef _AdCubit = DataCubit<AdModel>;

/// One ad (`GET business/ads/{id}`): its images, details and the actions
/// its flags allow — edit, submit, withdraw, pay, request a revision (an
/// active ad stays visible with its current content until approved),
/// cancel the revision, delete — and its daily stats.
class AdDetailsPage extends StatelessWidget {
  final int id;

  const AdDetailsPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => _AdCubit(
            fetch: () => UserCaseState().adsUseCase.ad(id),
            parse: (data) => AdModel.fromJson(JsonRead.object(data) ?? {}),
          ),
      child: _AdDetailsView(id: id),
    );
  }
}

class _AdDetailsView extends StatelessWidget {
  final int id;

  const _AdDetailsView({required this.id});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_AdCubit>();
    final lang = context.locale.languageCode;
    final useCase = UserCaseState().adsUseCase;

    Future<void> act(
      Future<ApiResult<dynamic>> Function() action,
      String key,
    ) async {
      final result = await _run(action, key);
      // 404 / 409: the ad changed or is gone; reload either way.
      if (result.isSuccess ||
          result.statusCode == 409 ||
          result.statusCode == 404) {
        if (result.statusCode == 404 && context.mounted) {
          Navigator.of(context).pop();
          return;
        }
        cubit.load();
      }
    }

    return BlocBuilder<_AdCubit, DataState<AdModel>>(
      builder:
          (context, state) => DashPage(
            title: state.value?.title.of(lang) ?? 'provider.ads.title'.tr(),
            body: DataBody<AdModel>(
              state: state,
              onRefresh: () async {
                await cubit.load();
              },
              builder:
                  (context, ad) => ListView(
                    padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
                    children: [
                      _Images(
                        ad: ad,
                        onAdd: () async {
                          final path = await pickImageFromCameraOrGallery(
                            context,
                          );
                          if (path == null) return;
                          await act(
                            () => useCase.addImage(id, File(path)),
                            'provider.ads.image_added',
                          );
                        },
                        onDelete:
                            (image) => act(
                              () => useCase.deleteImage(id, image.id!),
                              'provider.ads.image_deleted',
                            ),
                        onMain:
                            (image) => act(
                              () => useCase.orderImages(id, [
                                image.id!,
                                for (final other in ad.images)
                                  if (other.id != null && other.id != image.id)
                                    other.id!,
                              ]),
                              'provider.ads.images_ordered',
                            ),
                      ),
                      const SizedBox(height: 12),
                      SubscriptionSection(
                        icon: LucideIcons.megaphone,
                        title: ad.title.of(lang),
                        trailing: StatusBadge(
                          label: _statusLabel(ad),
                          tone: ad.status.tone,
                        ),
                        children: [
                          if (!ad.description.isEmpty)
                            Text(
                              ad.description.of(lang),
                              style: AppTextStyles.cairo(12.5, lineHeight: 20),
                            ),
                          if (!ad.packageName.isEmpty)
                            InfoRow(
                              icon: LucideIcons.package,
                              label: 'provider.ads.package'.tr(),
                              value: ad.packageName.of(lang),
                            ),
                          if (ad.contactPhone.isNotEmpty)
                            InfoRow(
                              icon: LucideIcons.phone,
                              label: 'provider.ads.phone'.tr(),
                              value: '+965 ${ad.contactPhone}',
                            ),
                          if (ad.linkUrl.isNotEmpty)
                            InfoRow(
                              icon: LucideIcons.link,
                              label: 'provider.ads.link'.tr(),
                              value: ad.linkUrl,
                            ),
                          if (ad.startsAt != null)
                            InfoRow(
                              icon: LucideIcons.calendarCheck,
                              label: 'provider.ads.starts'.tr(args: ['']),
                              value: DashFormat.date(ad.startsAt!, lang),
                            ),
                          if (ad.endsAt != null)
                            InfoRow(
                              icon: LucideIcons.calendarX,
                              label: 'provider.ads.ends'.tr(args: ['']),
                              value: DashFormat.date(ad.endsAt!, lang),
                            ),
                        ],
                      ),
                      if (ad.rejectionReason != null) ...[
                        const SizedBox(height: 12),
                        DashNotice(
                          '${'provider.ads.rejection'.tr()}: ${ad.rejectionReason}',
                          color: AppColors.redDeep,
                          icon: LucideIcons.circleX,
                        ),
                      ],
                      if (ad.hasPendingRevision) ...[
                        const SizedBox(height: 12),
                        DashNotice('provider.ads.revision_pending'.tr()),
                      ],
                      const SizedBox(height: 16),
                      _Actions(ad: ad, act: act),
                      if (ad.status == AdState.active ||
                          ad.status == AdState.expired) ...[
                        const SizedBox(height: 16),
                        _StatsCard(id: id),
                      ],
                    ],
                  ),
            ),
          ),
    );
  }
}

class _Images extends StatelessWidget {
  final AdModel ad;
  final VoidCallback onAdd;
  final ValueChanged<AdImage> onDelete;
  final ValueChanged<AdImage> onMain;

  const _Images({
    required this.ad,
    required this.onAdd,
    required this.onDelete,
    required this.onMain,
  });

  @override
  Widget build(BuildContext context) {
    final editable = ad.canEdit;
    return SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < ad.images.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      ad.images[i].url,
                      width: 140,
                      height: 110,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) => Container(
                            width: 140,
                            color: AppColors.neutralFill,
                          ),
                    ),
                  ),
                  if (i == 0)
                    PositionedDirectional(
                      bottom: 6,
                      start: 6,
                      child: StatusBadge(
                        label: 'provider.ads.main_image'.tr(),
                        tone: BadgeTone.success,
                      ),
                    ),
                  if (editable && ad.images[i].id != null)
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: Row(
                        children: [
                          if (i > 0)
                            _round(
                              LucideIcons.star,
                              () => onMain(ad.images[i]),
                            ),
                          const SizedBox(width: 4),
                          _round(
                            LucideIcons.trash2,
                            () => onDelete(ad.images[i]),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (editable)
            Pressable(
              onTap: onAdd,
              child: Container(
                width: 110,
                decoration: BoxDecoration(
                  color: AppColors.neutralFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.fieldBorder),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.imagePlus, color: AppColors.primary),
                    const SizedBox(height: 4),
                    Text(
                      'provider.ads.add_image'.tr(),
                      style: AppTextStyles.cairo(10.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _round(IconData icon, VoidCallback onTap) => Pressable(
    onTap: onTap,
    child: CircleAvatar(
      radius: 13,
      backgroundColor: Colors.black54,
      child: Icon(icon, size: 14, color: Colors.white),
    ),
  );
}

class _Actions extends StatelessWidget {
  final AdModel ad;
  final Future<void> Function(
    Future<ApiResult<dynamic>> Function() action,
    String key,
  )
  act;

  const _Actions({required this.ad, required this.act});

  @override
  Widget build(BuildContext context) {
    final id = ad.id!;
    final useCase = UserCaseState().adsUseCase;
    final cubit = context.read<_AdCubit>();
    final actions = <Widget>[
      if (ad.canEdit)
        OutlineAction(
          icon: LucideIcons.pencil,
          label: 'provider.ads.edit'.tr(),
          onTap: () async {
            await To(context, AdFormPage(ad: ad));
            cubit.load();
          },
        ),
      if (ad.canSubmit)
        OutlineAction(
          icon: LucideIcons.send,
          label: 'provider.ads.submit'.tr(),
          onTap: () => act(() => useCase.submit(id), 'provider.ads.submitted'),
        ),
      if (ad.canWithdraw)
        OutlineAction(
          icon: LucideIcons.undo2,
          label: 'provider.ads.withdraw'.tr(),
          color: AppColors.secondary,
          onTap:
              () => act(() => useCase.withdraw(id), 'provider.ads.withdrawn'),
        ),
      if (ad.canPay)
        OutlineAction(
          icon: LucideIcons.creditCard,
          label: 'provider.ads.pay'.tr(),
          onTap: () async {
            showBoatToast();
            final result = await useCase.pay(id);
            closeAllLoading();
            final payment = PaymentStart.from(result.data);
            if (!result.isSuccess || payment == null) {
              showMessage(SubmitCubit.messageOf(result), value: false);
              if (result.statusCode == 409) cubit.load();
              return;
            }
            if (!context.mounted) return;
            await To(context, PaymentPage(payment: payment));
            cubit.load();
          },
        ),
      if (ad.canRequestRevision && !ad.hasPendingRevision)
        OutlineAction(
          icon: LucideIcons.filePen,
          label: 'provider.ads.request_revision'.tr(),
          onTap: () async {
            await To(context, AdFormPage(ad: ad, revision: true));
            cubit.load();
          },
        ),
      if (ad.hasPendingRevision)
        OutlineAction(
          icon: LucideIcons.fileX,
          label: 'provider.ads.cancel_revision'.tr(),
          color: AppColors.secondary,
          onTap:
              () => act(
                () => useCase.cancelRevision(id),
                'provider.ads.revision_cancelled',
              ),
        ),
      if (ad.canDelete)
        OutlineAction(
          icon: LucideIcons.trash2,
          label: 'provider.ads.delete'.tr(),
          color: AppColors.redDeep,
          onTap: () async {
            final ok = await confirmAction(
              context,
              title: 'provider.ads.delete'.tr(),
              body: 'provider.ads.delete_confirm'.tr(),
              action: 'provider.ads.delete'.tr(),
            );
            if (!ok) return;
            final result = await _run(
              () => useCase.delete(id),
              'provider.ads.deleted',
            );
            if (result.isSuccess && context.mounted) Navigator.pop(context);
          },
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final action in actions) ...[action, const SizedBox(height: 8)],
      ],
    );
  }
}

typedef _StatsCubit = DataCubit<AdStats>;

/// Impressions and clicks of the last 30 days (`GET {id}/stats`).
class _StatsCard extends StatelessWidget {
  final int id;

  const _StatsCard({required this.id});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) => _StatsCubit(
            fetch: () {
              final now = ApiFormat.nowKuwait();
              final today = DateTime(now.year, now.month, now.day);
              return UserCaseState().adsUseCase.stats(
                id,
                ReportQuery(
                  from: today.subtract(const Duration(days: 29)),
                  to: today,
                ),
              );
            },
            parse: (data) => AdStats.fromJson(JsonRead.object(data)),
          ),
      child: BlocBuilder<_StatsCubit, DataState<AdStats>>(
        builder: (context, state) {
          final stats = state.value;
          if (stats == null) return const SizedBox.shrink();
          return SubscriptionSection(
            icon: LucideIcons.chartColumn,
            title: 'provider.ads.stats'.tr(),
            children: [
              InfoRow(
                icon: LucideIcons.eye,
                label: 'provider.ads.impressions'.tr(),
                value: DashFormat.number(stats.impressions),
              ),
              InfoRow(
                icon: LucideIcons.mousePointerClick,
                label: 'provider.ads.clicks'.tr(),
                value: DashFormat.number(stats.clicks),
              ),
              if (stats.clickRate != null)
                InfoRow(
                  icon: LucideIcons.percent,
                  label: 'provider.ads.click_rate'.tr(),
                  value: '${stats.clickRate!.toStringAsFixed(2)}%',
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Creates (`POST`, draft) or edits (`PUT`) an ad, or with [revision]
/// requests a change of an active ad (`POST {id}/revision`, no package).
/// Pops with the new ad's id after a create (images are added on the
/// details page), `true` after an edit.
///
/// Categories: `public/platform-categories?businessType=ServiceProvider`
/// (Swagger doesn't name the list `categoryIds` takes: open question).
/// Areas: `public/areas` (none = all of Kuwait).
class AdFormPage extends StatelessWidget {
  final AdModel? ad;
  final bool revision;

  const AdFormPage({super.key, this.ad, this.revision = false});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: SubmitListener(
        successKey:
            revision ? 'provider.ads.revision_sent' : 'provider.ads.saved',
        onSuccess: (context, state) {
          Navigator.of(
            context,
          ).pop(ad == null ? (createdId(state.data) ?? true) : true);
        },
        child: _AdForm(ad: ad, revision: revision),
      ),
    );
  }
}

class _AdForm extends StatefulWidget {
  final AdModel? ad;
  final bool revision;

  const _AdForm({this.ad, required this.revision});

  @override
  State<_AdForm> createState() => _AdFormState();
}

class _AdFormState extends State<_AdForm> {
  late final _titleAr = TextEditingController(text: widget.ad?.title.ar);
  late final _titleEn = TextEditingController(text: widget.ad?.title.en);
  late final _descriptionAr = TextEditingController(
    text: widget.ad?.description.ar,
  );
  late final _descriptionEn = TextEditingController(
    text: widget.ad?.description.en,
  );
  late final _phone = TextEditingController(text: widget.ad?.contactPhone);
  late final _link = TextEditingController(text: widget.ad?.linkUrl);
  final _keyword = TextEditingController();
  late final Set<int> _categories = {...?widget.ad?.categoryIds};
  late final Set<int> _areas = {...?widget.ad?.areaIds};
  late final List<String> _keywords = [...?widget.ad?.keywords];
  late int? _packageId = widget.ad?.packageId;
  late int? _priceId = widget.ad?.packagePriceId;

  List<PlatformCategory>? _allCategories;
  List<Governorate>? _governorates;
  List<AdPackage>? _packages;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final results = await Future.wait([
      UserCaseState().registrationUseCase.serviceProviderCategories(),
      UserCaseState().branchesUseCase.areas(),
      if (!widget.revision) UserCaseState().adsUseCase.packages(),
    ]);
    if (!mounted) return;
    final failed = results.where((result) => !result.isSuccess);
    setState(() {
      if (failed.isNotEmpty) {
        _error = SubmitCubit.messageOf(failed.first);
        return;
      }
      _allCategories = results[0].data as List<PlatformCategory>? ?? const [];
      _governorates = results[1].data as List<Governorate>? ?? const [];
      if (!widget.revision) {
        _packages = [
          for (final item in JsonRead.items(results[2].data))
            if (AdPackage.fromJson(item) case final package?) package,
        ];
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _titleAr,
      _titleEn,
      _descriptionAr,
      _descriptionEn,
      _phone,
      _link,
      _keyword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addKeyword() {
    final word = _keyword.text.trim();
    if (word.isEmpty || _keywords.contains(word)) return;
    setState(() => _keywords.add(word));
    _keyword.clear();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final phone = _phone.text.trim();
    if (phone.isNotEmpty) {
      final error = PhoneValidation.validate(phone);
      if (error != null) {
        showMessage(error, value: false);
        return;
      }
    }
    final request = AdRequest(
      titleAr: _titleAr.text.trim(),
      titleEn: _titleEn.text.trim(),
      descriptionAr: _descriptionAr.text.trim(),
      descriptionEn: _descriptionEn.text.trim(),
      contactPhone: phone,
      linkUrl: _link.text.trim(),
      categoryIds: _categories.toList(),
      areaIds: _areas.toList(),
      keywords: _keywords,
      packageId: _packageId,
      packagePriceId: _priceId,
    );
    final useCase = UserCaseState().adsUseCase;
    final id = widget.ad?.id;
    context.read<SubmitCubit>().run(
      () =>
          widget.revision
              ? useCase.requestRevision(id!, request)
              : id == null
              ? useCase.create(request)
              : useCase.update(id, request),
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
    label: 'provider.ads.$key'.tr(),
    optional: optional,
    child: DashTextInput(
      controller: controller,
      hint: 'provider.ads.${key}_hint'.tr(),
      maxLines: maxLines,
      textDirection: direction,
      keyboardType: keyboard,
      inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
    ),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    final lang = context.locale.languageCode;
    final loading =
        _error == null &&
        (_allCategories == null ||
            _governorates == null ||
            (!widget.revision && _packages == null));
    AdPackage? package;
    for (final item in _packages ?? const <AdPackage>[]) {
      if (item.id == _packageId) package = item;
    }
    return DashPage(
      title:
          widget.revision
              ? 'provider.ads.request_revision'.tr()
              : widget.ad == null
              ? 'provider.ads.new'.tr()
              : 'provider.ads.edit'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          DashSectionTitle('provider.ads.section_content'.tr(), first: true),
          _input('title_ar', _titleAr),
          gap,
          _input('title_en', _titleEn, direction: TextDirection.ltr),
          gap,
          _input(
            'description_ar',
            _descriptionAr,
            maxLength: 1000,
            maxLines: 4,
          ),
          gap,
          _input(
            'description_en',
            _descriptionEn,
            maxLength: 1000,
            maxLines: 4,
            direction: TextDirection.ltr,
          ),
          DashSectionTitle('provider.ads.section_contact'.tr()),
          DashNotice('provider.ads.contact_note'.tr()),
          gap,
          DashField(
            label: 'provider.ads.phone'.tr(),
            optional: true,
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
            'link',
            _link,
            maxLength: 500,
            optional: true,
            direction: TextDirection.ltr,
            keyboard: TextInputType.url,
          ),
          DashSectionTitle('provider.ads.section_targeting'.tr()),
          DashLoadedChoices(
            loading: loading,
            error: _error,
            onRetry: _load,
            builder:
                (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DashField(
                      label: 'provider.ads.categories'.tr(),
                      child: DashChoiceChips<PlatformCategory>(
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
                    gap,
                    DashField(
                      label: 'provider.ads.areas'.tr(),
                      optional: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _areas.isEmpty
                                ? 'provider.ads.all_kuwait'.tr()
                                : 'provider.ads.areas_count'.tr(
                                  args: ['${_areas.length}'],
                                ),
                            style: AppTextStyles.cairo(
                              11.5,
                              color: AppColors.muted,
                            ),
                          ),
                          for (final governorate in _governorates ?? const [])
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text(
                                governorate.name(lang),
                                style: AppTextStyles.cairo(
                                  12.5,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              children: [
                                DashChoiceChips<Area>(
                                  options: governorate.areas,
                                  labelOf: (area) => area.name(lang),
                                  isSelected:
                                      (area) => _areas.contains(area.id),
                                  onTap:
                                      (area) => setState(() {
                                        if (!_areas.remove(area.id)) {
                                          _areas.add(area.id);
                                        }
                                      }),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    gap,
                    DashField(
                      label: 'provider.ads.keywords'.tr(),
                      optional: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DashTextInput(
                                  controller: _keyword,
                                  hint: 'provider.ads.keywords_hint'.tr(),
                                ),
                              ),
                              Pressable(
                                onTap: _addKeyword,
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Icon(
                                    LucideIcons.plus,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final word in _keywords)
                                InputChip(
                                  label: Text(
                                    word,
                                    style: AppTextStyles.cairo(11.5),
                                  ),
                                  onDeleted:
                                      () => setState(
                                        () => _keywords.remove(word),
                                      ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!widget.revision) ...[
                      DashSectionTitle('provider.ads.section_package'.tr()),
                      DashField(
                        label: 'provider.ads.package'.tr(),
                        child: DashChoiceChips<AdPackage>(
                          options: _packages ?? const [],
                          labelOf: (item) => item.name.of(lang),
                          isSelected: (item) => item.id == _packageId,
                          onTap:
                              (item) => setState(() {
                                _packageId = item.id;
                                _priceId =
                                    item.prices.length == 1
                                        ? item.prices.single.id
                                        : null;
                              }),
                        ),
                      ),
                      if (package != null) ...[
                        gap,
                        DashField(
                          label: 'provider.ads.price'.tr(),
                          child: DashChoiceChips<AdPackagePrice>(
                            options: package.prices,
                            labelOf:
                                (price) => [
                                  if (!price.name.isEmpty) price.name.of(lang),
                                  if (price.days != null)
                                    'provider.ads.days'.tr(
                                      args: ['${price.days}'],
                                    ),
                                  if (price.price != null)
                                    DashFormat.money(price.price!),
                                ].join(' · '),
                            isSelected: (price) => price.id == _priceId,
                            onTap:
                                (price) => setState(() => _priceId = price.id),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
          ),
          const SizedBox(height: 24),
          DashFormActions(
            saveLabel:
                widget.revision
                    ? 'provider.ads.send_revision'.tr()
                    : 'provider.ads.save'.tr(),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}
