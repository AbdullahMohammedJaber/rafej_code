import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/dashboard/employee_model.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/dashboard/branches_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds a team account (`POST business/staff`, `ManageStaff`): name, phone,
/// role and, for a new number, a temporary password the employee changes on
/// first login. A number that already has an account (e.g. a customer) is
/// linked without changing its password. Not in Figma.
///
/// The roles offered are exactly `GET business/staff/roles` (CONFIRMED:
/// `data` is a list of role names, e.g. `["GeneralManager", "BranchManager",
/// "Accountant", "Receptionist"]` for an owner of a service provider).
/// A branch role (`StaffRole.needsBranch`) shows a branch picker from
/// `GET business/branches` (`BranchModel`, keys unconfirmed); `branchId` is
/// sent only for those roles.
class AddTeamMemberPage extends StatelessWidget {
  /// Edits this member instead (`PUT business/staff/{id}`): name, role and
  /// branch only (the phone can't change; the business never sets their
  /// password). Prefilled from the confirmed `business/staff` row.
  final EmployeeModel? member;

  const AddTeamMemberPage({super.key, this.member});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SubmitCubit()),
        // Lazy: loads `business/branches` only when a branch role is picked.
        BlocProvider(create: (_) => BranchesCubit()),
      ],
      child: SubmitListener(
        successKey: 'provider.team_form.saved',
        child: _AddTeamMemberView(member: member),
      ),
    );
  }
}

class _AddTeamMemberView extends StatefulWidget {
  final EmployeeModel? member;

  const _AddTeamMemberView({this.member});

  @override
  State<_AddTeamMemberView> createState() => _AddTeamMemberViewState();
}

class _AddTeamMemberViewState extends State<_AddTeamMemberView> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  /// The roles the user may give, from the backend; null while loading.
  List<StaffRole>? _roles;
  String? _rolesError;
  StaffRole? _role;
  int? _branchId;

  EmployeeModel? get _editing => widget.member;

  @override
  void initState() {
    super.initState();
    final member = _editing;
    if (member != null) {
      _name.text = member.name;
      _role = member.role;
      _branchId = member.branchId;
    }
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    setState(() {
      _roles = null;
      _rolesError = null;
    });
    final result = await UserCaseState().staffUseCase.roles();
    if (!mounted) return;
    final data = result.data;
    if (result.isSuccess && data is List) {
      final roles = data.map(StaffRole.parse).whereType<StaffRole>().toList();
      // Editing: the member's current role stays visible even when it isn't
      // one the user may give (the backend decides on save).
      final current = _editing?.role;
      if (current != null && !roles.contains(current)) roles.insert(0, current);
      setState(() => _roles = roles);
    } else {
      setState(() {
        _roles = const [];
        _rolesError =
            result.messageAsString.isNotEmpty
                ? result.messageAsString
                : 'general.error'.tr();
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final member = _editing;
    if (member != null) {
      final role = _role;
      if (role == null) {
        showMessage('provider.team_form.pick_role'.tr(), value: false);
        return;
      }
      context.read<SubmitCubit>().run(
        () => UserCaseState().staffUseCase.updateMember(
          member.id!,
          UpdateStaffRequest(
            fullName: _name.text.trim(),
            role: role,
            branchId: role.needsBranch ? _branchId : null,
          ),
        ),
      );
      return;
    }
    // The phone field's own check (PhoneValidation), as on every phone input.
    final error = PhoneValidation.validate(_phone.text.trim());
    if (error != null) {
      showMessage(error, value: false);
      return;
    }
    final request = CreateStaffRequest(
      fullName: _name.text.trim(),
      phoneNumber: _phone.text.trim(),
      role: _role,
      branchId: (_role?.needsBranch ?? false) ? _branchId : null,
      temporaryPassword: _password.text,
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().staffUseCase.createMember(request),
    );
  }

  /// The role chips, a loader while `staff/roles` loads, or its error with
  /// a retry.
  Widget _rolesBody() {
    final roles = _roles;
    if (roles == null) return const _FieldLoader();
    if (_rolesError != null) {
      return _FieldError(message: _rolesError!, onRetry: _loadRoles);
    }
    return DashChoiceChips<StaffRole>(
      options: roles,
      labelOf: (role) => role.labelKey.tr(),
      isSelected: (role) => role == _role,
      onTap: (role) => setState(() => _role = role),
    );
  }

  /// The branch chips from `business/branches`.
  Widget _branchBody() {
    return BlocBuilder<BranchesCubit, ListState<BranchModel>>(
      builder: (context, state) {
        switch (state.status) {
          case ListStatus.loading:
            return const _FieldLoader();
          case ListStatus.failed:
            return _FieldError(
              message: state.message,
              onRetry: context.read<BranchesCubit>().load,
            );
          case ListStatus.loaded:
            final branches = [
              for (final branch in state.items)
                if (branch.id != null) branch,
            ];
            if (branches.isEmpty) {
              return DashNotice('provider.team_form.no_branches'.tr());
            }
            final language = context.locale.languageCode;
            return DashChoiceChips<BranchModel>(
              options: branches,
              labelOf: (branch) => branch.name(language),
              isSelected: (branch) => branch.id == _branchId,
              onTap: (branch) => setState(() => _branchId = branch.id),
            );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return DashPage(
      title:
          (_editing == null
                  ? 'provider.team_form.title'
                  : 'provider.team_form.title_edit')
              .tr(),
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
              large: true,
              label: 'provider.team_form.name'.tr(),
              child: DashTextInput(
                controller: _name,
                hint: 'provider.team_form.name_hint'.tr(),
              ),
            ),
            if (_editing == null) ...[
              gap,
              DashField(
                large: true,
                label: 'provider.team_form.phone'.tr(),
                child: Row(
                  children: [
                    Expanded(
                      child: DashTextInput(
                        controller: _phone,
                        hint: 'auth.login.phone_hint'.tr(),
                        keyboardType: TextInputType.phone,
                        inputFormatters: PhoneValidation.formatters,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 80,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.fieldBorder),
                      ),
                      child: Text(
                        '+965',
                        textDirection: TextDirection.ltr,
                        style: AppTextStyles.cairo(14, lineHeight: 26.2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              DashNotice('provider.team_form.phone_note'.tr()),
            ],
            gap,
            DashField(
              large: true,
              label: 'provider.team_form.role'.tr(),
              child: _rolesBody(),
            ),
            if (_role?.needsBranch ?? false) ...[
              gap,
              DashField(
                large: true,
                label: 'provider.team_form.branch'.tr(),
                child: _branchBody(),
              ),
            ],
            if (_editing == null) ...[
              gap,
              DashField(
                large: true,
                label: 'provider.team_form.password'.tr(),
                optional: true,
                child: DashTextInput(
                  controller: _password,
                  hint: 'provider.team_form.password_hint'.tr(),
                  textDirection: TextDirection.ltr,
                ),
              ),
              const SizedBox(height: 6),
              DashNotice('provider.team_form.password_note'.tr()),
            ],
            gap,
            DashFormActions(
              saveLabel: 'provider.team_form.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// A small loader in place of a field's choices.
class _FieldLoader extends StatelessWidget {
  const _FieldLoader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// A field's choices failed to load: the message and a retry.
class _FieldError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FieldError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.cairo(12, color: AppColors.redDeep),
          ),
        ),
        Pressable(
          onTap: onRetry,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text(
              'general.retry'.tr(),
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
