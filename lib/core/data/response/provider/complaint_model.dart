import 'package:rafeg/core/data/request/complaints/complaint_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';

// UNCONFIRMED keys: Swagger documents no response for the complaints. The
// candidates follow the request names and the guide's wording (number,
// subject, status, messages, attachments). Fix them from the first sample.

/// Swagger `ComplaintStatus`.
enum ComplaintState {
  open('Open'),
  inProgress('InProgress'),
  waitingForReply('WaitingForReply'),
  resolved('Resolved'),
  closed('Closed');

  final String value;

  const ComplaintState(this.value);

  String get labelKey => 'provider.complaints.statuses.$name';

  bool get isOpen => this != resolved && this != closed;

  static ComplaintState? parse(String? value) {
    for (final state in values) {
      if (state.value == value) return state;
    }
    return null;
  }
}

class ComplaintAttachment {
  final int? id;
  final String fileName;

  const ComplaintAttachment({required this.id, required this.fileName});

  factory ComplaintAttachment.fromJson(JsonRead read) {
    final id = read.integer(['id', 'attachmentId']);
    return ComplaintAttachment(
      id: id,
      fileName: read.text(['fileName', 'name', 'originalFileName'], 'file-$id'),
    );
  }
}

/// One message of the conversation. The admin shows as "فريق رفيج".
class ComplaintMessage {
  final String text;
  final DateTime? at;
  final String? senderName;

  /// `Business`, `Customer`, `Admin`… as sent; [fromBusiness] when it's us.
  final String senderType;
  final List<ComplaintAttachment> attachments;

  const ComplaintMessage({
    required this.text,
    this.at,
    this.senderName,
    this.senderType = '',
    this.attachments = const [],
  });

  bool get fromBusiness => senderType.toLowerCase().contains('business');

  bool get fromAdmin =>
      senderType.toLowerCase().contains('admin') ||
      senderType.toLowerCase().contains('platform');

  factory ComplaintMessage.fromJson(JsonRead read) => ComplaintMessage(
    text: read.text(['message', 'body', 'text', 'content']),
    at: read.kuwaitDate(['createdAt', 'sentAt', 'date']),
    senderName: read.optionalText(['senderName', 'authorName']),
    senderType: read.text(['senderType', 'authorType', 'sender', 'from']),
    attachments: [
      for (final item in read.children(['attachments', 'files']))
        ComplaintAttachment.fromJson(item),
    ],
  );
}

class ComplaintModel {
  final int? id;
  final String number;
  final String subject;
  final ComplaintCategory? category;
  final String categoryText;
  final ComplaintState? status;
  final String statusText;
  final DateTime? updatedAt;
  final String? bookingNumber;

  /// From the details only.
  final List<ComplaintMessage> messages;

  const ComplaintModel({
    required this.id,
    required this.number,
    required this.subject,
    this.category,
    this.categoryText = '',
    this.status,
    this.statusText = '',
    this.updatedAt,
    this.bookingNumber,
    this.messages = const [],
  });

  /// A reply is allowed while it isn't resolved or closed (the backend
  /// decides anyway).
  bool get canReply => status?.isOpen ?? true;

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    final read = JsonRead(json);
    final id = read.integer(['id', 'complaintId']);
    final category = read.text(['category']);
    final status = read.text(['status']);
    final messages = [
      for (final item in read.children(['messages', 'replies', 'thread']))
        ComplaintMessage.fromJson(item),
    ];
    // The opening message may be on the complaint itself.
    final first = read.optionalText(['message', 'body']);
    return ComplaintModel(
      id: id,
      number: read.text(['complaintNumber', 'number', 'code'], '#${id ?? ''}'),
      subject: read.text(['subject', 'title']),
      category: ComplaintCategory.parse(category),
      categoryText: category,
      status: ComplaintState.parse(status),
      statusText: status,
      updatedAt: read.kuwaitDate([
        'lastActivityAt',
        'updatedAt',
        'lastMessageAt',
        'createdAt',
      ]),
      bookingNumber: read.optionalText(['bookingNumber']),
      messages: [
        if (messages.isEmpty && first != null)
          ComplaintMessage(
            text: first,
            at: read.kuwaitDate(['createdAt']),
            senderType: 'Business',
            attachments: [
              for (final item in read.children(['attachments']))
                ComplaintAttachment.fromJson(item),
            ],
          ),
        ...messages,
      ],
    );
  }
}
