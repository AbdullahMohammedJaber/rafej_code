import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

/// A labelled auth input: grey rounded box with a leading icon and an
/// optional [trailing] widget (country code, show-password button...).
///
/// With a [validator] it takes part in the enclosing [Form]: the error is
/// shown under the box (red border) and re-checked as the user types.
class AuthTextField extends StatelessWidget {
  final String label;

  /// An SVG asset, or [iconData] for fields the auth SVGs don't cover.
  final String? icon;
  final IconData? iconData;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final Widget? trailing;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;

  /// Display only: can't be focused or edited, shown on a grey fill with a
  /// lock in place of [trailing]'s end.
  final bool readOnly;

  const AuthTextField({
    super.key,
    required this.label,
    this.icon,
    this.iconData,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.trailing,
    this.onSubmitted,
    this.validator,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: controller.text,
      validator: validator == null ? null : (_) => validator!(controller.text),
      builder: (field) {
        final error = field.errorText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.cairo(
                11.04,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 14.72,
              ),
            ),
            const SizedBox(height: 5.52),
            AuthInputBox(
              borderColor: error != null ? AppColors.error : null,
              color: readOnly ? AppColors.neutralFill : null,
              child: Row(
                children: [
                  if (icon != null)
                    SvgPicture.asset(icon!, width: 14.72, height: 14.72)
                  else if (iconData != null)
                    Icon(iconData, size: 14.72, color: AppColors.hint),
                  if (icon != null || iconData != null)
                    const SizedBox(width: 7.36),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      readOnly: readOnly,
                      canRequestFocus: !readOnly,
                      enableInteractiveSelection: !readOnly,
                      keyboardType: keyboardType,
                      textInputAction: textInputAction,
                      inputFormatters: inputFormatters,
                      obscureText: obscureText,
                      onChanged: field.didChange,
                      onSubmitted: onSubmitted,
                      cursorColor: AppColors.primary,
                      style: AppTextStyles.cairo(
                        12.88,
                        color: readOnly ? AppColors.muted : AppColors.ink,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: hint,
                        hintStyle: AppTextStyles.cairo(
                          12.88,
                          color: AppColors.ink.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 7.36),
                    trailing!,
                  ],
                  if (readOnly) ...[
                    const SizedBox(width: 7.36),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 14.72,
                      color: AppColors.hint,
                    ),
                  ],
                ],
              ),
            ),
            AuthFieldError(error),
          ],
        );
      },
    );
  }
}

/// The red error line under an auth input; slides open and closed.
class AuthFieldError extends StatelessWidget {
  final String? error;
  final TextAlign textAlign;

  const AuthFieldError(
    this.error, {
    super.key,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: AlignmentDirectional.topStart,
      child:
          error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: 5.52,
                  start: 3.68,
                ),
                child: Text(
                  error!,
                  textAlign: textAlign,
                  style: AppTextStyles.cairo(
                    11.04,
                    color: AppColors.error,
                    lineHeight: 14.72,
                  ),
                ),
              ),
    );
  }
}

/// The grey rounded box auth inputs sit in.
class AuthInputBox extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Overrides the default border, e.g. red for a field with an error.
  final Color? borderColor;

  /// Overrides the default fill, e.g. grey for a read-only field.
  final Color? color;

  const AuthInputBox({
    super.key,
    required this.child,
    this.radius = 14.72,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.56),
    this.borderColor,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 44.16,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        border: Border.all(
          color: borderColor ?? AppColors.fieldBorder,
          width: 1.84,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}
