import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/login_page.dart';

/// Shown to a member of a `Suspended` business (decided by Eng. Ola): "your
/// business is suspended" and signing out only. Not in Figma.
class BusinessSuspendedPage extends StatelessWidget {
  const BusinessSuspendedPage({super.key});

  Future<void> _logout() async {
    await UserCaseState().authUseCase.logout();
    toRemoveAll(const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: StaggeredColumn(
              mainAxisAlignment: MainAxisAlignment.center,
              offsetY: 16,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.redDeep.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.ban,
                      size: 32,
                      color: AppColors.redDeep,
                    ),
                  ),
                ),
                const SizedBox(height: 18.4),
                Text(
                  'auth.suspended.title'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(18.4, weight: FontWeight.w800),
                ),
                const SizedBox(height: 7.36),
                Text(
                  'auth.suspended.body'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(
                    12.88,
                    color: AppColors.muted,
                    lineHeight: 20.24,
                  ),
                ),
                const SizedBox(height: 29.44),
                GradientButton(
                  label: 'dashboard.more.logout'.tr(),
                  onTap: _logout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
