import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/domain/usecase/branches/branches_use_case.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;

/// Result of a save: the status and the message to show.
typedef ClosureFormState = ({SubmitStatus status, String message});

/// Adds a temporary closure (`POST business/closures`,
/// `ManageBranchAvailability`).
class ClosureFormCubit extends Cubit<ClosureFormState> {
  final BranchesUseCase _useCase;

  ClosureFormCubit({BranchesUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().branchesUseCase,
      super((status: SubmitStatus.idle, message: ''));

  Future<void> create(BranchClosureRequest request) async {
    if (state.status == SubmitStatus.loading) return;
    emit((status: SubmitStatus.loading, message: ''));
    final result = await _useCase.createClosure(request);
    if (isClosed) return;
    if (result.isSuccess) {
      emit((status: SubmitStatus.success, message: result.messageAsString));
    } else {
      emit((
        status: SubmitStatus.failure,
        message:
            result.isNoInternet
                ? 'general.no_internet'.tr()
                : result.messageAsString.isNotEmpty
                ? result.messageAsString
                : 'general.error'.tr(),
      ));
    }
  }
}
