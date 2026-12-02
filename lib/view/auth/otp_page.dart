import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/auth/reset_password_page.dart';
import 'package:rafeg/view/auth/widgets/auth_text_field.dart';

/// The WhatsApp code length (the test server's `devCode` has 6 digits).
const _codeLength = 6;

/// Used only when the send response has no `resendAfterSeconds`.
const _defaultResendSeconds = 60;

/// Collects the WhatsApp code just sent for [request]. The backend has no
/// separate verify call: the code is checked with the step that uses it.
/// For a password reset it goes on to [ResetPasswordPage]; for sign-up the
/// page pops with the code.
class OtpPage extends StatelessWidget {
  final SendOtpRequest request;

  /// From the `auth/otp/send` response that sent the code.
  final int? resendAfterSeconds;

  /// The code itself, returned by the test server only.
  final String? devCode;

  const OtpPage({
    super.key,
    required this.request,
    this.resendAfterSeconds,
    this.devCode,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: _OtpView(
        request: request,
        resendAfterSeconds: resendAfterSeconds,
        devCode: devCode,
      ),
    );
  }
}

class _OtpView extends StatefulWidget {
  final SendOtpRequest request;
  final int? resendAfterSeconds;
  final String? devCode;

  const _OtpView({
    required this.request,
    this.resendAfterSeconds,
    this.devCode,
  });

  @override
  State<_OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<_OtpView> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  Duration _remaining = Duration.zero;

  /// Set by a submit with an incomplete code; cleared as soon as the user
  /// edits the code.
  bool _codeError = false;

  @override
  void initState() {
    super.initState();
    _startTimer(widget.resendAfterSeconds);
    _showDevCode(widget.devCode);
    _focus.addListener(() => setState(() {}));
    _code.addListener(() {
      if (_codeError) setState(() => _codeError = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Debug builds against the test server: shows the code returned as
  /// `devCode`, so the flow can be tried without WhatsApp.
  void _showDevCode(String? code) {
    if (!kDebugMode || code == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showMessage('devCode: $code', value: true),
    );
  }

  /// Counts down the wait the backend set before the code can be resent.
  void _startTimer([int? seconds]) {
    _timer?.cancel();
    setState(
      () => _remaining = Duration(seconds: seconds ?? _defaultResendSeconds),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining.inSeconds <= 1) timer.cancel();
      setState(() => _remaining -= const Duration(seconds: 1));
    });
  }

  void _verify() {
    if (_code.text.length != _codeLength) {
      setState(() => _codeError = true);
      return;
    }
    FocusScope.of(context).unfocus();
    final code = _code.text;
    switch (widget.request.type) {
      case OtpType.resetPassword:
        To(
          context,
          ResetPasswordPage(
            phoneNumber: widget.request.phoneNumber,
            code: code,
          ),
        );
      case OtpType.register:
        Navigator.of(context).pop(code);
    }
  }

  void _resend() {
    _code.clear();
    context.read<AuthCubit>().sendOtp(widget.request);
  }

  void _onState(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.failure) {
      showMessage(state.message, value: false);
      return;
    }
    if (state.status == AuthStatus.success &&
        state.action == AuthAction.sendOtp) {
      _startTimer(state.resendAfterSeconds);
      _showDevCode(state.devCode);
    }
  }

  /// `+965 xxx xx68`.
  // TODO: confirm the phone format (with or without 965) with the backend.
  String get _maskedTarget {
    final phone = widget.request.phoneNumber;
    final tail = phone.length > 2 ? phone.substring(phone.length - 2) : '';
    return '+965 xxx xx$tail';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: _onState,
          builder: (context, state) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18.4, 22.08, 18.4, 22.08),
              child: StaggeredColumn(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                offsetY: 16,
                children: [
                  const SizedBox(height: 29.44),
                  Center(
                    child: FloatingMotion(
                      distance: 4,
                      child: Container(
                        width: 58.88,
                        height: 58.88,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.secondary.withValues(alpha: 0.3),
                            width: 1.84,
                          ),
                        ),
                        child: SvgPicture.asset(
                          AppAssets.phoneBadge,
                          width: 25.76,
                          height: 25.76,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14.72),
                  Text(
                    'auth.otp.title'.tr(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cairo(
                      18.4,
                      weight: FontWeight.w700,
                      lineHeight: 25.76,
                    ),
                  ),
                  const SizedBox(height: 7.36),
                  Column(
                    children: [
                      Text(
                        'auth.otp.sent_to'.tr(),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.cairo(
                          12.88,
                          color: AppColors.muted,
                          lineHeight: 18.4,
                        ),
                      ),
                      Text(
                        _maskedTarget,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.cairo(
                          12.88,
                          weight: FontWeight.w600,
                          lineHeight: 18.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22.08),
                  _CodeInput(
                    controller: _code,
                    focusNode: _focus,
                    hasError: _codeError,
                    onCompleted: _verify,
                  ),
                  AuthFieldError(
                    _codeError ? 'auth.validation.otp'.tr() : null,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22.08),
                  Center(child: _resendLabel(state)),
                  const SizedBox(height: 22.08),
                  GradientButton(label: 'auth.otp.submit'.tr(), onTap: _verify),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _resendLabel(AuthState state) {
    final base = AppTextStyles.cairo(
      12.88,
      color: AppColors.muted,
      lineHeight: 18.4,
    );
    final accent = AppTextStyles.cairo(
      12.88,
      weight: FontWeight.w700,
      color: AppColors.secondary,
      lineHeight: 18.4,
    );

    if (_remaining > Duration.zero) {
      final minutes = _remaining.inMinutes;
      final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: 'auth.otp.resend_in'.tr(), style: base),
            TextSpan(text: '$minutes:$seconds', style: accent),
          ],
        ),
      );
    }
    return Pressable(
      onTap: state.isLoading(AuthAction.sendOtp) ? null : _resend,
      child: Text('auth.otp.resend'.tr(), style: accent),
    );
  }
}

/// [_codeLength] code boxes backed by one hidden field, so typing, deleting and
/// pasting a whole code all behave like a normal text field.
class _CodeInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onCompleted;
  final bool hasError;

  const _CodeInput({
    required this.controller,
    required this.focusNode,
    required this.onCompleted,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: _codeLength,
              showCursor: false,
              enableInteractiveSelection: false,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(counterText: ''),
              onChanged: (value) {
                if (value.length == _codeLength) onCompleted();
              },
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: focusNode.requestFocus,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final code = value.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Flexible boxes: six fit on narrow phones too.
                    for (var i = 0; i < _codeLength; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 51.52),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: _box(
                              i < code.length ? code[i] : '',
                              active:
                                  focusNode.hasFocus &&
                                  i == code.length.clamp(0, _codeLength - 1),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(String digit, {required bool active}) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.72),
        border: Border.all(
          color:
              hasError
                  ? AppColors.error
                  : active
                  ? AppColors.primary.withValues(alpha: 0.5)
                  : AppColors.fieldBorder,
          width: 1.84,
        ),
      ),
      child: Text(
        digit,
        style: AppTextStyles.cairo(18.4, weight: FontWeight.w700),
      ),
    );
  }
}
