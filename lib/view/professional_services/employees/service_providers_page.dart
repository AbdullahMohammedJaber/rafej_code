import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/view/professional_services/employees/add_service_provider_page.dart';
import 'package:rafeg/view/professional_services/employees/provider_hours_page.dart';
import 'package:rafeg/view/professional_services/employees/time_offs_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/plan_limit_notice.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

class ServiceProvidersCubit extends ListCubit<ServiceProviderModel> {
  ServiceProvidersCubit()
    : super(
        fetch:
            () => UserCaseState().staffUseCase.providers(
              const ServiceStaffQuery(
                page: PageQuery(pageSize: PageQuery.maxPageSize),
              ),
            ),
        parse: ServiceProviderModel.fromJson,
      );
}

/// The service providers (guide section 11: names and photos customers
/// book, not logins) from `GET business/service-staff` (any member). With
/// `ManageCatalog`: add (plan limit `ServiceStaff`), stop/resume, hours and
/// delete; with `ManageBookings`: time off. Stopping, deleting and time off
/// are refused with 409 while the person has bookings (the backend's
/// message is shown, then the list reloads). A provider without hours
/// (`hasWorkingHours = false`) gets a warning: they can't be booked.
class ServiceProvidersPage extends StatelessWidget {
  const ServiceProvidersPage({super.key});

  /// The profile menu shows it to whoever can act on providers.
  static bool isAllowed() =>
      HelperAuth.can(BusinessPermission.manageCatalog) ||
      HelperAuth.can(BusinessPermission.manageBookings);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ServiceProvidersCubit(),
      child: const _ProvidersView(),
    );
  }
}

class _ProvidersView extends StatelessWidget {
  const _ProvidersView();

  Future<void> _delete(
    BuildContext context,
    ServiceProviderModel provider,
  ) async {
    final cubit = context.read<ServiceProvidersCubit>();
    final ok = await confirmAction(
      context,
      title: 'provider.service_providers.delete_title'.tr(),
      body: 'provider.service_providers.delete_confirm'.tr(
        namedArgs: {'name': provider.name.of(context.locale.languageCode)},
      ),
      action: 'provider.service_providers.delete'.tr(),
    );
    if (!ok) return;
    await runListAction(
      () => cubit.act(
        () => UserCaseState().staffUseCase.deleteProvider(provider.id!),
      ),
      'provider.service_providers.deleted',
    );
    SubscriptionStatus.refresh();
  }

  /// Opens the edit form with the details (`GET {id}`); not when their names
  /// can't be read, since saving would erase what the app couldn't read.
  Future<void> _edit(BuildContext context, int id) async {
    final cubit = context.read<ServiceProvidersCubit>();
    showBoatToast();
    final result = await UserCaseState().staffUseCase.provider(id);
    closeAllLoading();
    if (!context.mounted) return;
    if (!result.isSuccess) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      if (result.statusCode == 404) cubit.load();
      return;
    }
    final json = JsonRead.object(result.data);
    final details = json == null ? null : ServiceProviderModel.fromJson(json);
    if (details == null || details.name.ar.isEmpty) {
      showMessage('provider.service_providers.unreadable'.tr(), value: false);
      return;
    }
    final saved = await To(context, AddServiceProviderPage(provider: details));
    if (saved == true) cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ServiceProvidersCubit>();
    final manage = HelperAuth.can(BusinessPermission.manageCatalog);
    final timeOff = HelperAuth.can(BusinessPermission.manageBookings);
    final lang = context.locale.languageCode;
    return LimitsBuilder(
      builder: (context) {
        final canAdd =
            manage && SubscriptionStatus.canAdd(LimitType.serviceStaff);
        return DashPage(
          title: 'provider.service_providers.title'.tr(),
          onAdd:
              canAdd
                  ? () async {
                    await To(context, const AddServiceProviderPage());
                    cubit.load();
                    SubscriptionStatus.refresh();
                  }
                  : null,
          body: Column(
            children: [
              if (manage && !canAdd) const PlanLimitNotice(),
              Expanded(
                child: BlocBuilder<
                  ServiceProvidersCubit,
                  ListState<ServiceProviderModel>
                >(
                  builder:
                      (context, state) => DashListBody<ServiceProviderModel>(
                        state: state,
                        onRefresh: cubit.load,
                        emptyKey: 'provider.service_providers.empty',
                        itemBuilder: (context, provider) {
                          final id = provider.id;
                          return DashItemCard(
                            icon: LucideIcons.userRound,
                            imageUrl: provider.photoUrl,
                            title: provider.name.of(lang),
                            lines: [
                              provider.title.of(lang),
                              if (provider.servicesCount != null)
                                'provider.service_providers.services_count'.tr(
                                  args: ['${provider.servicesCount}'],
                                ),
                            ],
                            warning:
                                provider.hasWorkingHours == false
                                    ? 'provider.service_providers.no_hours'.tr()
                                    : null,
                            active: provider.isActive,
                            onActive:
                                manage && id != null
                                    ? (active) => runListAction(
                                      () => cubit.act(
                                        () => UserCaseState().staffUseCase
                                            .setProviderStatus(id, active),
                                      ),
                                      'provider.service_providers.status_saved',
                                    )
                                    : null,
                            actions: [
                              if (manage && id != null)
                                DashItemAction(
                                  LucideIcons.pencil,
                                  () => _edit(context, id),
                                ),
                              if (manage && id != null)
                                DashItemAction(LucideIcons.clock, () async {
                                  await To(
                                    context,
                                    ProviderHoursPage(
                                      providerId: id,
                                      name: provider.name.of(lang),
                                    ),
                                  );
                                  cubit.load();
                                }),
                              if (timeOff && id != null)
                                DashItemAction(
                                  LucideIcons.calendarOff,
                                  () => To(
                                    context,
                                    TimeOffsPage(
                                      serviceStaffId: id,
                                      name: provider.name.of(lang),
                                    ),
                                  ),
                                ),
                              if (manage && id != null)
                                DashItemAction(
                                  LucideIcons.trash2,
                                  () => _delete(context, provider),
                                  color: Colors.red,
                                ),
                            ],
                          );
                        },
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
