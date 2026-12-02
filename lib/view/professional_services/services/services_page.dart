import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/provider/services_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/employees/add_service_provider_page.dart';
import 'package:rafeg/view/professional_services/services/categories_page.dart';
import 'package:rafeg/view/professional_services/services/add_service_page.dart';
import 'package:rafeg/view/professional_services/services/service_settings_page.dart';
import 'package:rafeg/view/professional_services/services/widgets/service_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/plan_limit_notice.dart';

/// The services from `GET business/catalog/items`. With `ManageCatalog`
/// each card can be shown/hidden, open its booking settings, or be deleted.
class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ServicesCubit(),
      child: const _ServicesView(),
    );
  }
}

/// What the "+" button adds.
enum _AddAction {
  service('provider.services.add_service', LimitType.catalogItems),
  category('provider.services.manage_categories'),
  provider('provider.services.add_provider', LimitType.serviceStaff);

  final String labelKey;

  /// The plan limit that hides this option (guide section 14).
  final String? limit;

  const _AddAction(this.labelKey, [this.limit]);

  bool get allowed => limit == null || SubscriptionStatus.canAdd(limit!);
}

class _ServicesView extends StatelessWidget {
  const _ServicesView();

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<ServicesCubit>();
    final action = await showOptionsSheet<_AddAction>(
      context: context,
      title: 'provider.services.add_title'.tr(),
      options: [
        for (final action in _AddAction.values)
          if (action.allowed) action,
      ],
      labelOf: (action) => action.labelKey.tr(),
    );
    if (action == null || !context.mounted) return;
    await To(context, switch (action) {
      _AddAction.service => const AddServicePage(),
      _AddAction.category => const CategoriesPage(),
      _AddAction.provider => const AddServiceProviderPage(),
    });
    cubit.load();
    SubscriptionStatus.refresh();
  }

  Future<void> _run(
    Future<({bool ok, String message})> Function() action,
    String successKey,
  ) async {
    showBoatToast();
    final result = await action();
    closeAllLoading();
    showMessage(
      result.message.isNotEmpty ? result.message : successKey.tr(),
      value: result.ok,
    );
  }

  Future<void> _delete(BuildContext context, ServiceModel service) async {
    final cubit = context.read<ServicesCubit>();
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'provider.services.delete_title'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Text(
              'provider.services.delete_confirm'.tr(
                namedArgs: {'name': service.name(context.locale.languageCode)},
              ),
              style: AppTextStyles.cairo(13.2, color: AppColors.muted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  'dashboard.form.cancel'.tr(),
                  style: AppTextStyles.cairo(13.2, color: AppColors.muted),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  'provider.services.delete'.tr(),
                  style: AppTextStyles.cairo(
                    13.2,
                    weight: FontWeight.w700,
                    color: AppColors.redDeep,
                  ),
                ),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    await _run(() => cubit.delete(service), 'provider.services.deleted');
  }

  /// The edit form starts from the full service (`GET items/{id}`); it
  /// doesn't open when the names can't be read (saving would erase them).
  Future<void> _edit(BuildContext context, ServiceModel service) async {
    final cubit = context.read<ServicesCubit>();
    showBoatToast();
    final result = await UserCaseState().catalogUseCase.item(service.id!);
    closeAllLoading();
    if (!context.mounted) return;
    if (!result.isSuccess) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      if (result.statusCode == 404) cubit.load();
      return;
    }
    final json = JsonRead.object(result.data);
    final details = json == null ? null : ServiceDetails.fromJson(json);
    if (details == null || !details.readable) {
      showMessage('provider.services.unreadable'.tr(), value: false);
      return;
    }
    final saved = await To(context, AddServicePage(details: details));
    if (saved == true) cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ServicesCubit>();
    final manage = HelperAuth.can(BusinessPermission.manageCatalog);
    return DashPage(
      // "إدارة الأعمال" as the design titles this screen.
      title: 'provider.services.screen_title'.tr(),
      // The page is gated by ManageCatalog (profile menu), which every add
      // option needs (guide sections 10–11).
      onAdd: () => _add(context),
      body: LimitsBuilder(
        builder:
            (context) => Column(
              children: [
                if (!_AddAction.service.allowed) const PlanLimitNotice(),
                Expanded(
                  child: BlocBuilder<ServicesCubit, ListState<ServiceModel>>(
                    builder:
                        (context, state) => DashListBody<ServiceModel>(
                          state: state,
                          onRefresh: cubit.load,
                          emptyKey: 'provider.services.empty',
                          padding: const EdgeInsets.fromLTRB(15, 15, 15, 120),
                          itemBuilder: (context, service) {
                            final editable = manage && service.id != null;
                            return ServiceCard(
                              service: service,
                              onActive:
                                  editable
                                      ? (active) => _run(
                                        () => cubit.setActive(service, active),
                                        'provider.services.status_saved',
                                      )
                                      : null,
                              onSettings:
                                  editable
                                      ? () => To(
                                        context,
                                        ServiceSettingsPage(
                                          itemId: service.id!,
                                        ),
                                      )
                                      : null,
                              onDelete:
                                  editable
                                      ? () => _delete(context, service)
                                      : null,
                              onEdit:
                                  editable
                                      ? () => _edit(context, service)
                                      : null,
                            );
                          },
                        ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}
