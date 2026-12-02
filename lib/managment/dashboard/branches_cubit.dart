import 'package:rafeg/core/data/response/dashboard/branch_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';

/// The business's branches from `GET business/branches` (a branch employee
/// sees only theirs). Parsed by [BranchModel.fromJson] (keys unconfirmed).
class BranchesCubit extends ListCubit<BranchModel> {
  BranchesCubit()
    : super(
        fetch: UserCaseState().branchesUseCase.branches,
        parse: BranchModel.fromJson,
      );

  /// Open or close the branch now (`ManageBranchAvailability`).
  Future<({bool ok, String message})> setOpen(
    BranchModel branch,
    bool open,
  ) => act(
    () => UserCaseState().branchesUseCase.updateBranchStatus(branch.id!, open),
  );

  /// Only when no employee is linked to it (`ManageBranches`).
  Future<({bool ok, String message})> delete(BranchModel branch) =>
      act(() => UserCaseState().branchesUseCase.deleteBranch(branch.id!));
}
