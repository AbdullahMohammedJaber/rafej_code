import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/driver/driver_request.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/managment/driver/driver_location.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/delivery/account/driver_password_page.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// `+965 9876 5432` from `965XXXXXXXX` (or a bare local number).
String _displayPhone(String phone) {
  var digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('965') && digits.length > 8) {
    digits = digits.substring(3);
  }
  final local =
      digits.length == 8
          ? '${digits.substring(0, 4)} ${digits.substring(4)}'
          : digits;
  return '+965 $local';
}

/// The driver's account (Figma `2469:644`, guide section 8): their data
/// (`driver/me`), personal data, change password, language and logout.
///
/// Logout (guide section 7, e): unavailable first, stop the location, then
/// `auth/logout` and clear the tokens.
class DriverAccountPage extends StatelessWidget {
  const DriverAccountPage({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'dashboard.more.logout'.tr(),
      body: 'driver.account.logout_confirm'.tr(),
      action: 'dashboard.more.logout'.tr(),
    );
    if (!confirmed || !context.mounted) return;
    final online = context.read<DriverCubit>().state.isOnline;
    showBoatToast();
    DriverLocation.stop();
    // Best effort: an online driver with no location would stay "online".
    if (online) {
      await UserCaseState().driverUseCase.setStatus(
        const DriverStatusRequest(isOnline: false),
      );
    }
    await UserCaseState().authUseCase.logout();
    closeAllLoading();
    toRemoveAll(const LoginPage());
  }

  void _switchLanguage(BuildContext context) {
    final arabic = context.locale.languageCode == 'ar';
    context.setLocale(Locale(arabic ? 'en' : 'ar'));
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.select<DriverCubit, DriverProfile?>(
      (cubit) => cubit.state.profile,
    );
    final arabic = context.locale.languageCode == 'ar';

    return DashPage(
      title: 'driver.account.title'.tr(),
      showBack: false,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: context.read<DriverCubit>().load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 24),
          children: [
            StaggeredColumn(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              offsetY: 16,
              children: [
                _ProfileCard(profile: profile),
                const SizedBox(height: 10),
                SectionLabel('dashboard.more.settings'.tr()),
                DashCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: LucideIcons.user,
                        label: 'driver.account.personal'.tr(),
                        onTap:
                            () => To(
                              context,
                              BlocProvider.value(
                                value: context.read<DriverCubit>(),
                                child: const DriverInfoPage(),
                              ),
                            ),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: LucideIcons.lock,
                        label: 'driver.password.title'.tr(),
                        onTap: () => To(context, const DriverPasswordPage()),
                      ),
                      const _Divider(),
                      _MenuRow(
                        icon: LucideIcons.globe,
                        label: 'driver.account.language'.tr(),
                        // The current language, as drawn.
                        trailing: arabic ? 'العربية' : 'English',
                        onTap: () => _switchLanguage(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Pressable(
                  onTap: () => _logout(context),
                  pressedScale: 0.98,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Text(
                      'dashboard.more.logout'.tr(),
                      style: AppTextStyles.cairo(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.redDeep,
                        lineHeight: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The cream card: avatar, name, "delivery driver", and the phone, company
/// and vehicle in a white box.
class _ProfileCard extends StatelessWidget {
  final DriverProfile? profile;

  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final name = profile?.name ?? HelperAuth.me?.fullName ?? '';
    final phone = profile?.phone ?? HelperAuth.me?.phoneNumber ?? '';
    final vehicle = [
      profile?.vehicleLabel ?? '',
      profile?.plateNumber ?? '',
    ].where((part) => part.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppGradients.goldDiagonal,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  LucideIcons.user,
                  size: 24,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cairo(
                        15,
                        weight: FontWeight.w700,
                        lineHeight: 28,
                      ),
                    ),
                    Text(
                      'driver.account.role'.tr(),
                      style: AppTextStyles.cairo(
                        10,
                        color: AppColors.muted,
                        lineHeight: 19,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _InfoLine(LucideIcons.phone, _displayPhone(phone), ltr: true),
                const SizedBox(height: 8),
                _InfoLine(LucideIcons.building2, profile?.company ?? ''),
                const SizedBox(height: 8),
                _InfoLine(LucideIcons.truck, vehicle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  /// A phone number reads left to right even in Arabic.
  final bool ltr;

  const _InfoLine(this.icon, this.text, {this.ltr = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.secondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text.isEmpty ? '—' : text,
            textDirection: ltr ? TextDirection.ltr : null,
            textAlign: TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cairo(
              10.5,
              weight: FontWeight.w600,
              lineHeight: 20,
            ),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: AppColors.neutralFill);
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.neutralFill,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 15, color: AppColors.muted),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.cairo(
                  11,
                  weight: FontWeight.w600,
                  lineHeight: 21,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: AppTextStyles.cairo(10, color: AppColors.hint),
              ),
              const SizedBox(width: 6),
            ],
            const ForwardChevron(size: 15),
          ],
        ),
      ),
    );
  }
}

/// "Personal data" (no Figma screen; the app's style): everything
/// `driver/me` says about the driver, read-only. The delivery company edits
/// it from the web.
class DriverInfoPage extends StatelessWidget {
  const DriverInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.select<DriverCubit, DriverProfile?>(
      (cubit) => cubit.state.profile,
    );
    return DashPage(
      title: 'driver.account.personal'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 24),
        children: [
          DashCard(
            padding: const EdgeInsets.all(13),
            child: Column(
              children: [
                DriverInfoRow(
                  icon: LucideIcons.user,
                  color: AppColors.primary,
                  caption: 'driver.account.name'.tr(),
                  value: profile?.name ?? HelperAuth.me?.fullName ?? '',
                ),
                const SizedBox(height: 12),
                DriverInfoRow(
                  icon: LucideIcons.phone,
                  color: AppColors.primary,
                  caption: 'driver.account.phone'.tr(),
                  value: _displayPhone(
                    profile?.phone ?? HelperAuth.me?.phoneNumber ?? '',
                  ),
                ),
                const SizedBox(height: 12),
                DriverInfoRow(
                  icon: LucideIcons.building2,
                  caption: 'driver.home.company'.tr(),
                  value: profile?.company ?? '',
                ),
                const SizedBox(height: 12),
                DriverInfoRow(
                  icon: LucideIcons.truck,
                  caption: 'driver.home.vehicle'.tr(),
                  value: profile?.vehicleLabel ?? '',
                ),
                const SizedBox(height: 12),
                DriverInfoRow(
                  icon: LucideIcons.hash,
                  caption: 'driver.account.plate'.tr(),
                  value: profile?.plateNumber ?? '',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'driver.account.edit_note'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              10,
              color: AppColors.muted,
              lineHeight: 18,
            ),
          ),
        ],
      ),
    );
  }
}
