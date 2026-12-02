import 'package:easy_localization/easy_localization.dart' hide TextDirection;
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
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/forgot_password_page.dart';
import 'package:rafeg/view/auth/register/register_phone_page.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => AuthCubit(), child: const _LoginView());
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  /// The backend signs in by phone number + password only.
  /// Both are only required (`minLength: 1` in Swagger).
  void _login() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    context.read<AuthCubit>().login(
      LoginRequest(
        phoneNumber: ApiFormat.phone(_phone.text),
        password: _password.text,
      ),
    );
  }

  String? _validatePassword(String? value) =>
      (value ?? '').isEmpty ? 'auth.validation.password'.tr() : null;

  /// An account under review, rejected or inactive is refused by the
  /// backend; its message (about the account status) is shown as is.
  /// A first login with `mustChangePassword` goes to the password change.
  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
    } else if (state.status == AuthStatus.success &&
        state.action == AuthAction.login) {
      toRemoveAll(SessionRouter.afterLogin(password: _password.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: _onState,
          builder: (context, state) {
            return CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    children: [
                      const AuthHeader(),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          18.4,
                          22.08,
                          18.4,
                          14.72 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: _form(state),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _form(AuthState state) {
    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      offsetY: 16,
      children: [
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _LanguageButton(),
        ),
        const SizedBox(height: 14.72),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'auth.login.title'.tr(),
              style: AppTextStyles.cairo(
                16.56,
                weight: FontWeight.w700,
                lineHeight: 25.76,
              ),
            ),
            const SizedBox(height: 1.84),
            Text(
              'auth.login.subtitle'.tr(),
              style: AppTextStyles.cairo(
                12.88,
                color: AppColors.muted,
                lineHeight: 18.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14.72),
        AuthTextField(
          label: 'auth.login.phone'.tr(),
          icon: AppAssets.phone,
          hint: 'auth.login.phone_hint'.tr(),
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: PhoneValidation.formatters,
          validator: PhoneValidation.validate,
          trailing: Text(
            '+965',
            textDirection: TextDirection.ltr,
            style: AppTextStyles.cairo(
              11.04,
              weight: FontWeight.w600,
              color: AppColors.hint,
              lineHeight: 14.72,
            ),
          ),
        ),
        const SizedBox(height: 14.72),
        AuthTextField(
          label: 'auth.login.password'.tr(),
          icon: AppAssets.lock,
          hint: '••••••••',
          controller: _password,
          obscureText: _obscure,
          validator: _validatePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _login(),
          trailing: Pressable(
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
          ),
        ),
        const SizedBox(height: 14.72),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Pressable(
            onTap: () => To(context, const ForgotPasswordPage()),
            child: Text(
              'auth.login.forgot_password'.tr(),
              style: AppTextStyles.cairo(
                11.04,
                weight: FontWeight.w600,
                color: AppColors.secondary,
                lineHeight: 14.72,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14.72),
        GradientButton(
          label: 'auth.login.submit'.tr(),
          loading: state.isLoading(AuthAction.login),
          onTap: _login,
        ),
        const SizedBox(height: 14.72),
        // Sign-up in this app is for service providers only (guide section
        // 9); drivers are created by their delivery company.
        Center(
          child: Pressable(
            onTap: () => To(context, const RegisterPhonePage()),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${'auth.login.no_account'.tr()} ',
                    style: AppTextStyles.cairo(
                      11.96,
                      color: AppColors.muted,
                      lineHeight: 18.4,
                    ),
                  ),
                  TextSpan(
                    text: 'auth.login.register'.tr(),
                    style: AppTextStyles.cairo(
                      11.96,
                      weight: FontWeight.w700,
                      color: AppColors.secondary,
                      lineHeight: 18.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Switches the app between Arabic and English.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton();

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    return Pressable(
      onTap: () => context.setLocale(Locale(isArabic ? 'en' : 'ar')),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(AppAssets.globe, width: 14.72, height: 14.72),
          const SizedBox(width: 7.36),
          Text(
            'auth.switch_language'.tr(),
            style: AppTextStyles.cairo(
              12,
              color: AppColors.muted,
              lineHeight: 14.72,
            ),
          ),
        ],
      ),
    );
  }
}
