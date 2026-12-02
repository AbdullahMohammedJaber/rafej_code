import 'package:rafeg/core/data/request/staff/staff_request.dart';
import 'package:rafeg/core/data/response/dashboard/employee_model.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';

/// The team accounts from `GET business/staff` (`ManageStaff`; a branch
/// manager sees only their branch), parsed by [EmployeeModel.fromJson]
/// (keys unconfirmed).
class TeamCubit extends ListCubit<EmployeeModel> {
  TeamCubit()
    : super(
        fetch:
            () => UserCaseState().staffUseCase.members(
              const StaffQuery(
                page: PageQuery(pageSize: PageQuery.maxPageSize),
              ),
            ),
        parse: EmployeeModel.fromJson,
      );

  /// Stop (takes effect at once) or resume the membership.
  Future<({bool ok, String message})> setActive(
    EmployeeModel member,
    bool active,
  ) => act(
    () => UserCaseState().staffUseCase.setMemberStatus(member.id!, active),
  );

  /// Removes the member from the business (their account stays).
  Future<({bool ok, String message})> remove(EmployeeModel member) =>
      act(() => UserCaseState().staffUseCase.removeMember(member.id!));
}
