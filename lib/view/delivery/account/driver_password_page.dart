import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/auth_cubit.dart';
import 'package:rafeg/managment/auth/auth_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// The driver's password change (Figma `2469:752`, `auth/change-password`).
///
/// [forced]: the first login (`mustChangePassword`): the temporary password
/// from the delivery company must be changed before anything else; the only
/// way out is signing out. Otherwise it's the account's "Password" item.
/// The new password needs at least 8 characters (Swagger: `newPassword`
/// minLength 8), must differ from the current one and match the confirmation.
class DriverPasswordPage extends StatelessWidget {
  final bool forced;

  /// The password just typed on the login screen (forced flow).
  final String? currentPassword;

  const DriverPasswordPage({
    super.key,
    this.forced = false,
    this.currentPassword,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: _View(forced: forced, currentPassword: currentPassword),
    );
  }
}

class _View extends StatefulWidget {
  final bool forced;
  final String? currentPassword;

  const _View({required this.forced, this.currentPassword});

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  static const _minLength = 8;

  late final _current = TextEditingController(text: widget.currentPassword);
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final controller in [_current, _password, _confirm]) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _longEnough => _password.text.length >= _minLength;

  bool get _differs =>
      _password.text.isNotEmpty && _password.text != _current.text;

  bool get _matches =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  bool get _valid =>
      _current.text.isNotEmpty && _longEnough && _differs && _matches;

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_valid) return;
    context.read<AuthCubit>().changePassword(
      ChangePasswordRequest(
        currentPassword: _current.text,
        newPassword: _password.text,
      ),
    );
  }

  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
    } else if (state.status == AuthStatus.success) {
      // The refresh after a change was refused: the login page is open.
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
      child: BlocConsumer<AuthCubit, AuthState>(
        listener: _onState,
        builder: (context, state) {
          return Scaffold(
            backgroundColor: AppColors.surface,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  DashHeader(
                    title: 'driver.password.title'.tr(),
                    showBack: !widget.forced,
                  ),
                  Expanded(child: _form()),
                  _BottomAction(
                    loading: state.isLoading(AuthAction.changePassword),
                    enabled: _valid,
                    onTap: _submit,
                    onLogout: widget.forced ? _logout : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _form() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 22, 15, 24),
      children: [
        StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            if (widget.forced) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.info,
                      size: 15,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'driver.password.notice'.tr(),
                        style: AppTextStyles.cairo(
                          10.5,
                          color: const Color(0xFF92400E),
                          lineHeight: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            _PasswordField(
              label:
                  (widget.forced
                          ? 'driver.password.current_temporary'
                          : 'auth.change_password.current_password')
                      .tr(),
              controller: _current,
              hint: '••••••••',
            ),
            const SizedBox(height: 14),
            _PasswordField(
              label: 'auth.change_password.new_password'.tr(),
              controller: _password,
              hint: '••••••••',
            ),
            const SizedBox(height: 14),
            _PasswordField(
              label: 'auth.change_password.confirm_password'.tr(),
              controller: _confirm,
              hint: 'driver.password.confirm_hint'.tr(),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 14),
            _Rule(
              'driver.password.rule_length'.tr(args: ['$_minLength']),
              _longEnough,
            ),
            const SizedBox(height: 6),
            _Rule('driver.password.rule_differs'.tr(), _differs),
            const SizedBox(height: 6),
            _Rule('driver.password.rule_match'.tr(), _matches),
          ],
        ),
      ],
    );
  }
}

class _PasswordField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  const _PasswordField({
    required this.label,
    required this.hint,
    required this.controller,
    this.onSubmitted,
  });

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  final _focus = FocusNode();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final accent = focused ? AppColors.primary : AppColors.hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: AppTextStyles.cairo(
            10.5,
            weight: FontWeight.w600,
            lineHeight: 20,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: AppMotion.medium,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: focused ? AppColors.primary : AppColors.fieldBorder,
              width: focused ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.lock, size: 15, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: _obscure,
                  onSubmitted: widget.onSubmitted,
                  style: AppTextStyles.cairo(13),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.cairo(10.5, color: AppColors.hint),
                  ),
                ),
              ),
              Pressable(
                onTap: () => setState(() => _obscure = !_obscure),
                child: Icon(
                  _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                  size: 15,
                  color: AppColors.hint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  final String text;
  final bool ok;

  const _Rule(this.text, this.ok);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AnimatedContainer(
          duration: AppMotion.medium,
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: ok ? AppColors.primaryLight : AppColors.fieldBorder,
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons.check, size: 9, color: AppColors.white),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: AppTextStyles.cairo(
            10,
            color: ok ? AppColors.primary : AppColors.muted,
            lineHeight: 19,
          ),
        ),
      ],
    );
  }
}

class _BottomAction extends StatelessWidget {
  final bool loading;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onLogout;

  const _BottomAction({
    required this.loading,
    required this.enabled,
    required this.onTap,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        15,
        13,
        15,
        13 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.fieldBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Opacity(
            opacity: enabled || loading ? 1 : 0.5,
            child: GradientButton(
              label: 'driver.password.submit'.tr(),
              loading: loading,
              onTap: enabled ? onTap : null,
              height: 46,
              radius: 12,
            ),
          ),
          if (onLogout != null)
            TextButton(
              onPressed: onLogout,
              child: Text(
                'dashboard.more.logout'.tr(),
                style: AppTextStyles.cairo(
                  11.04,
                  weight: FontWeight.w700,
                  color: AppColors.secondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
