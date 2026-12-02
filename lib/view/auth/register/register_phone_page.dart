import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/auth/auth_request.dart';
import 'package:rafeg/managment/auth/auth_cubit.dart';
import 'package:rafeg/managment/auth/auth_state.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_assets.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/phone_validation.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/otp_page.dart';
import 'package:rafeg/view/auth/register/register_form_page.dart';
import 'package:rafeg/view/auth/widgets/auth_header.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

/// Service-provider sign-up, step 1 (guide section 9): the owner's phone
/// number gets a WhatsApp code (`auth/otp/send`, `otpType: Register`).
/// [OtpPage] collects the code, then the form is sent with it.
/// Not in Figma; follows the auth screens' style.
class RegisterPhonePage extends StatelessWidget {
  const RegisterPhonePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: const _RegisterPhoneView(),
    );
  }
}

class _RegisterPhoneView extends StatefulWidget {
  const _RegisterPhoneView();

  @override
  State<_RegisterPhoneView> createState() => _RegisterPhoneViewState();
}

class _RegisterPhoneViewState extends State<_RegisterPhoneView> {
  final _phone = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  SendOtpRequest? _pendingOtp;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    _pendingOtp = SendOtpRequest(
      phoneNumber: ApiFormat.phone(_phone.text),
      type: OtpType.register,
    );
    context.read<AuthCubit>().sendOtp(_pendingOtp!);
  }

  Future<void> _onState(BuildContext context, AuthState state) async {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
      return;
    }
    final request = _pendingOtp;
    if (state.status != AuthStatus.success || request == null) return;

    final code = await To(
      context,
      OtpPage(
        request: request,
        resendAfterSeconds: state.resendAfterSeconds,
        devCode: state.devCode,
      ),
    );
    if (!mounted || code is! String) return;
    To(
      this.context,
      RegisterFormPage(
        phoneNumber: request.phoneNumber,
        localPhone: _phone.text.trim(),
        otpCode: code,
      ),
    );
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
              'auth.register.phone_title'.tr(),
              style: AppTextStyles.cairo(
                16.65,
                weight: FontWeight.w800,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'auth.register.phone_subtitle'.tr(),
              style: AppTextStyles.cairo(
                12.8,
                color: AppColors.muted,
                lineHeight: 19.2,
              ),
            ),
            const SizedBox(height: 22.08),
            AuthTextField(
              label: 'auth.login.phone'.tr(),
              icon: AppAssets.phone,
              hint: 'auth.login.phone_hint'.tr(),
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.send,
              inputFormatters: PhoneValidation.formatters,
              validator: PhoneValidation.validate,
              onSubmitted: (_) => _send(),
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
            const SizedBox(height: 22.08),
            GradientButton(
              label: 'auth.forgot.submit'.tr(),
              loading: state.isLoading(AuthAction.sendOtp),
              onTap: _send,
            ),
            const SizedBox(height: 15),
            Center(
              child: Pressable(
                onTap: () => Navigator.of(context).maybePop(),
                child: Text(
                  'auth.register.have_account'.tr(),
                  style: AppTextStyles.cairo(
                    11.04,
                    weight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
