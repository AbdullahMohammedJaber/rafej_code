import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/managment/branches/working_hours_cubit.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// A branch's week (`PUT business/branches/{id}/working-hours`,
/// `ManageBranches`). Times are `HH:mm` in Kuwait time; a day with no period
/// is closed; at most 3 periods a day; a close time before the open time runs
/// into the next day. Saving replaces the whole week, so [initial] must hold
/// the branch's current hours (empty only for a new branch).
///
/// Opened right after creating a branch ([isNewBranch]: the branch stays
/// closed until this is saved).
/// Opened from a branch card with [initial] read from the branch details.
class WorkingHoursPage extends StatelessWidget {
  final int branchId;
  final List<WorkingHourItem> initial;
  final bool isNewBranch;

  /// The current hours couldn't be read: warn that saving replaces the week.
  final bool hoursUnknown;

  const WorkingHoursPage({
    super.key,
    required this.branchId,
    this.initial = const [],
    this.isNewBranch = false,
    this.hoursUnknown = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => WorkingHoursCubit(branchId),
      child: _WorkingHoursView(
        initial: initial,
        isNewBranch: isNewBranch,
        hoursUnknown: hoursUnknown,
      ),
    );
  }
}

class _Period {
  TimeOfDay open;
  TimeOfDay close;

  _Period(this.open, this.close);

  /// Closing before opening = runs past midnight.
  bool get overnight =>
      close.hour * 60 + close.minute < open.hour * 60 + open.minute;
}

class _WorkingHoursView extends StatefulWidget {
  final List<WorkingHourItem> initial;
  final bool isNewBranch;
  final bool hoursUnknown;

  const _WorkingHoursView({
    required this.initial,
    required this.isNewBranch,
    required this.hoursUnknown,
  });

  @override
  State<_WorkingHoursView> createState() => _WorkingHoursViewState();
}

class _WorkingHoursViewState extends State<_WorkingHoursView> {
  late final Map<WeekDay, List<_Period>> _week = {
    for (final day in WeekDay.values)
      day: [
        for (final item in widget.initial)
          if (item.day == day)
            _Period(_parse(item.openTime), _parse(item.closeTime)),
      ],
  };

  static TimeOfDay _parse(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 0,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  static String _format(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  void _addPeriod(WeekDay day) {
    final periods = _week[day]!;
    if (periods.length >= UpdateWorkingHoursRequest.maxPeriodsPerDay) return;
    setState(
      () => periods.add(
        _Period(
          const TimeOfDay(hour: 9, minute: 0),
          const TimeOfDay(hour: 17, minute: 0),
        ),
      ),
    );
  }

  Future<void> _pickTime(_Period period, {required bool open}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: open ? period.open : period.close,
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
    );
    if (picked == null) return;
    setState(() => open ? period.open = picked : period.close = picked);
  }

  void _save() {
    context.read<WorkingHoursCubit>().save([
      for (final entry in _week.entries)
        for (final period in entry.value)
          WorkingHourItem(
            day: entry.key,
            openTime: _format(period.open),
            closeTime: _format(period.close),
          ),
    ]);
  }

  void _onState(BuildContext context, WorkingHoursState state) {
    switch (state.status) {
      case SubmitStatus.loading:
        showBoatToast();
      case SubmitStatus.success:
        closeAllLoading();
        showMessage(
          state.message.isNotEmpty
              ? state.message
              : 'dashboard.working_hours.saved'.tr(),
          value: true,
        );
        Navigator.of(context).pop(true);
      case SubmitStatus.failure:
        closeAllLoading();
        showMessage(state.message, value: false);
      case SubmitStatus.idle:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WorkingHoursCubit, WorkingHoursState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _onState,
      child: DashPage(
        title: 'dashboard.working_hours.title'.tr(),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            15,
            15,
            15,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (widget.hoursUnknown) ...[
              _Banner('dashboard.working_hours.hours_unknown'.tr()),
              const SizedBox(height: 12),
            ],
            if (widget.isNewBranch) ...[
              _Banner('dashboard.working_hours.new_branch'.tr()),
              const SizedBox(height: 12),
            ],
            Text(
              'dashboard.working_hours.note'.tr(),
              style: AppTextStyles.cairo(
                11,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 18,
              ),
            ),
            const SizedBox(height: 12),
            for (final (index, day) in WeekDay.values.indexed) ...[
              FadeSlideIn.staggered(
                index: index,
                offsetY: 16,
                child: _DayCard(
                  day: day,
                  periods: _week[day]!,
                  format: _format,
                  onAdd: () => _addPeriod(day),
                  onRemove:
                      (period) => setState(() => _week[day]!.remove(period)),
                  onPick: _pickTime,
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            DashFormActions(
              saveLabel: 'dashboard.working_hours.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// A light gold notice.
class _Banner extends StatelessWidget {
  final String text;

  const _Banner(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.info, size: 18, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w600,
                color: AppColors.secondary,
                lineHeight: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final WeekDay day;
  final List<_Period> periods;
  final String Function(TimeOfDay) format;
  final VoidCallback onAdd;
  final ValueChanged<_Period> onRemove;
  final Future<void> Function(_Period, {required bool open}) onPick;

  const _DayCard({
    required this.day,
    required this.periods,
    required this.format,
    required this.onAdd,
    required this.onRemove,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final canAdd = periods.length < UpdateWorkingHoursRequest.maxPeriodsPerDay;
    return DashCard(
      padding: const EdgeInsets.all(15),
      radius: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  day.labelKey.tr(),
                  style: AppTextStyles.cairo(
                    14,
                    weight: FontWeight.w700,
                    lineHeight: 21,
                  ),
                ),
              ),
              if (periods.isEmpty)
                Text(
                  'dashboard.working_hours.closed'.tr(),
                  style: AppTextStyles.cairo(
                    11,
                    weight: FontWeight.w600,
                    color: AppColors.muted,
                    lineHeight: 16.5,
                  ),
                ),
              if (canAdd) ...[
                const SizedBox(width: 12),
                Pressable(
                  onTap: onAdd,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.plus,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'dashboard.working_hours.add_period'.tr(),
                        style: AppTextStyles.cairo(
                          11,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                          lineHeight: 16.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          for (final period in periods) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DashPickerField(
                    value: format(period.open),
                    hint: 'dashboard.working_hours.open'.tr(),
                    icon: LucideIcons.clock,
                    onTap: () => onPick(period, open: true),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(LucideIcons.minus, size: 14, color: AppColors.hint),
                const SizedBox(width: 8),
                Expanded(
                  child: DashPickerField(
                    value: format(period.close),
                    hint: 'dashboard.working_hours.close'.tr(),
                    icon: LucideIcons.clock,
                    onTap: () => onPick(period, open: false),
                  ),
                ),
                const SizedBox(width: 8),
                Pressable(
                  onTap: () => onRemove(period),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      LucideIcons.trash2,
                      size: 18,
                      color: AppColors.redDeep,
                    ),
                  ),
                ),
              ],
            ),
            if (period.overnight)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'dashboard.working_hours.next_day'.tr(),
                  style: AppTextStyles.cairo(
                    10,
                    weight: FontWeight.w600,
                    color: AppColors.secondary,
                    lineHeight: 15,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
