import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/dashboard/branches_cubit.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

typedef _DetailsCubit = DataCubit<ServiceProviderModel>;

/// A service provider's week (`PUT business/service-staff/{id}/working-hours`,
/// `ManageCatalog`): each period in one branch, `HH:mm` Kuwait time, ending
/// after it starts on the same day (never past midnight), at most 3 a day,
/// never overlapping (even across branches). The PUT replaces the whole
/// week, so the page starts from `GET business/service-staff/{id}` and warns
/// when the current hours can't be read.
class ProviderHoursPage extends StatelessWidget {
  final int providerId;
  final String name;

  const ProviderHoursPage({
    super.key,
    required this.providerId,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create:
              (_) => _DetailsCubit(
                fetch: () => UserCaseState().staffUseCase.provider(providerId),
                parse:
                    (data) => ServiceProviderModel.fromJson(
                      JsonRead.object(data) ?? const {},
                    ),
              ),
        ),
        BlocProvider(create: (_) => BranchesCubit()),
        BlocProvider(create: (_) => SubmitCubit()),
      ],
      child: SubmitListener(
        successKey: 'provider.provider_hours.saved',
        child: DashPage(
          title: 'provider.provider_hours.title'.tr(args: [name]),
          body: BlocBuilder<_DetailsCubit, DataState<ServiceProviderModel>>(
            builder:
                (context, state) => DataBody<ServiceProviderModel>(
                  state: state,
                  onRefresh: () async {
                    await context.read<_DetailsCubit>().load();
                  },
                  builder:
                      (context, provider) => _HoursForm(
                        providerId: providerId,
                        provider: provider,
                      ),
                ),
          ),
        ),
      ),
    );
  }
}

class _Period {
  int? branchId;
  TimeOfDay start;
  TimeOfDay end;

  _Period({this.branchId, required this.start, required this.end});
}

TimeOfDay _parse(String value) {
  final parts = value.split(':');
  return TimeOfDay(
    hour: int.tryParse(parts.first) ?? 0,
    minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
}

int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

class _HoursForm extends StatefulWidget {
  final int providerId;
  final ServiceProviderModel provider;

  const _HoursForm({required this.providerId, required this.provider});

  @override
  State<_HoursForm> createState() => _HoursFormState();
}

class _HoursFormState extends State<_HoursForm> {
  static const _maxPerDay = 3;

  late final Map<WeekDay, List<_Period>> _week = {
    for (final day in WeekDay.values)
      day: [
        for (final item in widget.provider.workingHours)
          if (item.day == day)
            _Period(
              branchId: item.branchId,
              start: _parse(item.startTime),
              end: _parse(item.endTime),
            ),
      ],
  };

  Future<void> _pickBranch(_Period period, List<BranchModel> branches) async {
    final lang = context.locale.languageCode;
    final picked = await showOptionsSheet<BranchModel>(
      context: context,
      title: 'provider.provider_hours.branch'.tr(),
      options: [
        for (final branch in branches)
          if (branch.id != null) branch,
      ],
      labelOf: (branch) => branch.name(lang),
    );
    if (picked != null) setState(() => period.branchId = picked.id);
  }

  Future<void> _pickTime(_Period period, {required bool start}) async {
    final picked = await pickTime(context, start ? period.start : period.end);
    if (picked == null) return;
    setState(() {
      if (start) {
        period.start = picked;
      } else {
        period.end = picked;
      }
    });
  }

  /// The app's own checks of the guide's rules; the rest (e.g. an overlap
  /// with another provider's branch rule) are the backend's 400 messages.
  String? _validate() {
    for (final entry in _week.entries) {
      final periods = entry.value;
      for (final period in periods) {
        if (period.branchId == null) {
          return 'provider.provider_hours.pick_branch'.tr();
        }
        if (_minutes(period.end) <= _minutes(period.start)) {
          return 'provider.provider_hours.end_after_start'.tr(
            args: [entry.key.labelKey.tr()],
          );
        }
      }
      final sorted = [...periods]
        ..sort((a, b) => _minutes(a.start).compareTo(_minutes(b.start)));
      for (var i = 1; i < sorted.length; i++) {
        if (_minutes(sorted[i].start) < _minutes(sorted[i - 1].end)) {
          return 'provider.provider_hours.overlap'.tr(
            args: [entry.key.labelKey.tr()],
          );
        }
      }
    }
    return null;
  }

  void _save() {
    final error = _validate();
    if (error != null) {
      showMessage(error, value: false);
      return;
    }
    final periods = [
      for (final entry in _week.entries)
        for (final period in entry.value)
          StaffWorkingHourItem(
            branchId: period.branchId!,
            day: entry.key,
            startTime: formatHhMm(period.start),
            endTime: formatHhMm(period.end),
          ),
    ];
    context.read<SubmitCubit>().run(
      () => UserCaseState().staffUseCase.setProviderHours(
        widget.providerId,
        periods,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return BlocBuilder<BranchesCubit, ListState<BranchModel>>(
      builder: (context, branchesState) {
        final branches = branchesState.items;
        String branchName(int? id) {
          for (final branch in branches) {
            if (branch.id == id) return branch.name(lang);
          }
          return 'provider.provider_hours.branch'.tr();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
          children: [
            if (!widget.provider.hoursKnown) ...[
              DashNotice(
                'provider.provider_hours.unknown_hours'.tr(),
                icon: LucideIcons.triangleAlert,
              ),
              const SizedBox(height: 12),
            ],
            if (branchesState.status == ListStatus.failed) ...[
              DashLoadedChoices(
                loading: false,
                error: branchesState.message,
                onRetry: context.read<BranchesCubit>().load,
                builder: (_) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
            ],
            for (final day in WeekDay.values) ...[
              DashCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            day.labelKey.tr(),
                            style: AppTextStyles.cairo(
                              13,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (_week[day]!.isEmpty)
                          Text(
                            'provider.provider_hours.off'.tr(),
                            style: AppTextStyles.cairo(
                              11,
                              color: AppColors.hint,
                            ),
                          ),
                        if (_week[day]!.length < _maxPerDay)
                          Pressable(
                            onTap:
                                () => setState(
                                  () => _week[day]!.add(
                                    _Period(
                                      branchId:
                                          branches.length == 1
                                              ? branches.single.id
                                              : null,
                                      start: const TimeOfDay(
                                        hour: 9,
                                        minute: 0,
                                      ),
                                      end: const TimeOfDay(hour: 17, minute: 0),
                                    ),
                                  ),
                                ),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                LucideIcons.plus,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (final period in _week[day]!) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: DashPickerField(
                              value:
                                  period.branchId == null
                                      ? null
                                      : branchName(period.branchId),
                              hint: 'provider.provider_hours.branch'.tr(),
                              height: 42,
                              onTap: () => _pickBranch(period, branches),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 3,
                            child: DashPickerField(
                              value: formatHhMm(period.start),
                              hint: '',
                              height: 42,
                              icon: LucideIcons.clock,
                              onTap: () => _pickTime(period, start: true),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 3,
                            child: DashPickerField(
                              value: formatHhMm(period.end),
                              hint: '',
                              height: 42,
                              icon: LucideIcons.clock,
                              onTap: () => _pickTime(period, start: false),
                            ),
                          ),
                          Pressable(
                            onTap:
                                () =>
                                    setState(() => _week[day]!.remove(period)),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                LucideIcons.x,
                                size: 16,
                                color: AppColors.redDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            DashFormActions(
              saveLabel: 'provider.provider_hours.save'.tr(),
              onSave: _save,
            ),
          ],
        );
      },
    );
  }
}
