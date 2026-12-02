import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';

class DataState<T> {
  final ListStatus status;
  final T? value;

  /// The failure message (backend or app text).
  final String message;

  const DataState({
    this.status = ListStatus.loading,
    this.value,
    this.message = '',
  });
}

/// One object loaded from one GET of the backend (the envelope's `data`,
/// parsed by [parse]). The single-object sibling of [ListCubit]: a reload
/// keeps the current value on screen, also when it fails.
class DataCubit<T> extends Cubit<DataState<T>> {
  final Future<ApiResult<dynamic>> Function() _fetch;
  final T Function(dynamic data) _parse;

  DataCubit({
    required Future<ApiResult<dynamic>> Function() fetch,
    required T Function(dynamic data) parse,
    bool loadNow = true,
  }) : _fetch = fetch,
       _parse = parse,
       super(DataState<T>()) {
    if (loadNow) load();
  }

  /// Reloads; true when it worked.
  Future<bool> load() async {
    if (state.value == null) emit(DataState<T>());
    final result = await _fetch();
    if (isClosed) return false;
    if (!result.isSuccess) {
      emit(
        DataState(
          status: ListStatus.failed,
          value: state.value,
          message: SubmitCubit.messageOf(result),
        ),
      );
      return false;
    }
    emit(DataState(status: ListStatus.loaded, value: _parse(result.data)));
    return true;
  }
}
