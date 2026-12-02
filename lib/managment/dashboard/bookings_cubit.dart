import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/data/response/dashboard/booking_model.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';

/// An action on a booking (guide section 12).
enum BookingAction {
  confirm,
  reject,
  cancel,
  complete,
  noShow;

  /// Reject and cancel need a reason (sent to the customer).
  bool get needsReason => this == reject || this == cancel;
}

/// The bookings from `GET business/bookings` (`ManageBookings`), first page
/// of 100, parsed by [BookingModel.fromJson] (keys unconfirmed). The screen
/// filters today / week / pending locally.
///
/// Every action reloads after it, and also on 409 "status changed" / 404.
/// [BookingsFilter.serviceStaffId] narrows it to one service provider (the
/// guide's per-person calendar). A booking push received while the app is
/// open (`NewBooking`, `BookingCancelledByCustomer`…) reloads it; the sound
/// is the push notification's own.
///
/// The list's backend filter, read by the fetch on every load.
class BookingsFilter {
  /// One service provider's bookings (`serviceStaffId`); null = everyone.
  int? serviceStaffId;
}

class BookingsCubit extends ListCubit<BookingModel> {
  final BookingsFilter filter;

  BookingsCubit._(this.filter)
    : super(
        fetch:
            () => UserCaseState().bookingsUseCase.bookings(
              BookingsQuery(
                page: const PageQuery(pageSize: PageQuery.maxPageSize),
                serviceStaffId: filter.serviceStaffId,
              ),
            ),
        parse: BookingModel.fromJson,
      ) {
    _pushes = PushNotifications.events
        .where((item) => item.eventType.contains('Booking'))
        .listen((_) => load());
  }

  factory BookingsCubit() => BookingsCubit._(BookingsFilter());

  late final StreamSubscription<AppNotification> _pushes;

  @override
  Future<void> close() {
    _pushes.cancel();
    return super.close();
  }

  /// Shows one provider's bookings (null = everyone) and reloads.
  Future<void> filterByProvider(int? serviceStaffId) {
    filter.serviceStaffId = serviceStaffId;
    return load();
  }

  Future<({bool ok, String message})> run(
    BookingModel booking,
    BookingAction action, {
    String reason = '',
  }) async {
    final id = booking.backendId;
    if (id == null) return (ok: false, message: 'general.error'.tr());
    final useCase = UserCaseState().bookingsUseCase;
    final result = await act(
      () => switch (action) {
        BookingAction.confirm => useCase.confirm(id),
        BookingAction.reject => useCase.reject(id, reason),
        BookingAction.cancel => useCase.cancel(id, reason),
        BookingAction.complete => useCase.complete(id),
        BookingAction.noShow => useCase.noShow(id),
      },
    );
    return (
      ok: result.ok,
      message:
          result.ok && result.message.isEmpty
              ? 'dashboard.bookings.done.${action.name}'.tr()
              : result.message,
    );
  }
}
