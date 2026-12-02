import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/employees/add_time_off_page.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

class _Filter {
  bool includePast = false;
}

class _TimeOffsCubit extends ListCubit<TimeOffModel> {
  final _Filter filter;

  _TimeOffsCubit._(int serviceStaffId, this.filter)
    : super(
        fetch:
            () => UserCaseState().staffUseCase.timeOffs(
              serviceStaffId: serviceStaffId,
              includePast: filter.includePast,
            ),
        parse: TimeOffModel.fromJson,
      );

  factory _TimeOffsCubit(int serviceStaffId) =>
      _TimeOffsCubit._(serviceStaffId, _Filter());
}

/// One service provider's time off (`GET business/service-staff/time-offs`,
/// `ManageBookings`): current and upcoming, or with the past ones; add
/// (refused with 409 when they have bookings in that period) and delete.
class TimeOffsPage extends StatelessWidget {
  final int serviceStaffId;
  final String name;

  const TimeOffsPage({
    super.key,
    required this.serviceStaffId,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _TimeOffsCubit(serviceStaffId),
      child: _TimeOffsView(serviceStaffId: serviceStaffId, name: name),
    );
  }
}

class _TimeOffsView extends StatefulWidget {
  final int serviceStaffId;
  final String name;

  const _TimeOffsView({required this.serviceStaffId, required this.name});

  @override
  State<_TimeOffsView> createState() => _TimeOffsViewState();
}

class _TimeOffsViewState extends State<_TimeOffsView> {
  _TimeOffsCubit get _cubit => context.read<_TimeOffsCubit>();

  Future<void> _delete(TimeOffModel timeOff) async {
    final ok = await confirmAction(
      context,
      title: 'provider.time_offs.delete_title'.tr(),
      body: 'provider.time_offs.delete_confirm'.tr(),
      action: 'provider.time_offs.delete'.tr(),
    );
    if (!ok) return;
    await runListAction(
      () => _cubit.act(
        () => UserCaseState().staffUseCase.deleteTimeOff(timeOff.id!),
      ),
      'provider.time_offs.deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return DashPage(
      title: 'provider.time_offs.title'.tr(args: [widget.name]),
      onAdd: () async {
        await To(
          context,
          AddTimeOffPage(serviceStaffId: widget.serviceStaffId),
        );
        _cubit.load();
      },
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: DashSwitchRow(
              label: 'provider.time_offs.include_past'.tr(),
              value: _cubit.filter.includePast,
              activeLabel: '',
              inactiveLabel: '',
              onChanged: (value) {
                setState(() => _cubit.filter.includePast = value);
                _cubit.load();
              },
            ),
          ),
          Expanded(
            child: BlocBuilder<_TimeOffsCubit, ListState<TimeOffModel>>(
              builder:
                  (context, state) => DashListBody<TimeOffModel>(
                    state: state,
                    onRefresh: _cubit.load,
                    emptyKey: 'provider.time_offs.empty',
                    itemBuilder:
                        (context, timeOff) => DashItemCard(
                          icon: LucideIcons.calendarOff,
                          title: [
                            if (timeOff.start != null)
                              formatDateTime(timeOff.start!),
                            if (timeOff.end != null)
                              formatDateTime(timeOff.end!),
                          ].join(' ← '),
                          lines: [
                            if (timeOff.reason != null) timeOff.reason!,
                            if (!timeOff.staffName.isEmpty)
                              timeOff.staffName.of(lang),
                          ],
                          actions: [
                            if (timeOff.id != null)
                              DashItemAction(
                                LucideIcons.trash2,
                                () => _delete(timeOff),
                                color: Colors.red,
                              ),
                          ],
                        ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
