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
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/otp_page.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _phone = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  SendOtpRequest? _pendingOtp;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  /// The backend sends reset codes by WhatsApp to the phone number only.
  void _send() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    _pendingOtp = SendOtpRequest(
      phoneNumber: ApiFormat.phone(_phone.text),
      type: OtpType.resetPassword,
    );
    context.read<AuthCubit>().sendOtp(_pendingOtp!);
  }

  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
    } else if (state.status == AuthStatus.success && _pendingOtp != null) {
      To(
        context,
        OtpPage(
          request: _pendingOtp!,
          resendAfterSeconds: state.resendAfterSeconds,
          devCode: state.devCode,
        ),
      );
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
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            offset: Offset(0, 18),
            blurRadius: 40,
            spreadRadius: -12,
          ),
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: _content(state),
      ),
    );
  }

  Widget _content(AuthState state) {
    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      offsetY: 16,
      children: [
        Text(
          'auth.forgot.title'.tr(),
          style: AppTextStyles.cairo(
            16.65,
            weight: FontWeight.w800,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'auth.forgot.subtitle'.tr(),
          style: AppTextStyles.cairo(
            12.8,
            color: AppColors.muted,
            lineHeight: 19.2,
          ),
        ),
        const SizedBox(height: 52.68),
        FormField<String>(
          validator: (_) => PhoneValidation.validate(_phone.text),
          builder:
              (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AuthInputBox(
                    radius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 14.72),
                    borderColor: field.hasError ? AppColors.error : null,
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          AppAssets.phoneInput,
                          width: 18,
                          height: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            inputFormatters: PhoneValidation.formatters,
                            textInputAction: TextInputAction.send,
                            onChanged: field.didChange,
                            onSubmitted: (_) => _send(),
                            cursorColor: AppColors.primary,
                            style: AppTextStyles.cairo(13.2),
                            decoration: InputDecoration.collapsed(
                              hintText: 'auth.login.phone_hint'.tr(),
                              hintStyle: AppTextStyles.cairo(
                                13.2,
                                color: AppColors.hint,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AuthFieldError(field.errorText),
                ],
              ),
        ),
        const SizedBox(height: 10),
        GradientButton(
          label: 'auth.forgot.submit'.tr(),
          loading: state.isLoading(AuthAction.sendOtp),
          onTap: _send,
          gradient: AppGradients.primaryHorizontal,
          radius: 16,
          fontWeight: FontWeight.w800,
          shadows: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              offset: const Offset(0, 10),
              blurRadius: 24,
              spreadRadius: -8,
            ),
          ],
        ),
        const SizedBox(height: 10.5),
        Container(height: 1, color: AppColors.fieldBorder),
        const SizedBox(height: 15),
        Center(
          child: Pressable(
            onTap: () => Navigator.of(context).maybePop(),
            child: Text(
              'auth.forgot.back_to_login'.tr(),
              style: AppTextStyles.cairo(
                11.04,
                weight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
