import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/branches/branch_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/branches/add_closure_page.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

class _Filter {
  bool includePast = false;
}

class _ClosuresCubit extends ListCubit<ClosureModel> {
  final _Filter filter;

  _ClosuresCubit._(this.filter)
    : super(
        fetch:
            () => UserCaseState().branchesUseCase.closures(
              ClosuresQuery(
                page: const PageQuery(pageSize: PageQuery.maxPageSize),
                includePast: filter.includePast,
              ),
            ),
        parse: ClosureModel.fromJson,
      );

  factory _ClosuresCubit() => _ClosuresCubit._(_Filter());
}

/// Temporary closures (`GET business/closures`, `ManageBranchAvailability`):
/// current and upcoming, or with the past ones; add and delete. A closure
/// without a branch covers every branch. Keys unconfirmed (`ClosureModel`).
class ClosuresPage extends StatelessWidget {
  const ClosuresPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _ClosuresCubit(),
      child: const _ClosuresView(),
    );
  }
}

class _ClosuresView extends StatefulWidget {
  const _ClosuresView();

  @override
  State<_ClosuresView> createState() => _ClosuresViewState();
}

class _ClosuresViewState extends State<_ClosuresView> {
  _ClosuresCubit get _cubit => context.read<_ClosuresCubit>();

  Future<void> _delete(ClosureModel closure) async {
    final ok = await confirmAction(
      context,
      title: 'dashboard.closures.delete_title'.tr(),
      body: 'dashboard.closures.delete_confirm'.tr(),
      action: 'dashboard.closures.delete'.tr(),
    );
    if (!ok) return;
    await runListAction(
      () => _cubit.act(
        () => UserCaseState().branchesUseCase.deleteClosure(closure.id!),
      ),
      'dashboard.closures.deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return DashPage(
      title: 'dashboard.closures.title'.tr(),
      onAdd: () async {
        await To(context, const AddClosurePage());
        _cubit.load();
      },
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: DashSwitchRow(
              label: 'dashboard.closures.include_past'.tr(),
              value: _cubit.filter.includePast,
              activeLabel: '',
              inactiveLabel: '',
              onChanged: (value) {
                setState(() => _cubit.filter.includePast = value);
                _cubit.load();
              },
            ),
          ),
          Expanded(
            child: BlocBuilder<_ClosuresCubit, ListState<ClosureModel>>(
              builder:
                  (context, state) => DashListBody<ClosureModel>(
                    state: state,
                    onRefresh: _cubit.load,
                    emptyKey: 'dashboard.closures.empty',
                    itemBuilder:
                        (context, closure) => DashItemCard(
                          icon: LucideIcons.calendarX2,
                          title:
                              closure.branchId == null
                                  ? 'dashboard.closure_form.every_branch'.tr()
                                  : (closure.branchName.isEmpty
                                      ? '#${closure.branchId}'
                                      : closure.branchName.of(lang)),
                          lines: [
                            [
                              if (closure.start != null)
                                formatDateTime(closure.start!),
                              if (closure.end != null)
                                formatDateTime(closure.end!),
                            ].join(' ← '),
                            closure.reason.of(lang),
                          ],
                          actions: [
                            if (closure.id != null)
                              DashItemAction(
                                LucideIcons.trash2,
                                () => _delete(closure),
                                color: Colors.red,
                              ),
                          ],
                        ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
