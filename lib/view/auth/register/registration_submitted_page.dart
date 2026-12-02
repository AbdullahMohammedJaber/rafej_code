import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/registration/registration_info.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/auth/register/resubmit_registration_page.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';

/// The owner's request status (guide section 9), shown while the business
/// is `PendingReview` or `Rejected`.
/// - Pending: "under review"; approval arrives as the `BusinessApproved`
///   notification; "Refresh status" reloads `auth/me`.
/// - Rejected (Eng. Ola): the rejection reason from
///   `GET business/registration` and "Edit and resubmit"
///   ([ResubmitRegistrationPage], `PUT business/registration`), after which
///   the status returns to `PendingReview`.
/// A `Suspended` business goes to `BusinessSuspendedPage` (via
/// `SessionRouter.home()`).
class RegistrationSubmittedPage extends StatefulWidget {
  const RegistrationSubmittedPage({super.key});

  @override
  State<RegistrationSubmittedPage> createState() =>
      _RegistrationSubmittedPageState();
}

class _RegistrationSubmittedPageState extends State<RegistrationSubmittedPage> {
  bool _refreshing = false;

  /// From `GET business/registration` (null until loaded or if it failed).
  RegistrationInfo? _info;

  bool get _rejected =>
      _info?.isRejected ?? HelperAuth.me?.business?.isRejected ?? false;

  @override
  void initState() {
    super.initState();
    _loadRegistration();
    // So the `BusinessApproved` / `BusinessRejected` push reaches the owner;
    // with the app open it reloads the session and leaves this page
    // (`NotificationRouter.onReceived`).
    PushNotifications.register();
  }

  Future<void> _loadRegistration() async {
    final result = await UserCaseState().registrationUseCase.myRegistration();
    final data = JsonRead.object({'data': result.data});
    if (!mounted || !result.isSuccess || data == null) return;
    setState(() => _info = RegistrationInfo.fromJson(data));
  }

  Future<void> _logout() async {
    await UserCaseState().authUseCase.logout();
    toRemoveAll(const LoginPage());
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    final result = await UserCaseState().authUseCase.me();
    await _loadRegistration();
    if (!mounted) return;
    setState(() => _refreshing = false);

    if (result.isNoInternet) {
      showMessage('general.no_internet'.tr(), value: false);
      return;
    }
    final status = result.data?.business?.status;
    if (!result.isSuccess || status == null) {
      showMessage(
        result.messageAsString.isNotEmpty
            ? result.messageAsString
            : 'general.error'.tr(),
        value: false,
      );
      return;
    }
    switch (status) {
      case 'Approved' || 'Suspended':
        // Picks the interface (and its permissions) from the fresh `me`.
        toRemoveAll(SessionRouter.home());
      case 'PendingReview' || 'Rejected':
        AppToast.info('auth.register.status.$status'.tr());
      default:
        final key = 'auth.register.status.$status';
        AppToast.warning(key.tr() == key ? status : key.tr());
    }
  }

  Future<void> _edit() async {
    final sent = await To(context, ResubmitRegistrationPage(initial: _info));
    if (sent == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final rejected = _rejected;
    final color = rejected ? AppColors.redDeep : AppColors.secondary;
    final reason = _info?.rejectionReason;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: StaggeredColumn(
              key: ValueKey(rejected),
              mainAxisAlignment: MainAxisAlignment.center,
              offsetY: 16,
              children: [
                Center(
                  child: FloatingMotion(
                    distance: 4,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        rejected ? LucideIcons.fileX : LucideIcons.hourglass,
                        size: 32,
                        color: color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18.4),
                Text(
                  (rejected
                          ? 'auth.register.rejected_title'
                          : 'auth.register.submitted_title')
                      .tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(18.4, weight: FontWeight.w800),
                ),
                const SizedBox(height: 7.36),
                Text(
                  (rejected
                          ? 'auth.register.rejected_body'
                          : 'auth.register.submitted_body')
                      .tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(
                    12.88,
                    color: AppColors.muted,
                    lineHeight: 20.24,
                  ),
                ),
                if (rejected && reason != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.redDeep.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.redDeep.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'auth.register.resubmit.reason'.tr(),
                          style: AppTextStyles.cairo(
                            11,
                            weight: FontWeight.w700,
                            color: AppColors.redDeep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reason,
                          style: AppTextStyles.cairo(13, lineHeight: 20),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 29.44),
                if (rejected) ...[
                  GradientButton(
                    label: 'auth.register.resubmit.open'.tr(),
                    onTap: _edit,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Pressable(
                      onTap: _refreshing ? null : _refresh,
                      child: Text(
                        'auth.register.refresh_status'.tr(),
                        style: AppTextStyles.cairo(
                          12.88,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ] else
                  GradientButton(
                    label: 'auth.register.refresh_status'.tr(),
                    loading: _refreshing,
                    onTap: _refreshing ? null : _refresh,
                  ),
                const SizedBox(height: 18.4),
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
