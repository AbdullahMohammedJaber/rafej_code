import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/domain/usecase/notifications/notifications_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/notifications/notifications_badge.dart';

enum NotificationsStatus { loading, loaded, failed }

class NotificationsState extends Equatable {
  final NotificationsStatus status;
  final List<AppNotification> items;
  final NotificationsQuery query;
  final bool hasMore;
  final bool loadingMore;
  final String message;

  const NotificationsState({
    this.status = NotificationsStatus.loading,
    this.items = const [],
    this.query = const NotificationsQuery(),
    this.hasMore = false,
    this.loadingMore = false,
    this.message = '',
  });

  bool get hasUnread => items.any((item) => !item.isRead);

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<AppNotification>? items,
    NotificationsQuery? query,
    bool? hasMore,
    bool? loadingMore,
    String? message,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      query: query ?? this.query,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    query.page.pageNumber,
    hasMore,
    loadingMore,
    message,
  ];
}

/// `GET notifications` (paged, newest first), marking one or all as read.
/// Actions return the message to show, or null when there's none.
class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationsUseCase _useCase;

  NotificationsCubit({NotificationsUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().notificationsUseCase,
      super(const NotificationsState()) {
    load();
  }

  /// First page (also pull to refresh).
  Future<void> load() async {
    if (state.items.isEmpty) {
      emit(state.copyWith(status: NotificationsStatus.loading));
    }
    const query = NotificationsQuery();
    final result = await _useCase.list(query);
    if (isClosed) return;
    if (result.isSuccess) {
      final page = result.data!;
      emit(
        state.copyWith(
          status: NotificationsStatus.loaded,
          items: page.items,
          query: query,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } else if (state.items.isEmpty) {
      emit(
        state.copyWith(
          status: NotificationsStatus.failed,
          message: _message(result),
        ),
      );
    }
    NotificationsBadge.refresh();
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore) return;
    emit(state.copyWith(loadingMore: true));
    final query = state.query.next();
    final result = await _useCase.list(query);
    if (isClosed) return;
    if (result.isSuccess) {
      final page = result.data!;
      final known = {for (final item in state.items) item.id};
      emit(
        state.copyWith(
          items: [
            ...state.items,
            ...page.items.where((item) => !known.contains(item.id)),
          ],
          query: query,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } else {
      emit(state.copyWith(loadingMore: false));
    }
  }

  Future<String?> markRead(AppNotification notification) async {
    if (notification.isRead) return null;
    _replace(notification.id, notification.markRead());
    final result = await _useCase.markRead(notification.id);
    if (isClosed) return null;
    if (result.isSuccess) {
      NotificationsBadge.decrement();
      return null;
    }
    _replace(notification.id, notification);
    // 404: no longer there (or not mine) → reload the list.
    if (result.statusCode == 404 || result.statusCode == 409) load();
    return _message(result);
  }

  Future<String?> markAllRead() async {
    final before = state.items;
    emit(state.copyWith(items: [for (final item in before) item.markRead()]));
    final result = await _useCase.markAllRead();
    if (isClosed) return null;
    if (result.isSuccess) {
      NotificationsBadge.clear();
      return null;
    }
    emit(state.copyWith(items: before));
    return _message(result);
  }

  void _replace(int id, AppNotification value) {
    emit(
      state.copyWith(
        items: [for (final item in state.items) item.id == id ? value : item],
      ),
    );
  }

  String _message(ApiResult<dynamic> result) {
    if (result.isNoInternet) return 'general.no_internet'.tr();
    return result.messageAsString.isNotEmpty
        ? result.messageAsString
        : 'general.error'.tr();
  }
}
