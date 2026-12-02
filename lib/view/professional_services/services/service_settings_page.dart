import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// A service's booking settings (guide section 11, step 2; GET
/// `BusinessMember`, PUT `ManageCatalog`): at the shop, at the customer's or
/// both; for home visits the fee (0 = free) and max distance from the
/// branch; a break after the service. Not in Figma. Opened right after a
/// service is created ([isNewService]).
///
/// The GET's `activeStaffCount = 0` (guide) means the service can't be
/// booked yet: a warning says to add a service provider with working hours.
/// The form is prefilled from the GET only when it uses the request's field
/// names (UNCONFIRMED: no sample yet).
/// TODO: open it from a service card once the services list is parsed.
class ServiceSettingsPage extends StatelessWidget {
  final int itemId;
  final bool isNewService;

  const ServiceSettingsPage({
    super.key,
    required this.itemId,
    this.isNewService = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: SubmitListener(
        successKey: 'provider.service_settings.saved',
        child: _ServiceSettingsView(itemId: itemId, isNewService: isNewService),
      ),
    );
  }
}

class _ServiceSettingsView extends StatefulWidget {
  final int itemId;
  final bool isNewService;

  const _ServiceSettingsView({
    required this.itemId,
    required this.isNewService,
  });

  @override
  State<_ServiceSettingsView> createState() => _ServiceSettingsViewState();
}

class _ServiceSettingsViewState extends State<_ServiceSettingsView> {
  final _fee = TextEditingController();
  final _distance = TextEditingController();
  final _buffer = TextEditingController();
  ServiceLocation _location = ServiceLocation.atBusiness;

  /// From the GET (`activeStaffCount = 0`): nobody can be booked for it.
  bool _noStaff = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await UserCaseState().bookingsUseCase.serviceSettings(
      widget.itemId,
    );
    final data = result.data;
    if (!mounted || !result.isSuccess || data is! Map) return;
    setState(() {
      _noStaff = data['activeStaffCount'] == 0;
      for (final location in ServiceLocation.values) {
        if (location.value == data['locationType']) _location = location;
      }
      void text(TextEditingController controller, String key) {
        final value = data[key];
        if (value is num) controller.text = '$value';
      }

      text(_fee, 'homeServiceFee');
      text(_distance, 'maxDistanceKm');
      text(_buffer, 'bufferMinutes');
    });
  }

  @override
  void dispose() {
    _fee.dispose();
    _distance.dispose();
    _buffer.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final request = ServiceSettingsRequest(
      location: _location,
      homeServiceFee: double.tryParse(_fee.text),
      maxDistanceKm: double.tryParse(_distance.text),
      bufferMinutes: int.tryParse(_buffer.text) ?? 0,
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().bookingsUseCase.saveServiceSettings(
        widget.itemId,
        request,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return DashPage(
      title: 'provider.service_settings.title'.tr(),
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
            // A new service has no provider yet either (guide section 11).
            if (_noStaff || widget.isNewService) ...[
              DashNotice(
                'provider.service_settings.no_staff'.tr(),
                color: AppColors.redDeep,
                icon: LucideIcons.userX,
              ),
              const SizedBox(height: 20),
            ],
            DashField(
              large: true,
              label: 'provider.service_settings.location'.tr(),
              child: DashChoiceChips<ServiceLocation>(
                options: ServiceLocation.values,
                labelOf:
                    (value) =>
                        'provider.service_settings.locations.${value.name}'
                            .tr(),
                isSelected: (value) => value == _location,
                onTap: (value) => setState(() => _location = value),
              ),
            ),
            gap,
            if (_location.atHome) ...[
              DashField(
                large: true,
                label: 'provider.service_settings.home_fee'.tr(),
                child: DashTextInput(
                  controller: _fee,
                  hint: 'provider.service_settings.home_fee_hint'.tr(),
                  suffix: 'dashboard.currency_symbol'.tr(),
                  keyboardType: decimal,
                  inputFormatters: [priceInputFormatter],
                ),
              ),
              gap,
              DashField(
                large: true,
                label: 'provider.service_settings.distance'.tr(),
                child: DashTextInput(
                  controller: _distance,
                  hint: '0',
                  suffix: 'provider.service_settings.km'.tr(),
                  mutedSuffix: true,
                  keyboardType: decimal,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d{0,3}\.?\d?'),
                    ),
                  ],
                ),
              ),
              gap,
            ],
            DashField(
              large: true,
              label: 'provider.service_settings.buffer'.tr(),
              child: DashTextInput(
                controller: _buffer,
                hint: '0',
                suffix: 'provider.booking_settings.minutes'.tr(),
                mutedSuffix: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
              ),
            ),
            gap,
            DashFormActions(
              saveLabel: 'provider.service_settings.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
