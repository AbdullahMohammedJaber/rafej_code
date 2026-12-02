import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/dashboard/employee_model.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/staff/team_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/employees/add_team_member_page.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/plan_limit_notice.dart';

/// The team accounts from `GET business/staff` (the whole page needs
/// `ManageStaff`, from the profile menu). Each member: stop/resume and
/// remove. Service providers are a different thing (guide section 11,
/// services page).
class EmployeesPage extends StatelessWidget {
  const EmployeesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => TeamCubit(), child: const _TeamView());
  }
}

class _TeamView extends StatelessWidget {
  const _TeamView();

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

  Future<void> _remove(BuildContext context, EmployeeModel member) async {
    final cubit = context.read<TeamCubit>();
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'provider.team.remove_title'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Text(
              'provider.team.remove_confirm'.tr(
                namedArgs: {'name': member.name},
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
                  'provider.team.remove'.tr(),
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
    await _run(() => cubit.remove(member), 'provider.team.removed');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TeamCubit>();
    return LimitsBuilder(
      builder:
          (context) => DashPage(
            title: 'dashboard.employees.title'.tr(),
            onAdd:
                !SubscriptionStatus.canAdd(LimitType.staff)
                    ? null
                    : () async {
                      await To(context, const AddTeamMemberPage());
                      cubit.load();
                      SubscriptionStatus.refresh();
                    },
            body: LimitsBuilder(
              builder:
                  (context) => Column(
                    children: [
                      if (!SubscriptionStatus.canAdd(LimitType.staff))
                        const PlanLimitNotice(),
                      Expanded(
                        child: BlocBuilder<TeamCubit, ListState<EmployeeModel>>(
                          builder:
                              (context, state) => DashListBody<EmployeeModel>(
                                state: state,
                                onRefresh: cubit.load,
                                emptyKey: 'provider.team.empty',
                                itemBuilder:
                                    (context, member) => _MemberCard(
                                      member: member,
                                      onActive:
                                          member.id == null
                                              ? null
                                              : (active) => _run(
                                                () => cubit.setActive(
                                                  member,
                                                  active,
                                                ),
                                                'provider.team.status_saved',
                                              ),
                                      onRemove:
                                          member.id == null
                                              ? null
                                              : () => _remove(context, member),
                                      // The owner isn't edited from here.
                                      onEdit:
                                          member.id == null ||
                                                  member.role == StaffRole.owner
                                              ? null
                                              : () async {
                                                final saved = await To(
                                                  context,
                                                  AddTeamMemberPage(
                                                    member: member,
                                                  ),
                                                );
                                                if (saved == true) cubit.load();
                                              },
                                    ),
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

class _MemberCard extends StatelessWidget {
  final EmployeeModel member;
  final ValueChanged<bool>? onActive;
  final VoidCallback? onRemove;
  final VoidCallback? onEdit;

  const _MemberCard({
    required this.member,
    this.onActive,
    this.onRemove,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final role = member.role?.labelKey.tr() ?? member.roleText;
    final branch = member.branch(context.locale.languageCode);
    final subtitle = [
      role,
      if (branch != null) branch,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.all(14.72),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14.72),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.22),
          width: 1.84,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 3.68),
            blurRadius: 11.04,
          ),
        ],
      ),
      child: Row(
        children: [
          IconTile(
            icon: LucideIcons.user,
            color: AppColors.primary,
            gradient: AppGradients.css(135, const [
              AppColors.primary,
              Color(0xFF2D9B5E),
            ]),
            size: 52,
            iconSize: 23,
            radius: 14.72,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: AppTextStyles.cairo(
                    15,
                    weight: FontWeight.w900,
                    lineHeight: 23,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: AppTextStyles.cairo(
                      12,
                      color: AppColors.muted,
                      lineHeight: 18,
                    ),
                  ),
                if (member.phone != null)
                  Text(
                    '+${member.phone!}',
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.cairo(11, color: AppColors.hint),
                  ),
              ],
            ),
          ),
          if (onActive != null)
            SizedBox(
              width: 44,
              height: 24,
              child: FittedBox(
                child: CupertinoSwitch(
                  value: member.isActive,
                  activeTrackColor: AppColors.primary,
                  onChanged: onActive,
                ),
              ),
            ),
          if (onEdit != null) ...[
            const SizedBox(width: 6),
            Pressable(
              onTap: onEdit!,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(LucideIcons.pencil, size: 18, color: AppColors.ink),
              ),
            ),
          ],
          if (onRemove != null) ...[
            const SizedBox(width: 6),
            Pressable(
              onTap: onRemove!,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.userMinus,
                  size: 18,
                  color: AppColors.redDeep,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
