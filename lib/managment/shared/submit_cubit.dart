import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';

/// One send: its status, the backend message (or the app's fallback) and, on
/// success, the envelope's raw `data` and an optional [warning] for a
/// follow-up step that didn't run (e.g. an image upload).
class SubmitState {
  final SubmitStatus status;
  final String message;
  final dynamic data;
  final String warning;

  const SubmitState({
    this.status = SubmitStatus.idle,
    this.message = '',
    this.data,
    this.warning = '',
  });
}

/// Sends one request for a form or an action and keeps its result, so each
/// form doesn't need its own cubit. Pair it with [SubmitListener].
class SubmitCubit extends Cubit<SubmitState> {
  SubmitCubit() : super(const SubmitState());

  bool get busy => state.status == SubmitStatus.loading;

  /// Runs [action]; on success runs [then] (a follow-up step with the
  /// result's `data`), which returns a warning or an empty string.
  Future<void> run(
    Future<ApiResult<dynamic>> Function() action, {
    Future<String> Function(dynamic data)? then,
  }) async {
    if (busy) return;
    emit(const SubmitState(status: SubmitStatus.loading));
    final result = await action();
    if (isClosed) return;
    if (!result.isSuccess) {
      emit(
        SubmitState(status: SubmitStatus.failure, message: messageOf(result)),
      );
      return;
    }
    final warning = then == null ? '' : await then(result.data);
    if (isClosed) return;
    emit(
      SubmitState(
        status: SubmitStatus.success,
        message: result.messageAsString,
        data: result.data,
        warning: warning,
      ),
    );
  }

  /// The backend message, or the app's text when there is none.
  static String messageOf(ApiResult<dynamic> result) {
    if (result.isNoInternet) return 'general.no_internet'.tr();
    return result.messageAsString.isNotEmpty
        ? result.messageAsString
        : 'general.error'.tr();
  }
}

/// Shows the loading overlay and the result toast of a [SubmitCubit] above
/// it. On success it shows the backend message (or [successKey]) and calls
/// [onSuccess], which pops with `true` by default.
class SubmitListener extends StatelessWidget {
  final String successKey;
  final void Function(BuildContext context, SubmitState state)? onSuccess;
  final Widget child;

  const SubmitListener({
    super.key,
    required this.successKey,
    required this.child,
    this.onSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<SubmitCubit, SubmitState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case SubmitStatus.loading:
            showBoatToast();
          case SubmitStatus.success:
            closeAllLoading();
            final message =
                state.message.isNotEmpty ? state.message : successKey.tr();
            if (state.warning.isEmpty) {
              showMessage(message, value: true);
            } else {
              AppToast.warning('$message\n${state.warning}');
            }
            if (onSuccess != null) {
              onSuccess!(context, state);
            } else {
              Navigator.of(context).pop(true);
            }
          case SubmitStatus.failure:
            closeAllLoading();
            showMessage(state.message, value: false);
          case SubmitStatus.idle:
            break;
        }
      },
      child: child,
    );
  }
}
