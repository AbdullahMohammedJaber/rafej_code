import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/registration/business_registration_request.dart';
import 'package:rafeg/core/data/response/registration/platform_category.dart';
import 'package:rafeg/core/domain/usecase/registration/registration_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';

enum LoadStatus { loading, loaded, failed }

enum SubmitStatus { idle, loading, success, failure }

class RegistrationState extends Equatable {
  final LoadStatus categoriesStatus;
  final List<PlatformCategory> categories;
  final SubmitStatus submitStatus;
  final String message;

  const RegistrationState({
    this.categoriesStatus = LoadStatus.loading,
    this.categories = const [],
    this.submitStatus = SubmitStatus.idle,
    this.message = '',
  });

  RegistrationState copyWith({
    LoadStatus? categoriesStatus,
    List<PlatformCategory>? categories,
    SubmitStatus? submitStatus,
    String? message,
  }) {
    return RegistrationState(
      categoriesStatus: categoriesStatus ?? this.categoriesStatus,
      categories: categories ?? this.categories,
      submitStatus: submitStatus ?? this.submitStatus,
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    categoriesStatus,
    categories,
    submitStatus,
    message,
  ];
}

/// The service-provider registration form: loads the categories, then sends
/// the form. A success has already saved the session (the owner is signed
/// in).
class RegistrationCubit extends Cubit<RegistrationState> {
  final RegistrationUseCase _useCase;

  RegistrationCubit({RegistrationUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().registrationUseCase,
      super(const RegistrationState()) {
    loadCategories();
  }

  Future<void> loadCategories() async {
    emit(state.copyWith(categoriesStatus: LoadStatus.loading));
    final result = await _useCase.serviceProviderCategories();
    if (isClosed) return;
    emit(
      result.isSuccess
          ? state.copyWith(
            categoriesStatus: LoadStatus.loaded,
            categories: result.data,
          )
          : state.copyWith(
            categoriesStatus: LoadStatus.failed,
            message: _message(result),
          ),
    );
  }

  Future<void> register(BusinessRegistrationRequest request) async {
    if (state.submitStatus == SubmitStatus.loading) return;
    emit(state.copyWith(submitStatus: SubmitStatus.loading, message: ''));
    final result = await _useCase.register(request);
    if (isClosed) return;
    emit(
      state.copyWith(
        submitStatus:
            result.isSuccess ? SubmitStatus.success : SubmitStatus.failure,
        message: result.isSuccess ? result.messageAsString : _message(result),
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
