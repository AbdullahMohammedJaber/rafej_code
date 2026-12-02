import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/managment/auth/auth_cubit.dart';
import 'package:rafeg/managment/auth/auth_state.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

/// Last step of "forgot password": the new password is sent together with
/// the WhatsApp [code] to `auth/reset-password`, which checks the code.
/// Not in Figma; it follows the forgot-password screen's style.
class ResetPasswordPage extends StatelessWidget {
  final String phoneNumber;
  final String code;

  const ResetPasswordPage({
    super.key,
    required this.phoneNumber,
    required this.code,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: _ResetPasswordView(phoneNumber: phoneNumber, code: code),
    );
  }
}

class _ResetPasswordView extends StatefulWidget {
  final String phoneNumber;
  final String code;

  const _ResetPasswordView({required this.phoneNumber, required this.code});

  @override
  State<_ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<_ResetPasswordView> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// The backend only requires a non-empty password (`minLength: 1`).
  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().resetPassword(
      ResetPasswordRequest(
        phoneNumber: widget.phoneNumber,
        code: widget.code,
        newPassword: _password.text,
      ),
    );
  }

  String? _validatePassword(String? value) =>
      (value ?? '').isEmpty ? 'auth.validation.password'.tr() : null;

  /// Re-checked whenever either password changes (the form rebuilds).
  String? _validateConfirm(String? value) {
    if ((value ?? '').isEmpty) return 'auth.validation.confirm_password'.tr();
    if (value != _password.text) {
      return 'auth.validation.password_mismatch'.tr();
    }
    return null;
  }

  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      // E.g. a wrong or expired code: the user goes back to re-enter it.
      showMessage(state.message, value: false);
    } else if (state.status == AuthStatus.success) {
      showMessage(
        state.message.isNotEmpty ? state.message : 'auth.reset.done'.tr(),
        value: true,
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                        const AuthHeader(height: 180),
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
              'auth.reset.title'.tr(),
              style: AppTextStyles.cairo(
                16.65,
                weight: FontWeight.w800,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'auth.reset.subtitle'.tr(),
              style: AppTextStyles.cairo(
                12.8,
                color: AppColors.muted,
                lineHeight: 19.2,
              ),
            ),
            const SizedBox(height: 22.08),
            AuthTextField(
              label: 'auth.reset.new_password'.tr(),
              icon: AppAssets.lock,
              hint: '••••••••',
              controller: _password,
              obscureText: _obscure,
              validator: _validatePassword,
              textInputAction: TextInputAction.next,
              trailing: eye,
            ),
            const SizedBox(height: 14.72),
            AuthTextField(
              label: 'auth.reset.confirm_password'.tr(),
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
              label: 'auth.reset.submit'.tr(),
              loading: state.isLoading(AuthAction.resetPassword),
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
