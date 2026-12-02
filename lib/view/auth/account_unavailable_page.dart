import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/auth/login_page.dart';

/// Shown to a signed-in account whose interface isn't in the app: the
/// driver (screens not built yet) or, with [webOnly], any account that is
/// neither a driver nor a service provider (admin, restaurant, store,
/// delivery company, advertiser, customer). Guide section 2: "this app is
/// for drivers and service providers only, use the web dashboard", then sign
/// out. The only way out is signing out.
class AccountUnavailablePage extends StatelessWidget {
  final bool webOnly;

  const AccountUnavailablePage({super.key, this.webOnly = false});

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
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      webOnly ? LucideIcons.monitor : LucideIcons.construction,
                      size: 32,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 18.4),
                Text(
                  (webOnly
                          ? 'auth.unavailable.web_title'
                          : 'auth.unavailable.title')
                      .tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(18.4, weight: FontWeight.w800),
                ),
                const SizedBox(height: 7.36),
                Text(
                  (webOnly
                          ? 'auth.unavailable.web_body'
                          : 'auth.unavailable.body')
                      .tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(
                    12.88,
                    color: AppColors.muted,
                    lineHeight: 20.24,
                  ),
                ),
                const SizedBox(height: 29.44),
                Center(
                  child: Pressable(
                    onTap: _logout,
                    child: Text(
                      'dashboard.more.logout'.tr(),
                      style: AppTextStyles.cairo(
                        12.88,
                        weight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
