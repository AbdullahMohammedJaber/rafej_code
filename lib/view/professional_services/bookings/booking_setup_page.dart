import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/bookings/booking_settings_page.dart';
import 'package:rafeg/view/professional_services/employees/service_providers_page.dart';
import 'package:rafeg/view/professional_services/services/services_page.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// "Booking setup" (guide section 11): the four steps in order, each opening
/// its screen, and when a service shows for booking. Not in Figma.
///
/// A step the user has no permission for is shown locked. Steps waiting on
/// lists the app can't read yet say so.
class BookingSetupPage extends StatelessWidget {
  const BookingSetupPage({super.key});

  /// Shown in the menu to whoever can do at least one step.
  static bool isAllowed() =>
      HelperAuth.can(BusinessPermission.editProfile) ||
      HelperAuth.can(BusinessPermission.manageCatalog) ||
      HelperAuth.can(BusinessPermission.manageBookings);

  @override
  Widget build(BuildContext context) {
    final catalog = HelperAuth.can(BusinessPermission.manageCatalog);
    final steps = [
      _Step(
        icon: LucideIcons.calendarCog,
        key: 'settings',
        enabled: HelperAuth.can(BusinessPermission.editProfile),
        onTap: () => To(context, const BookingSettingsPage()),
      ),
      // A service's settings open right after creating it; existing services
      // are reached from the services page once its list is real.
      _Step(
        icon: LucideIcons.briefcase,
        key: 'services',
        enabled: catalog,
        onTap: () => To(context, const ServicesPage()),
      ),
      _Step(
        icon: LucideIcons.userPlus,
        key: 'providers',
        enabled: catalog,
        // The list: add a provider, then their hours in each branch.
        onTap: () => To(context, const ServiceProvidersPage()),
      ),
      // Time off is per provider, from the same list (ManageBookings).
      _Step(
        icon: LucideIcons.calendarOff,
        key: 'time_off',
        enabled: HelperAuth.can(BusinessPermission.manageBookings),
        onTap: () => To(context, const ServiceProvidersPage()),
      ),
    ];

    return DashPage(
      title: 'provider.booking_setup.title'.tr(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          15,
          15,
          15,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          DashNotice(
            'provider.booking_setup.visibility'.tr(),
            icon: LucideIcons.eye,
          ),
          const SizedBox(height: 16),
          for (final (index, step) in steps.indexed) ...[
            FadeSlideIn.staggered(
              index: index,
              offsetY: 16,
              child: _StepCard(number: index + 1, step: step),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _Step {
  final IconData icon;
  final String key;
  final bool enabled;
  final VoidCallback onTap;

  const _Step({
    required this.icon,
    required this.key,
    required this.enabled,
    required this.onTap,
  });
}

class _StepCard extends StatelessWidget {
  final int number;
  final _Step step;

  const _StepCard({required this.number, required this.step});

  @override
  Widget build(BuildContext context) {
    final color = step.enabled ? AppColors.primary : AppColors.hint;
    final prefix = 'provider.booking_setup.steps.${step.key}';
    return Pressable(
      onTap:
          step.enabled
              ? step.onTap
              : () => showMessage(
                'provider.booking_setup.no_permission'.tr(),
                value: false,
              ),
      pressedScale: 0.98,
      child: DashCard(
        padding: const EdgeInsets.all(14),
        radius: 15,
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Text(
                '$number',
                style: AppTextStyles.cairo(
                  13,
                  weight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(step.icon, size: 16, color: color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$prefix.title'.tr(),
                          style: AppTextStyles.cairo(
                            14,
                            weight: FontWeight.w700,
                            color:
                                step.enabled ? AppColors.ink : AppColors.hint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$prefix.body'.tr(),
                    style: AppTextStyles.cairo(
                      11,
                      weight: FontWeight.w600,
                      color: AppColors.muted,
                      lineHeight: 18,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            step.enabled
                ? const ForwardChevron(size: 14.72)
                : const Icon(LucideIcons.lock, size: 16, color: AppColors.hint),
          ],
        ),
      ),
    );
  }
}
