import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';

enum ListStatus { loading, loaded, failed }

class ListState<T> {
  final ListStatus status;
  final List<T> items;

  /// The failure message (backend or app text).
  final String message;

  const ListState({
    this.status = ListStatus.loading,
    this.items = const [],
    this.message = '',
  });

  ListState<T> copyWith({
    ListStatus? status,
    List<T>? items,
    String? message,
  }) => ListState(
    status: status ?? this.status,
    items: items ?? this.items,
    message: message ?? this.message,
  );
}

/// A list loaded from one GET of the backend (the first page, up to 100
/// items), parsed item by item with [parse]. Shared by the branches,
/// services, team and bookings screens.
///
/// TODO: paging on scroll once the lists can be longer than a page.
class ListCubit<T> extends Cubit<ListState<T>> {
  final Future<ApiResult<dynamic>> Function() _fetch;
  final T Function(Map<String, dynamic> json) _parse;

  ListCubit({
    required Future<ApiResult<dynamic>> Function() fetch,
    required T Function(Map<String, dynamic> json) parse,
  }) : _fetch = fetch,
       _parse = parse,
       super(ListState<T>()) {
    load();
  }

  /// Reloads; keeps the current items on screen while loading again.
  Future<void> load() async {
    if (state.items.isEmpty) emit(state.copyWith(status: ListStatus.loading));
    final result = await _fetch();
    if (isClosed) return;
    if (!result.isSuccess) {
      emit(
        state.copyWith(
          status: ListStatus.failed,
          message: SubmitCubit.messageOf(result),
        ),
      );
      return;
    }
    emit(
      ListState(
        status: ListStatus.loaded,
        items: [for (final item in JsonRead.items(result.data)) _parse(item)],
      ),
    );
  }

  /// Runs an action on one item (status, delete…), then reloads. 404 / 409
  /// reload too (guide: "not found" / "status changed"). Returns the message
  /// to show and whether it worked.
  Future<({bool ok, String message})> act(
    Future<ApiResult<dynamic>> Function() action,
  ) async {
    final result = await action();
    if (isClosed) return (ok: false, message: '');
    if (result.isSuccess ||
        result.statusCode == 404 ||
        result.statusCode == 409) {
      await load();
    }
    return (
      ok: result.isSuccess,
      message:
          result.isSuccess
              ? result.messageAsString
              : SubmitCubit.messageOf(result),
    );
  }
}
