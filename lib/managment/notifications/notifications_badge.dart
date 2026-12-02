import 'package:flutter/foundation.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';

/// The bell's unread count (`notifications/unread-count`), shared by the home
/// header and the notifications screen.
class NotificationsBadge {
  NotificationsBadge._();

  static final ValueNotifier<int> unread = ValueNotifier(0);

  /// Reloads the count; a failure keeps the last known value.
  static Future<void> refresh() async {
    final result = await UserCaseState().notificationsUseCase.unreadCount();
    if (result.isSuccess) unread.value = result.data ?? 0;
  }

  static void decrement() {
    if (unread.value > 0) unread.value--;
  }

  static void clear() => unread.value = 0;
}
