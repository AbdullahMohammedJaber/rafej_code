/// One item of `GET notifications/preferences` (real sample):
/// `{eventType, descriptionAr, isMandatory, channels: [{channel, isEnabled}]}`.
///
/// The sample has no `descriptionEn`; it's read if the backend adds it, and
/// English falls back to the Arabic text meanwhile.
class NotificationPreference {
  final String eventType;
  final String descriptionAr;
  final String? descriptionEn;

  /// Mandatory events can't be changed (the backend refuses it).
  final bool isMandatory;
  final List<ChannelSetting> channels;

  const NotificationPreference({
    required this.eventType,
    required this.descriptionAr,
    this.descriptionEn,
    required this.isMandatory,
    required this.channels,
  });

  factory NotificationPreference.fromJson(Map<String, dynamic> json) {
    return NotificationPreference(
      eventType: json['eventType'] as String? ?? '',
      descriptionAr: json['descriptionAr'] as String? ?? '',
      descriptionEn: json['descriptionEn'] as String?,
      isMandatory: json['isMandatory'] == true,
      channels: [
        for (final entry in (json['channels'] as List? ?? const []))
          if (entry is Map<String, dynamic>) ChannelSetting.fromJson(entry),
      ],
    );
  }

  /// [json] is the whole envelope; its `data` is the list.
  static List<NotificationPreference> listFromJson(dynamic json) {
    final data = json is Map ? json['data'] : json;
    return [
      for (final entry in (data is List ? data : const []))
        if (entry is Map<String, dynamic>)
          NotificationPreference.fromJson(entry),
    ];
  }

  String description(bool arabic) {
    final en = descriptionEn;
    return !arabic && en != null && en.isNotEmpty ? en : descriptionAr;
  }

  NotificationPreference withChannel(String channel, bool isEnabled) =>
      NotificationPreference(
        eventType: eventType,
        descriptionAr: descriptionAr,
        descriptionEn: descriptionEn,
        isMandatory: isMandatory,
        channels: [
          for (final item in channels)
            item.channel == channel
                ? ChannelSetting(channel: channel, isEnabled: isEnabled)
                : item,
        ],
      );
}

/// A channel of an event: `InApp`, `Push` or `WhatsApp` (Swagger
/// `NotificationChannel`).
class ChannelSetting {
  final String channel;
  final bool isEnabled;

  const ChannelSetting({required this.channel, required this.isEnabled});

  factory ChannelSetting.fromJson(Map<String, dynamic> json) => ChannelSetting(
    channel: json['channel'] as String? ?? '',
    isEnabled: json['isEnabled'] == true,
  );
}
