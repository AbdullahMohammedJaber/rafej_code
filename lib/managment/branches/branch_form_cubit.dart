import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/created_id.dart';
import 'package:rafeg/core/data/response/location/governorate.dart';
import 'package:rafeg/core/domain/usecase/branches/branches_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show LoadStatus, SubmitStatus;

class BranchFormState extends Equatable {
  final LoadStatus areasStatus;
  final List<Governorate> governorates;
  final SubmitStatus submitStatus;
  final String message;

  /// The created branch's id ([createdId]); null when not readable.
  final int? branchId;

  const BranchFormState({
    this.areasStatus = LoadStatus.loading,
    this.governorates = const [],
    this.submitStatus = SubmitStatus.idle,
    this.message = '',
    this.branchId,
  });

  BranchFormState copyWith({
    LoadStatus? areasStatus,
    List<Governorate>? governorates,
    SubmitStatus? submitStatus,
    String? message,
    int? branchId,
  }) {
    return BranchFormState(
      areasStatus: areasStatus ?? this.areasStatus,
      governorates: governorates ?? this.governorates,
      submitStatus: submitStatus ?? this.submitStatus,
      message: message ?? this.message,
      branchId: branchId ?? this.branchId,
    );
  }

  @override
  List<Object?> get props => [
    areasStatus,
    governorates,
    submitStatus,
    message,
    branchId,
  ];
}

/// The add-branch form (`ManageBranches`): loads the areas, then sends
/// `POST business/branches`. The new branch stays closed until its hours are
/// saved, so the page then opens the working hours with [BranchFormState.branchId].
///
/// Editing sends `PUT business/branches/{id}` ([update]) with the form
/// prefilled from `GET business/branches/{id}` (`BranchModel`, unconfirmed
/// keys).
class BranchFormCubit extends Cubit<BranchFormState> {
  final BranchesUseCase _useCase;

  BranchFormCubit({BranchesUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().branchesUseCase,
      super(const BranchFormState()) {
    loadAreas();
  }

  Future<void> loadAreas() async {
    emit(state.copyWith(areasStatus: LoadStatus.loading));
    final result = await _useCase.areas();
    if (isClosed) return;
    emit(
      result.isSuccess
          ? state.copyWith(
            areasStatus: LoadStatus.loaded,
            governorates: result.data,
          )
          : state.copyWith(
            areasStatus: LoadStatus.failed,
            message: _message(result),
          ),
    );
  }

  Future<void> create(BranchRequest request) =>
      _submit(() => _useCase.createBranch(request));

  Future<void> update(int id, BranchRequest request) =>
      _submit(() => _useCase.updateBranch(id, request));

  Future<void> _submit(Future<ApiResult<dynamic>> Function() action) async {
    if (state.submitStatus == SubmitStatus.loading) return;
    emit(state.copyWith(submitStatus: SubmitStatus.loading, message: ''));
    final result = await action();
    if (isClosed) return;
    emit(
      state.copyWith(
        submitStatus:
            result.isSuccess ? SubmitStatus.success : SubmitStatus.failure,
        message: result.isSuccess ? result.messageAsString : _message(result),
        branchId: result.isSuccess ? createdId(result.data) : null,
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
