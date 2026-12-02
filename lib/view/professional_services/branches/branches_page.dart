import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/dashboard/branches_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/branches/add_branch_page.dart';
import 'package:rafeg/view/professional_services/branches/closures_page.dart';
import 'package:rafeg/view/professional_services/branches/branch_items_page.dart';
import 'package:rafeg/view/professional_services/branches/working_hours_page.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/plan_limit_notice.dart';

/// The branches from `GET business/branches`. Each card: open/close now
/// (`ManageBranchAvailability`), working hours and delete (`ManageBranches`).
class BranchesPage extends StatelessWidget {
  const BranchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BranchesCubit(),
      child: const _BranchesView(),
    );
  }
}

/// What the "+" button adds.
enum _AddAction {
  branch('dashboard.branches.add_branch', BusinessPermission.manageBranches),
  closure(
    'dashboard.branches.closures',
    BusinessPermission.manageBranchAvailability,
  );

  final String labelKey;
  final String permission;

  /// Its permission, and for a branch the plan limit (guide section 14).
  bool get allowed =>
      HelperAuth.can(permission) &&
      (this != branch || SubscriptionStatus.canAdd(LimitType.branches));

  const _AddAction(this.labelKey, this.permission);
}

class _BranchesView extends StatelessWidget {
  const _BranchesView();

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<BranchesCubit>();
    final actions = [
      for (final action in _AddAction.values)
        if (action.allowed) action,
    ];
    if (actions.isEmpty) return;
    final action =
        actions.length == 1
            ? actions.single
            : await showOptionsSheet<_AddAction>(
              context: context,
              title: 'dashboard.branches.add_title'.tr(),
              options: actions,
              labelOf: (action) => action.labelKey.tr(),
            );
    if (action == null || !context.mounted) return;
    await To(context, switch (action) {
      _AddAction.branch => const AddBranchPage(),
      _AddAction.closure => const ClosuresPage(),
    });
    cubit.load();
    SubscriptionStatus.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return LimitsBuilder(
      builder:
          (context) => DashPage(
            title: 'dashboard.branches.title'.tr(),
            onAdd:
                _AddAction.values.any((action) => action.allowed)
                    ? () => _add(context)
                    : null,
            body: LimitsBuilder(
              builder:
                  (context) => Column(
                    children: [
                      if (HelperAuth.can(BusinessPermission.manageBranches) &&
                          !_AddAction.branch.allowed)
                        const PlanLimitNotice(),
                      Expanded(
                        child:
                            BlocBuilder<BranchesCubit, ListState<BranchModel>>(
                              builder:
                                  (context, state) => DashListBody<BranchModel>(
                                    state: state,
                                    onRefresh:
                                        context.read<BranchesCubit>().load,
                                    emptyKey: 'dashboard.branches.empty',
                                    itemBuilder:
                                        (context, branch) =>
                                            _BranchCard(branch: branch),
                                  ),
                            ),
                      ),
                    ],
                  ),
            ),
          ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  final BranchModel branch;

  const _BranchCard({required this.branch});

  Future<void> _run(
    BuildContext context,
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

  /// `GET business/branches/{id}`; null (after the backend's message, and a
  /// reload on 404) when it fails.
  Future<({bool ok, BranchModel? details})> _loadDetails(
    BuildContext context,
  ) async {
    final cubit = context.read<BranchesCubit>();
    showBoatToast();
    final result = await UserCaseState().branchesUseCase.branch(branch.id!);
    closeAllLoading();
    if (!result.isSuccess) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      if (result.statusCode == 404) cubit.load();
      return (ok: false, details: null);
    }
    final data = result.data;
    return (
      ok: true,
      details: data is Map<String, dynamic> ? BranchModel.fromJson(data) : null,
    );
  }

  /// The edit form starts from the details; when their names can't be read
  /// it doesn't open (saving would erase what the app couldn't read).
  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<BranchesCubit>();
    final loaded = await _loadDetails(context);
    if (!loaded.ok || !context.mounted) return;
    final details = loaded.details;
    if (details == null || details.nameAr.isEmpty) {
      showMessage('dashboard.branches.unreadable'.tr(), value: false);
      return;
    }
    final saved = await To(context, AddBranchPage(branch: details));
    if (saved == true) cubit.load();
  }

  /// The hours page replaces the whole week, so it opens with the branch's
  /// current hours from its details.
  Future<void> _openHours(BuildContext context) async {
    final cubit = context.read<BranchesCubit>();
    final loaded = await _loadDetails(context);
    if (!loaded.ok || !context.mounted) return;
    final details = loaded.details;
    await To(
      context,
      WorkingHoursPage(
        branchId: branch.id!,
        initial: details?.workingHours ?? const [],
        hoursUnknown: !(details?.hoursKnown ?? false),
      ),
    );
    cubit.load();
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<BranchesCubit>();
    final lang = context.locale.languageCode;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'dashboard.branches.delete_title'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Text(
              'dashboard.branches.delete_confirm'.tr(
                namedArgs: {'name': branch.name(lang)},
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
                  'dashboard.branches.delete'.tr(),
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
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      () => cubit.delete(branch),
      'dashboard.branches.deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final cubit = context.read<BranchesCubit>();
    final hasId = branch.id != null;
    final canToggle =
        hasId && HelperAuth.can(BusinessPermission.manageBranchAvailability);
    final canManage =
        hasId && HelperAuth.can(BusinessPermission.manageBranches);
    final canItems = hasId && BranchItemsPage.isAllowed();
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
                  branch.name(lang),
                  style: AppTextStyles.cairo(
                    14,
                    weight: FontWeight.w700,
                    lineHeight: 21,
                  ),
                ),
              ),
              StatusBadge(
                label:
                    (branch.isActive
                            ? 'dashboard.branches.open'
                            : 'dashboard.branches.closed')
                        .tr(),
                tone: branch.isActive ? BadgeTone.done : BadgeTone.neutral,
                fontSize: 10,
              ),
            ],
          ),
          if (branch.fullAddress.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              branch.fullAddress,
              style: AppTextStyles.cairo(
                11,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 16.5,
              ),
            ),
          ],
          if (canToggle || canManage || canItems) ...[
            const SizedBox(height: 12),
            Container(height: 2, color: AppColors.neutralFill),
            const SizedBox(height: 8),
            Row(
              children: [
                if (canToggle) ...[
                  Text(
                    'dashboard.branches.open_now'.tr(),
                    style: AppTextStyles.cairo(11, weight: FontWeight.w600),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 44,
                    height: 24,
                    child: FittedBox(
                      child: CupertinoSwitch(
                        value: branch.isActive,
                        activeTrackColor: AppColors.primary,
                        onChanged:
                            (open) => _run(
                              context,
                              () => cubit.setOpen(branch, open),
                              'dashboard.branches.status_saved',
                            ),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (canItems) ...[
                  _CardButton(
                    icon: LucideIcons.scissors,
                    onTap:
                        () => To(
                          context,
                          BranchItemsPage(
                            branchId: branch.id!,
                            branchName: branch.name(lang),
                          ),
                        ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (canManage) ...[
                  _CardButton(
                    icon: LucideIcons.pencil,
                    onTap: () => _edit(context),
                  ),
                  const SizedBox(width: 8),
                  _CardButton(
                    icon: LucideIcons.clock,
                    label: 'dashboard.branches.hours'.tr(),
                    onTap: () => _openHours(context),
                  ),
                  const SizedBox(width: 8),
                  _CardButton(
                    icon: LucideIcons.trash2,
                    color: AppColors.redDeep,
                    onTap: () => _delete(context),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback onTap;

  const _CardButton({
    required this.icon,
    required this.onTap,
    this.label,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 33,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label!,
                style: AppTextStyles.cairo(
                  11,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
