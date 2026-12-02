import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Time off for a service provider (`POST business/service-staff/time-offs`,
/// `ManageBookings`, guide section 11). Picked in Kuwait time, sent in UTC.
/// Refused with 409 when the person has bookings in that period (they must
/// be cancelled first): the backend message is shown as is. Not in Figma.
///
/// TODO: open it from a provider in the service providers list (needs
/// `GET business/service-staff` parsed from a real sample).
class AddTimeOffPage extends StatelessWidget {
  final int serviceStaffId;

  const AddTimeOffPage({super.key, required this.serviceStaffId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: SubmitListener(
        successKey: 'provider.time_off_form.saved',
        child: _AddTimeOffView(serviceStaffId: serviceStaffId),
      ),
    );
  }
}

class _AddTimeOffView extends StatefulWidget {
  final int serviceStaffId;

  const _AddTimeOffView({required this.serviceStaffId});

  @override
  State<_AddTimeOffView> createState() => _AddTimeOffViewState();
}

class _AddTimeOffViewState extends State<_AddTimeOffView> {
  final _reason = TextEditingController();
  DateTime? _start;
  DateTime? _end;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final start = _start;
    final end = _end;
    // The request can't be built without both times (both required).
    if (start == null || end == null) {
      showMessage('provider.time_off_form.pick_times'.tr(), value: false);
      return;
    }
    final request = StaffTimeOffRequest(
      serviceStaffId: widget.serviceStaffId,
      start: start,
      end: end,
      reason: _reason.text.trim(),
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().staffUseCase.createTimeOff(request),
    );
  }

  Widget _date(String key, DateTime? value, ValueChanged<DateTime> set) {
    return DashField(
      large: true,
      label: 'provider.time_off_form.$key'.tr(),
      child: DashPickerField(
        value: value == null ? null : formatDateTime(value),
        hint: 'provider.offer_form.pick_date'.tr(),
        icon: LucideIcons.calendarClock,
        onTap: () async {
          final picked = await pickDateTime(context, value ?? _start);
          if (picked != null) setState(() => set(picked));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return DashPage(
      title: 'provider.time_off_form.title'.tr(),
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
            DashNotice('provider.time_off_form.note'.tr()),
            gap,
            _date('start', _start, (value) => _start = value),
            gap,
            _date('end', _end, (value) => _end = value),
            gap,
            DashField(
              large: true,
              label: 'provider.time_off_form.reason'.tr(),
              optional: true,
              child: DashTextInput(
                controller: _reason,
                hint: 'provider.time_off_form.reason_hint'.tr(),
                maxLines: 3,
              ),
            ),
            gap,
            DashFormActions(
              saveLabel: 'provider.time_off_form.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
