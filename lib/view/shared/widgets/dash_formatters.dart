import 'package:easy_localization/easy_localization.dart';

/// Shared value formatting for the dashboard screens.
class DashFormat {
  DashFormat._();

  static final NumberFormat _number = NumberFormat('#,##0', 'en');

  /// Kuwaiti dinars always show 3 decimals (backend guide).
  static final NumberFormat _money = NumberFormat('#,##0.000', 'en');

  /// `53,420`
  static String number(num value) => _number.format(value);

  /// `8.850 د.ك`. Final prices are computed by the backend only: show its
  /// amounts, never recompute totals in the app.
  static String money(num value) =>
      'dashboard.currency'.tr(args: [_money.format(value)]);

  /// `+18.4%`
  static String percent(num value) =>
      '${value >= 0 ? '+' : ''}${value % 1 == 0 ? value.toInt() : value}%';

  /// `{key}.{form}` with [count] as its argument, the form following the
  /// Arabic plural rules (zero, one, two, few, other); the English file maps
  /// every form it doesn't need to `other`'s wording.
  static String count(String key, int count) {
    final rest = count % 100;
    final form = switch (count) {
      0 => 'zero',
      1 => 'one',
      2 => 'two',
      _ when rest >= 3 && rest <= 10 => 'few',
      _ => 'other',
    };
    return '$key.$form'.tr(args: ['$count']);
  }

  /// `منذ 5 د` / `منذ 2 س` (short) or `منذ 5 دقائق` (long).
  static String timeAgo(int minutes, {bool long = false}) {
    final style = long ? 'long' : 'short';
    if (minutes < 60) {
      return 'dashboard.time_ago.$style.minutes'.tr(args: ['$minutes']);
    }
    return 'dashboard.time_ago.$style.hours'.tr(args: ['${minutes ~/ 60}']);
  }

  /// Month names in [locale], digits always Latin (as in the design).
  static DateFormat _format(String pattern, String locale) =>
      DateFormat(pattern, locale)..useNativeDigits = false;

  /// `1 يناير 2025`
  static String date(DateTime value, String locale) =>
      _format('d MMMM y', locale).format(value);

  /// `1 يناير - 31 يناير 2025`
  static String dateRange(DateTime start, DateTime end, String locale) {
    final sameYear = start.year == end.year;
    final first = _format(sameYear ? 'd MMMM' : 'd MMMM y', locale);
    return '${first.format(start)} - ${date(end, locale)}';
  }

  /// `DD/MM/YYYY`
  static String shortDate(DateTime value) =>
      DateFormat('dd/MM/yyyy', 'en').format(value);
}
