import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/bookings/booking_setup_page.dart';
import 'package:rafeg/view/professional_services/branches/branches_page.dart';
import 'package:rafeg/view/professional_services/offers/offers_page.dart';
import 'package:rafeg/view/professional_services/notifications/notification_settings_page.dart';
import 'package:rafeg/view/professional_services/services/services_page.dart';
import 'package:rafeg/view/professional_services/employees/employees_page.dart';
import 'package:rafeg/view/professional_services/settings/support_page.dart';
import 'package:rafeg/view/professional_services/subscription/subscription_page.dart';
import 'package:rafeg/view/professional_services/settings/terms_page.dart';
import 'package:rafeg/view/shared/widgets/business_logo.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/auth/change_password_page.dart';
import 'package:rafeg/view/professional_services/employees/service_providers_page.dart';
import 'package:rafeg/view/professional_services/profile/business_profile_page.dart';
import 'package:rafeg/view/professional_services/complaints/complaints_page.dart';
import 'package:rafeg/view/professional_services/ads/ads_page.dart';
import 'package:rafeg/view/auth/login_page.dart';

/// An entry of the profile menus. [page] is null while the screen isn't
/// built yet (the entry then says it's coming soon). With a [permission]
/// (`auth/me`) the entry is hidden from users who don't have it.
class _MenuItem {
  final IconData icon;
  final String labelKey;
  final Widget? page;
  final String? permission;

  /// For an entry open to any of several permissions (instead of one).
  final bool Function()? check;

  const _MenuItem(
    this.icon,
    this.labelKey, [
    this.page,
    this.permission,
    this.check,
  ]);

  bool get allowed =>
      check != null
          ? check!()
          : permission == null || HelperAuth.can(permission!);
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  static const _account = [
    _MenuItem(
      LucideIcons.store,
      'provider.business_profile.title',
      BusinessProfilePage(),
    ),
    _MenuItem(
      LucideIcons.briefcase,
      'provider.services.title',
      ServicesPage(),
      BusinessPermission.manageCatalog,
    ),
    _MenuItem(
      LucideIcons.userRound,
      'provider.service_providers.title',
      ServiceProvidersPage(),
      null,
      ServiceProvidersPage.isAllowed,
    ),
    _MenuItem(
      LucideIcons.users,
      'dashboard.more.employees',
      EmployeesPage(),
      BusinessPermission.manageStaff,
    ),
    _MenuItem(
      LucideIcons.network,
      'dashboard.more.branches',
      BranchesPage(),
      BusinessPermission.manageBranches,
    ),
    _MenuItem(
      LucideIcons.badgePercent,
      'provider.offers.title',
      OffersPage(),
      BusinessPermission.manageOffers,
    ),
    _MenuItem(
      LucideIcons.megaphone,
      'provider.ads.title',
      AdsPage(),
      BusinessPermission.manageAds,
    ),
    _MenuItem(
      LucideIcons.messageSquareWarning,
      'provider.complaints.title',
      ComplaintsPage(),
    ),
    _MenuItem(
      LucideIcons.crown,
      'subscription.title',
      SubscriptionPage(),
      BusinessPermission.manageSubscription,
    ),
  ];

  static const _settings = [
    // Guide section 11: the four setup steps (booking settings EditProfile,
    // services and providers ManageCatalog).
    _MenuItem(
      LucideIcons.calendarCog,
      'provider.booking_setup.title',
      BookingSetupPage(),
      null,
      BookingSetupPage.isAllowed,
    ),
    _MenuItem(
      LucideIcons.bell,
      'dashboard.more.notification_settings',
      NotificationSettingsPage(),
    ),
    _MenuItem(
      LucideIcons.lock,
      'dashboard.more.password',
      ChangePasswordPage(),
    ),
    _MenuItem(LucideIcons.fileText, 'dashboard.more.terms', TermsPage()),
    _MenuItem(LucideIcons.headphones, 'dashboard.more.support', SupportPage()),
  ];

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.white,
            title: Text(
              'dashboard.more.logout'.tr(),
              style: AppTextStyles.cairo(16, weight: FontWeight.w700),
            ),
            content: Text(
              'dashboard.more.logout_confirm'.tr(),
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
                  'dashboard.more.logout'.tr(),
                  style: AppTextStyles.cairo(
                    13.2,
                    weight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    // Revokes the refresh token on the backend, then clears the session.
    await UserCaseState().authUseCase.logout();
    toRemoveAll(const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'dashboard.more.title'.tr(),
      showBack: false,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14.72, 14.72, 14.72, 24),
        children: [
          StaggeredColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            offsetY: 16,
            children: [
              _ProfileCard(roleTitle: 'auth.role.provider.title'.tr()),
              const SizedBox(height: 14.72),
              SectionLabel('dashboard.more.account'.tr()),
              _MenuCard(items: _account),
              const SizedBox(height: 14.72),
              SectionLabel('dashboard.more.settings'.tr()),
              _MenuCard(items: _settings),
              const SizedBox(height: 14.72),
              Pressable(
                onTap: () => _logout(context),
                pressedScale: 0.98,
                child: Container(
                  height: 44.16,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.redDeep.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14.72),
                    border: Border.all(
                      color: AppColors.redDeep.withValues(alpha: 0.25),
                      width: 1.84,
                    ),
                  ),
                  child: Text(
                    'dashboard.more.logout'.tr(),
                    style: AppTextStyles.cairo(
                      12.88,
                      weight: FontWeight.w700,
                      color: AppColors.redDeep,
                      lineHeight: 18.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final String roleTitle;

  const _ProfileCard({required this.roleTitle});

  @override
  Widget build(BuildContext context) {
    return DashCard(
      highlighted: true,
      // The business profile (any member; editing needs EditProfile).
      onTap: () => To(context, const BusinessProfilePage()),
      padding: const EdgeInsets.all(14.72),
      child: Row(
        children: [
          // Logo and name from `auth/me`.
          const BusinessLogo(size: 58.88, iconSize: 25.76),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  BusinessLogo.name(context),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cairo(
                    16.56,
                    weight: FontWeight.w900,
                    lineHeight: 25.8,
                  ),
                ),
                Text(
                  roleTitle,
                  style: AppTextStyles.cairo(
                    12.88,
                    color: AppColors.muted,
                    lineHeight: 18.4,
                  ),
                ),
              ],
            ),
          ),
          const ForwardChevron(size: 14.72),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<_MenuItem> items;

  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final visible = items.where((item) => item.allowed).toList();
    return DashCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) Container(height: 0.92, color: AppColors.neutralFill),
            _row(context, visible[i]),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, _MenuItem item) {
    return InkWell(
      onTap: () {
        if (item.page != null) {
          To(context, item.page!);
        } else {
          showMessage('general.coming_soon'.tr(), value: true);
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(11.04),
        child: Row(
          children: [
            Container(
              width: 29.44,
              height: 29.44,
              decoration: const BoxDecoration(
                color: AppColors.neutralFill,
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, size: 12.88, color: AppColors.ink),
            ),
            const SizedBox(width: 11.04),
            Expanded(
              child: Text(
                item.labelKey.tr(),
                style: AppTextStyles.cairo(
                  12.88,
                  weight: FontWeight.w600,
                  lineHeight: 18.4,
                ),
              ),
            ),
            const ForwardChevron(size: 14.72),
          ],
        ),
      ),
    );
  }
}
