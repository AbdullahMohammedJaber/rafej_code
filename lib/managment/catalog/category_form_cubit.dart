import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/domain/usecase/catalog/catalog_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;

/// Result of a save: the status and the message to show.
typedef CategoryFormState = ({SubmitStatus status, String message});

/// Adds a catalog category (`POST business/catalog/categories`, Form,
/// `ManageCatalog`) or edits one ([update], `PUT {id}`, Form).
class CategoryFormCubit extends Cubit<CategoryFormState> {
  final CatalogUseCase _useCase;

  CategoryFormCubit({CatalogUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().catalogUseCase,
      super((status: SubmitStatus.idle, message: ''));

  Future<void> create(CatalogCategoryRequest request) =>
      _save(() => _useCase.createCategory(request));

  Future<void> update(int id, CatalogCategoryRequest request) =>
      _save(() => _useCase.updateCategory(id, request));

  Future<void> _save(Future<ApiResult<dynamic>> Function() action) async {
    if (state.status == SubmitStatus.loading) return;
    emit((status: SubmitStatus.loading, message: ''));
    final result = await action();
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
