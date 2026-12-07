import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/professional_services/bookings/bookings_page.dart';
import 'package:rafeg/view/professional_services/home/home_page.dart';
import 'package:rafeg/view/professional_services/profile/profile_page.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/reports/reports_page.dart';
import 'package:rafeg/view/professional_services/subscription/plans_page.dart';

enum ProfessionalServicesTab {
  home(LucideIcons.house),
  bookings(LucideIcons.calendar, BusinessPermission.manageBookings),
  reports(LucideIcons.chartNoAxesColumn, BusinessPermission.viewReports),
  profile(LucideIcons.user);

  final IconData icon;

  /// Needed to see the tab (`auth/me` permissions); null: always shown.
  final String? permission;

  const ProfessionalServicesTab(this.icon, [this.permission]);

  bool get allowed => permission == null || HelperAuth.can(permission!);

  static List<ProfessionalServicesTab> get visible =>
      values.where((tab) => tab.allowed).toList();
}

/// Entry point of professional-services providers (the design's خدمات
/// مهنية column): four tabs — home, bookings, reports and profile — and its
/// services in the profile menu. The service provider has no orders, only
/// bookings (Eng. Ola).
///
/// On open it loads `business/limits`: an owner (`ManageSubscription`) whose
/// business has no active subscription (`hasActiveSubscription: false`, e.g.
/// right after approval) is sent to the plans at once, since nothing can be
/// added without one (Eng. Ola).
class ProfessionalServicesShell extends StatefulWidget {
  const ProfessionalServicesShell({super.key});

  @override
  State<ProfessionalServicesShell> createState() =>
      _ProfessionalServicesShellState();
}

class _ProfessionalServicesShellState extends State<ProfessionalServicesShell> {
  ProfessionalServicesTab _tab = ProfessionalServicesTab.home;

  @override
  void initState() {
    super.initState();
    // Another account's state must never show here.
    SubscriptionStatus.clear();
    _checkSubscription();
    // Registers the device for push and opens a push tapped at launch.
    PushNotifications.attachHome();
  }

  @override
  void dispose() {
    PushNotifications.detachHome();
    super.dispose();
  }

  Future<void> _checkSubscription() async {
    await SubscriptionStatus.refresh();
    if (!mounted ||
        !SubscriptionStatus.missing ||
        !HelperAuth.can(BusinessPermission.manageSubscription)) {
      return;
    }
    await To(context, const PlansPage(required: true));
    SubscriptionStatus.refresh();
  }

  /// A tab without its permission isn't shown and can't be opened.
  void _open(ProfessionalServicesTab tab) {
    if (tab.allowed) setState(() => _tab = tab);
  }

  Widget _page(ProfessionalServicesTab tab) => switch (tab) {
    ProfessionalServicesTab.home => HomePage(onOpenTab: _open),
    ProfessionalServicesTab.reports => const ReportsPage(),
    ProfessionalServicesTab.bookings => const BookingsPage(),
    ProfessionalServicesTab.profile => const ProfilePage(),
  };

  @override
  Widget build(BuildContext context) {
    final tabs = ProfessionalServicesTab.visible;
    // Permissions are reloaded with `me`; a tab that lost its permission
    // falls back to home.
    if (!tabs.contains(_tab)) _tab = ProfessionalServicesTab.home;

    return PopScope(
      // Back from another tab returns home before leaving the app.
      canPop: _tab == ProfessionalServicesTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(ProfessionalServicesTab.home);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: FadeIndexedStack(
          index: tabs.indexOf(_tab),
          children: [for (final tab in tabs) _page(tab)],
        ),
        bottomNavigationBar: _BottomNav(
          tabs: tabs,
          current: _tab,
          onTap: _open,
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final List<ProfessionalServicesTab> tabs;
  final ProfessionalServicesTab current;
  final ValueChanged<ProfessionalServicesTab> onTap;

  const _BottomNav({
    required this.tabs,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.97),
        border: const Border(
          top: BorderSide(color: AppColors.fieldBorder, width: 0.92),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
          child: Row(
            // Fewer tabs (missing permissions) spread evenly.
            mainAxisAlignment:
                tabs.length < ProfessionalServicesTab.values.length
                    ? MainAxisAlignment.spaceAround
                    : MainAxisAlignment.spaceBetween,
            children: [
              for (final tab in tabs)
                _NavItem(
                  tab: tab,
                  selected: tab == current,
                  onTap: () => onTap(tab),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final ProfessionalServicesTab tab;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.hint;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMotion.medium,
              curve: AppMotion.enter,
              width: 29.44,
              height: 29.44,
              decoration: BoxDecoration(
                color:
                    selected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
                child: Icon(tab.icon, size: 16.56, color: color),
              ),
            ),
            const SizedBox(height: 1.84),
            // One line: a long label (e.g. in English) shrinks to fit.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'dashboard.tabs.${tab.name}'.tr(),
                maxLines: 1,
                style: AppTextStyles.cairo(
                  8.28,
                  weight: FontWeight.w600,
                  color: color,
                  lineHeight: 12.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
