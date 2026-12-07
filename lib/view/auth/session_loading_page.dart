import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/auth/session_router.dart';

/// App open with a saved session: loads `auth/me` (role, business status,
/// permissions) before picking the screen. `me` is required: on any
/// failure (no internet, timeout, server error) the session is cleared and
/// the user goes back to the login page (user's decision).
class SessionLoadingPage extends StatefulWidget {
  const SessionLoadingPage({super.key});

  @override
  State<SessionLoadingPage> createState() => _SessionLoadingPageState();
}

class _SessionLoadingPageState extends State<SessionLoadingPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await UserCaseState().authUseCase.me();
    // A refused refresh already sent the user to the login page.
    if (!mounted || !HelperAuth.isLoggedIn) return;
    if (result.isSuccess && HelperAuth.me != null) {
      toRemoveAll(SessionRouter.resume());
      return;
    }
    await HelperAuth.logout();
    if (!mounted) return;
    toRemoveAll(const LoginPage());
    final message =
        result.isNoInternet
            ? 'general.no_internet'.tr()
            : (result.messageAsString.isNotEmpty
                ? result.messageAsString
                : 'general.error'.tr());
    showMessage(message, value: false);
  }

  @override
  Widget build(BuildContext context) {
    // The logo floats over the loader while `me` loads.
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: FadeSlideIn(
          offsetY: 0,
          beginScale: 0.85,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingMotion(
                child: Image.asset(AppAssets.logo, width: 110, height: 110),
              ),
              const SizedBox(height: 28),
              const AppLoader.inline(),
            ],
          ),
        ),
      ),
    );
  }
}
