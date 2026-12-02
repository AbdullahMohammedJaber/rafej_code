import 'dart:io';

import 'package:rafeg/core/data/response/paged_response.dart';

/// Swagger `ComplaintCategory`. A service provider has no orders,
/// deliveries or settlements (guide sections 12–13), so those three aren't
/// offered when it opens one ([forServiceProvider]); every value is still
/// read when shown.
enum ComplaintCategory {
  orderIssue('OrderIssue'),
  deliveryIssue('DeliveryIssue'),
  bookingIssue('BookingIssue'),
  paymentRefund('PaymentRefund'),
  settlement('Settlement'),
  customerBehavior('CustomerBehavior'),
  technical('Technical'),
  other('Other');

  final String value;

  const ComplaintCategory(this.value);

  String get labelKey => 'provider.complaints.categories.$name';

  static const forServiceProvider = [
    bookingIssue,
    paymentRefund,
    customerBehavior,
    technical,
    other,
  ];

  static ComplaintCategory? parse(String? value) {
    for (final category in values) {
      if (category.value == value) return category;
    }
    return null;
  }
}

/// Query of `GET business/complaints`.
class ComplaintsQuery {
  final PageQuery page;
  final bool openOnly;

  const ComplaintsQuery({this.page = const PageQuery(), this.openOnly = false});

  Map<String, dynamic> toQuery() => {
    ...page.toQuery(),
    if (openOnly) 'openOnly': true,
  };
}

/// Form of `POST business/complaints` (Swagger: `Category`, `Subject` max
/// 200, `Message` max 2000 required; `BookingNumber` optional, of the
/// business itself; up to 3 attachments of 10 MB).
class ComplaintRequest {
  final ComplaintCategory category;
  final String subject;
  final String message;
  final String? bookingNumber;
  final List<File> attachments;

  const ComplaintRequest({
    required this.category,
    required this.subject,
    required this.message,
    this.bookingNumber,
    this.attachments = const [],
  });

  Map<String, dynamic> toForm() => {
    'Category': category.value,
    'Subject': subject,
    'Message': message,
    if (bookingNumber != null && bookingNumber!.trim().isNotEmpty)
      'BookingNumber': bookingNumber!.trim(),
    if (attachments.isNotEmpty) 'Attachments': attachments,
  };
}

/// Form of `POST business/complaints/{id}/messages`.
class ComplaintReplyRequest {
  final String message;
  final List<File> attachments;

  const ComplaintReplyRequest({
    required this.message,
    this.attachments = const [],
  });

  Map<String, dynamic> toForm() => {
    'Message': message,
    if (attachments.isNotEmpty) 'Attachments': attachments,
  };
}
