import 'package:rafeg/util/api_format.dart';

/// Tolerant reading of responses whose shape isn't confirmed yet.
///
/// UNCONFIRMED: Swagger documents no response body. Every model built with
/// these helpers lists the keys it tries, in order (mostly the request's own
/// field names, which the backend likely mirrors). Once a real sample is in
/// the debug log, replace the candidates with the real keys. A missing key
/// never throws: it gives the fallback.
class JsonRead {
  final Map<String, dynamic> map;

  const JsonRead(this.map);

  /// The envelope's list: `data` as a plain list, or the `items` of a paged
  /// `data` (`PagedResponse`), or the json itself when it's a list.
  static List<Map<String, dynamic>> items(dynamic json) {
    var data = json is Map && json.containsKey('data') ? json['data'] : json;
    if (data is Map && data['items'] is List) data = data['items'];
    if (data is! List) return const [];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) item,
    ];
  }

  /// The envelope's `data` object (details endpoints).
  static Map<String, dynamic>? object(dynamic json) {
    final data = json is Map && json.containsKey('data') ? json['data'] : json;
    return data is Map<String, dynamic> ? data : null;
  }

  /// The first candidate key present (not null).
  dynamic any(List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value != null) return value;
    }
    return null;
  }

  String text(List<String> keys, [String fallback = '']) {
    final value = any(keys);
    if (value == null) return fallback;
    if (value is Map) {
      // A nested `{nameAr, nameEn}` object, e.g. an area.
      return '${value['nameAr'] ?? value['name'] ?? value['nameEn'] ?? fallback}';
    }
    return '$value';
  }

  String? optionalText(List<String> keys) {
    final value = text(keys);
    return value.trim().isEmpty ? null : value;
  }

  int? integer(List<String> keys) {
    final value = any(keys);
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}');
  }

  double number(List<String> keys, [double fallback = 0]) {
    final value = any(keys);
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? fallback;
  }

  /// A number, or null when absent (e.g. an amount that may not apply).
  double? optionalNumber(List<String> keys) {
    final value = any(keys);
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}');
  }

  bool flag(List<String> keys, [bool fallback = false]) {
    final value = any(keys);
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return fallback;
  }

  /// A UTC date from the backend, in Kuwait time.
  DateTime? kuwaitDate(List<String> keys) =>
      ApiFormat.parseKuwait(any(keys)?.toString());

  /// A nested object.
  JsonRead? child(List<String> keys) {
    final value = any(keys);
    return value is Map<String, dynamic> ? JsonRead(value) : null;
  }

  /// A nested list of objects.
  List<JsonRead> children(List<String> keys) {
    final value = any(keys);
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map<String, dynamic>) JsonRead(item),
    ];
  }
}
