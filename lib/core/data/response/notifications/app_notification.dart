import 'package:rafeg/util/api_format.dart';

/// One item of `GET notifications` (real sample):
/// `{id, eventType, titleAr, titleEn, bodyAr, bodyEn, referenceType,
/// referenceId, isRead, createdAt}`.
class AppNotification {
  final int id;

  /// The backend event, e.g. `BusinessApproved`, `NewBooking`.
  final String eventType;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;

  /// What the notification is about, e.g. `Business` with its id.
  final String? referenceType;
  final int? referenceId;
  final bool isRead;

  /// Kuwait time (the backend sends UTC).
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.eventType,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    this.referenceType,
    this.referenceId,
    required this.isRead,
    this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    int? integer(dynamic value) =>
        value is int ? value : int.tryParse('${value ?? ''}');
    String text(dynamic value) => value is String ? value : '';

    return AppNotification(
      id: integer(json['id']) ?? 0,
      eventType: text(json['eventType']),
      titleAr: text(json['titleAr']),
      titleEn: text(json['titleEn']),
      bodyAr: text(json['bodyAr']),
      bodyEn: text(json['bodyEn']),
      referenceType: json['referenceType'] as String?,
      referenceId: integer(json['referenceId']),
      isRead: json['isRead'] == true,
      createdAt: ApiFormat.parseKuwait(json['createdAt'] as String?),
    );
  }

  /// The title in the app language (falls back to the other one if empty).
  String title(bool arabic) => _pick(arabic, titleAr, titleEn);

  String body(bool arabic) => _pick(arabic, bodyAr, bodyEn);

  static String _pick(bool arabic, String ar, String en) {
    final preferred = arabic ? ar : en;
    return preferred.isNotEmpty ? preferred : (arabic ? en : ar);
  }

  AppNotification markRead() => AppNotification(
    id: id,
    eventType: eventType,
    titleAr: titleAr,
    titleEn: titleEn,
    bodyAr: bodyAr,
    bodyEn: bodyEn,
    referenceType: referenceType,
    referenceId: referenceId,
    isRead: true,
    createdAt: createdAt,
  );
}
