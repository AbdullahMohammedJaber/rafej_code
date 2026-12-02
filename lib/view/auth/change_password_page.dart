import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/auth_cubit.dart';
import 'package:rafeg/managment/auth/auth_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

/// `auth/change-password`. Not in Figma; follows the auth screens' style.
///
/// [forced]: the first login of an employee or a driver
/// (`mustChangePassword`). The screen can't be left except by signing out,
/// and goes on to the user's interface once the password is changed.
/// Otherwise it's opened from the settings and pops when done.
///
/// [currentPassword]: the password just typed on the login screen, so the
/// forced flow doesn't ask for it again. Null → the field is shown.
class ChangePasswordPage extends StatelessWidget {
  final bool forced;
  final String? currentPassword;

  const ChangePasswordPage({
    super.key,
    this.forced = false,
    this.currentPassword,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: _ChangePasswordView(
        forced: forced,
        currentPassword: currentPassword,
      ),
    );
  }
}

class _ChangePasswordView extends StatefulWidget {
  final bool forced;
  final String? currentPassword;

  const _ChangePasswordView({required this.forced, this.currentPassword});

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  late final _current = TextEditingController(text: widget.currentPassword);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  bool get _askCurrent => widget.currentPassword == null;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().changePassword(
      ChangePasswordRequest(
        currentPassword: _current.text,
        newPassword: _password.text,
      ),
    );
  }

  String? _required(String? value, String key) =>
      (value ?? '').isEmpty ? key.tr() : null;

  String? _validateConfirm(String? value) {
    if ((value ?? '').isEmpty) return 'auth.validation.confirm_password'.tr();
    if (value != _password.text) {
      return 'auth.validation.password_mismatch'.tr();
    }
    return null;
  }

  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
    } else if (state.status == AuthStatus.success) {
      // The refresh that follows a change was refused: the session ended
      // and the login page is already open.
      if (!HelperAuth.isLoggedIn) return;
      showMessage(
        state.message.isNotEmpty
            ? state.message
            : 'auth.change_password.done'.tr(),
        value: true,
      );
      if (widget.forced) {
        toRemoveAll(SessionRouter.home());
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  Future<void> _logout() async {
    await UserCaseState().authUseCase.logout();
    toRemoveAll(const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forced,
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColors.surface,
            child: BlocConsumer<AuthCubit, AuthState>(
              listener: _onState,
              builder: (context, state) {
                return CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              const AuthHeader(height: 180),
                              // Forced mode can only be left by signing out.
                              if (!widget.forced)
                                PositionedDirectional(
                                  top: 12,
                                  end: 12,
                                  child: const _BackButton(),
                                ),
                            ],
                          ),
                          Expanded(child: _card(state)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(AuthState state) {
    final eye = Pressable(
      onTap: () => setState(() => _obscure = !_obscure),
      child: AnimatedToggleIcon(
        value: _obscure,
        on: SvgPicture.asset(AppAssets.eye, width: 14.72, height: 14.72),
        off: SvgPicture.asset(
          AppAssets.eye,
          width: 14.72,
          height: 14.72,
          colorFilter: const ColorFilter.mode(
            AppColors.primary,
            BlendMode.srcIn,
          ),
        ),
      ),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        17.4,
        21.08,
        17.4,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.fieldBorder),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          offsetY: 16,
          children: [
            Text(
              'auth.change_password.title'.tr(),
              style: AppTextStyles.cairo(
                16.65,
                weight: FontWeight.w800,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              (widget.forced
                      ? 'auth.change_password.subtitle_forced'
                      : 'auth.change_password.subtitle')
                  .tr(),
              style: AppTextStyles.cairo(
                12.8,
                color: AppColors.muted,
                lineHeight: 19.2,
              ),
            ),
            const SizedBox(height: 22.08),
            if (_askCurrent) ...[
              AuthTextField(
                label: 'auth.change_password.current_password'.tr(),
                icon: AppAssets.lock,
                hint: '••••••••',
                controller: _current,
                obscureText: _obscure,
                validator:
                    (v) => _required(v, 'auth.validation.current_password'),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14.72),
            ],
            AuthTextField(
              label: 'auth.change_password.new_password'.tr(),
              icon: AppAssets.lock,
              hint: '••••••••',
              controller: _password,
              obscureText: _obscure,
              validator: (v) => _required(v, 'auth.validation.password'),
              textInputAction: TextInputAction.next,
              trailing: eye,
            ),
            const SizedBox(height: 14.72),
            AuthTextField(
              label: 'auth.change_password.confirm_password'.tr(),
              icon: AppAssets.lock,
              hint: '••••••••',
              controller: _confirm,
              obscureText: _obscure,
              validator: _validateConfirm,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 22.08),
            GradientButton(
              label: 'auth.change_password.submit'.tr(),
              loading: state.isLoading(AuthAction.changePassword),
              onTap: _submit,
            ),
            if (widget.forced) ...[
              const SizedBox(height: 15),
              Center(
                child: Pressable(
                  onTap: _logout,
                  child: Text(
                    'dashboard.more.logout'.tr(),
                    style: AppTextStyles.cairo(
                      11.04,
                      weight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Back button over the green header: at the end (left in Arabic), pointing
/// out of the screen, like the dashboard header's.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.of(context).maybePop(),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.18),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white.withValues(alpha: 0.3)),
        ),
        child: Icon(
          Directionality.of(context) == TextDirection.rtl
              ? LucideIcons.chevronLeft
              : LucideIcons.chevronRight,
          size: 18,
          color: AppColors.white,
        ),
      ),
    );
  }
}
