import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/notification_preference.dart';
import 'package:rafeg/core/domain/usecase/notifications/notifications_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';

enum PreferencesStatus { loading, loaded, failed }

class NotificationSettingsState extends Equatable {
  final PreferencesStatus status;
  final List<NotificationPreference> items;
  final String message;

  const NotificationSettingsState({
    this.status = PreferencesStatus.loading,
    this.items = const [],
    this.message = '',
  });

  NotificationSettingsState copyWith({
    PreferencesStatus? status,
    List<NotificationPreference>? items,
    String? message,
  }) {
    return NotificationSettingsState(
      status: status ?? this.status,
      items: items ?? this.items,
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [status, items, message];
}

/// `GET / PUT notifications/preferences`: each switch sends its own change at
/// once and is put back if the backend refuses it.
class NotificationSettingsCubit extends Cubit<NotificationSettingsState> {
  final NotificationsUseCase _useCase;

  NotificationSettingsCubit({NotificationsUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().notificationsUseCase,
      super(const NotificationSettingsState()) {
    load();
  }

  Future<void> load() async {
    emit(state.copyWith(status: PreferencesStatus.loading));
    final result = await _useCase.preferences();
    if (isClosed) return;
    emit(
      result.isSuccess
          ? state.copyWith(status: PreferencesStatus.loaded, items: result.data)
          : state.copyWith(
            status: PreferencesStatus.failed,
            message: _message(result),
          ),
    );
  }

  /// Returns the message to show (the backend's on success, if any) and
  /// whether it was a success.
  Future<(String, bool)?> toggle(
    NotificationPreference preference,
    String channel,
    bool isEnabled,
  ) async {
    if (preference.isMandatory) return null;
    _replace(preference.withChannel(channel, isEnabled));
    final result = await _useCase.updatePreferences(
      UpdatePreferencesRequest([
        PreferenceChange(
          eventType: preference.eventType,
          channel: channel,
          isEnabled: isEnabled,
        ),
      ]),
    );
    if (isClosed) return null;
    if (result.isSuccess) {
      final message = result.messageAsString;
      return message.isEmpty ? null : (message, true);
    }
    _replace(preference);
    if (result.statusCode == 409) load();
    return (_message(result), false);
  }

  void _replace(NotificationPreference value) {
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            item.eventType == value.eventType ? value : item,
        ],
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
