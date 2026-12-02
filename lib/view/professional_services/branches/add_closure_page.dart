import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/managment/dashboard/branches_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/branches/closure_form_cubit.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// A temporary closure (holiday, maintenance): `POST business/closures`,
/// `ManageBranchAvailability`. Not in Figma; built in the app's form style.
/// Times are picked in Kuwait time and sent in UTC.
///
/// The branch comes from `GET business/branches` (a branch employee only
/// gets theirs); no `branchId` = every branch (owner and general manager
/// only: the backend refuses it for the others with its message).
class AddClosurePage extends StatelessWidget {
  const AddClosurePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ClosureFormCubit()),
        BlocProvider(create: (_) => BranchesCubit()),
      ],
      child: const _AddClosureView(),
    );
  }
}

/// A branch choice; [branch] null = every branch.
class _BranchChoice {
  final BranchModel? branch;

  const _BranchChoice(this.branch);
}

class _AddClosureView extends StatefulWidget {
  const _AddClosureView();

  @override
  State<_AddClosureView> createState() => _AddClosureViewState();
}

class _AddClosureViewState extends State<_AddClosureView> {
  final _reasonAr = TextEditingController();
  final _reasonEn = TextEditingController();

  /// null = every branch.
  BranchModel? _branch;

  /// Kuwait time.
  DateTime? _start;
  DateTime? _end;

  @override
  void dispose() {
    _reasonAr.dispose();
    _reasonEn.dispose();
    super.dispose();
  }

  /// Date then time; null when cancelled.
  Future<DateTime?> _pickDateTime(DateTime? current) async {
    final now = ApiFormat.toKuwait(DateTime.now());
    final initial = current ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String? _format(DateTime? value) =>
      value == null
          ? null
          : DateFormat('yyyy/MM/dd  HH:mm', 'en').format(value);

  void _save() {
    FocusScope.of(context).unfocus();
    final start = _start;
    final end = _end;
    // The request can't be built without both times (the backend requires
    // them); everything else is checked by the backend.
    if (start == null || end == null) {
      showMessage('dashboard.closure_form.pick_times'.tr(), value: false);
      return;
    }
    context.read<ClosureFormCubit>().create(
      BranchClosureRequest(
        branchId: _branch?.id,
        start: start,
        end: end,
        reasonAr: _reasonAr.text.trim(),
        reasonEn: _reasonEn.text.trim(),
      ),
    );
  }

  Future<void> _pickBranch() async {
    final cubit = context.read<BranchesCubit>();
    if (cubit.state.status == ListStatus.failed) cubit.load();
    final lang = context.locale.languageCode;
    final picked = await showOptionsSheet<_BranchChoice>(
      context: context,
      title: 'dashboard.closure_form.branch'.tr(),
      options: [
        const _BranchChoice(null),
        for (final branch in cubit.state.items)
          if (branch.id != null) _BranchChoice(branch),
      ],
      labelOf:
          (choice) =>
              choice.branch?.name(lang) ??
              'dashboard.closure_form.every_branch'.tr(),
    );
    if (picked != null) setState(() => _branch = picked.branch);
  }

  void _onState(BuildContext context, ClosureFormState state) {
    switch (state.status) {
      case SubmitStatus.loading:
        showBoatToast();
      case SubmitStatus.success:
        closeAllLoading();
        showMessage(
          state.message.isNotEmpty
              ? state.message
              : 'dashboard.closure_form.saved'.tr(),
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
    const gap = SizedBox(height: 24);
    return BlocListener<ClosureFormCubit, ClosureFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _onState,
      child: DashPage(
        title: 'dashboard.closure_form.title'.tr(),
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
              DashField(
                label: 'dashboard.closure_form.branch'.tr(),
                child: DashPickerField(
                  value:
                      _branch?.name(context.locale.languageCode) ??
                      'dashboard.closure_form.every_branch'.tr(),
                  hint: '',
                  icon: LucideIcons.store,
                  onTap: _pickBranch,
                ),
              ),
              gap,
              DashField(
                label: 'dashboard.closure_form.start'.tr(),
                child: DashPickerField(
                  value: _format(_start),
                  hint: 'dashboard.closure_form.pick'.tr(),
                  icon: LucideIcons.calendarClock,
                  onTap: () async {
                    final picked = await _pickDateTime(_start);
                    if (picked != null) setState(() => _start = picked);
                  },
                ),
              ),
              gap,
              DashField(
                label: 'dashboard.closure_form.end'.tr(),
                child: DashPickerField(
                  value: _format(_end),
                  hint: 'dashboard.closure_form.pick'.tr(),
                  icon: LucideIcons.calendarClock,
                  onTap: () async {
                    final picked = await _pickDateTime(_end ?? _start);
                    if (picked != null) setState(() => _end = picked);
                  },
                ),
              ),
              gap,
              DashField(
                label: 'dashboard.closure_form.reason_ar'.tr(),
                optional: true,
                child: DashTextInput(
                  controller: _reasonAr,
                  hint: 'dashboard.closure_form.reason_ar_hint'.tr(),
                ),
              ),
              gap,
              DashField(
                label: 'dashboard.closure_form.reason_en'.tr(),
                optional: true,
                child: DashTextInput(
                  controller: _reasonEn,
                  hint: 'dashboard.closure_form.reason_en_hint'.tr(),
                  textDirection: TextDirection.ltr,
                ),
              ),
              const SizedBox(height: 20),
              DashFormActions(
                saveLabel: 'dashboard.closure_form.save'.tr(),
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
