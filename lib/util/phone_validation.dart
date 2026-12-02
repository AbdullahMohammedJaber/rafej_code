import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';

/// The local Kuwaiti number typed beside the `+965` label: exactly
/// [length] digits, not starting with 0. `ApiFormat.phone` adds the `965`.
class PhoneValidation {
  PhoneValidation._();

  static const int length = 8;

  /// Digits only, at most [length] of them.
  static final List<TextInputFormatter> formatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(length),
  ];

  /// An inline error for a form field, or null when the number is valid.
  static String? validate(String? value) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) return 'auth.validation.phone'.tr();
    if (phone.startsWith('0')) return 'auth.validation.phone_leading_zero'.tr();
    if (phone.length != length) {
      return 'auth.validation.phone_length'.tr(args: ['$length']);
    }
    return null;
  }
}
