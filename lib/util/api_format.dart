/// Conversions between the app's values and the backend's formats (backend
/// guide, "general data rules").
class ApiFormat {
  ApiFormat._();

  /// Kuwait is UTC+3 all year (no daylight saving).
  static const Duration _kuwaitOffset = Duration(hours: 3);

  /// A phone number as the backend expects it: `965XXXXXXXX`, digits only,
  /// no `+` and no spaces. The user types the local number (the screens show
  /// `+965` beside the field); a number already starting with 965 is kept.
  // TODO: the guide says "12 digits" but its example `965XXXXXXXX` has 11
  // (Kuwaiti numbers are 8 digits). Confirm with Eng. Ola.
  static String phone(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('965') && digits.length > 8) return digits;
    return '965$digits';
  }

  /// A backend date (always UTC) shown in Kuwait time. The result keeps
  /// `isUtc` so its fields are Kuwait's wall-clock time whatever the device's
  /// time zone; format it directly, never call `toLocal()` on it.
  static DateTime toKuwait(DateTime utc) => utc.toUtc().add(_kuwaitOffset);

  /// Parses a backend date string (UTC) into Kuwait wall-clock time.
  static DateTime? parseKuwait(String? value) {
    if (value == null || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    // A value without a zone suffix is still UTC per the backend.
    final utc =
        parsed.isUtc
            ? parsed
            : DateTime.utc(
              parsed.year,
              parsed.month,
              parsed.day,
              parsed.hour,
              parsed.minute,
              parsed.second,
              parsed.millisecond,
            );
    return toKuwait(utc);
  }

  /// Now, as Kuwait wall-clock time (same convention as [toKuwait]).
  static DateTime nowKuwait() => toKuwait(DateTime.now().toUtc());

  /// A Kuwait calendar day as `yyyy-MM-dd` (report filters such as
  /// `reports/bookings` `From` / `To`, which are Kuwait dates, not UTC).
  static String kuwaitDay(DateTime kuwait) =>
      '${kuwait.year.toString().padLeft(4, '0')}-'
      '${kuwait.month.toString().padLeft(2, '0')}-'
      '${kuwait.day.toString().padLeft(2, '0')}';

  /// A Kuwait wall-clock time (as picked in the app) sent to the backend in
  /// UTC, ISO 8601.
  static String fromKuwait(DateTime kuwait) =>
      DateTime.utc(
        kuwait.year,
        kuwait.month,
        kuwait.day,
        kuwait.hour,
        kuwait.minute,
        kuwait.second,
      ).subtract(_kuwaitOffset).toIso8601String();
}
