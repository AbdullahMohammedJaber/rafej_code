import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/data/response/created_id.dart';
import 'package:rafeg/core/domain/usecase/catalog/catalog_use_case.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;

/// Result of a save: the status, the message to show and, on success, a
/// warning when the item was saved but its images weren't, and the new
/// item's id ([createdId]; null when unreadable).
typedef ServiceFormState =
    ({SubmitStatus status, String message, String warning, int? itemId});

/// Adds a service (`POST business/catalog/items`, `ManageCatalog`), then
/// uploads its images (`POST business/catalog/items/{id}/images`; the first
/// becomes the main image).
///
/// Editing ([update]) sends `PUT business/catalog/items/{id}` (groups and
/// options with an `id` are edited, new ones added, missing ones deleted),
/// then uploads the newly added images.
class ServiceFormCubit extends Cubit<ServiceFormState> {
  final CatalogUseCase _useCase;

  ServiceFormCubit({CatalogUseCase? useCase})
    : _useCase = useCase ?? UserCaseState().catalogUseCase,
      super((
        status: SubmitStatus.idle,
        message: '',
        warning: '',
        itemId: null,
      ));

  Future<void> create(CatalogItemRequest request, List<File> images) =>
      _save(() => _useCase.createItem(request), images);

  Future<void> update(int id, CatalogItemRequest request, List<File> images) =>
      _save(() => _useCase.updateItem(id, request), images, id: id);

  Future<void> _save(
    Future<ApiResult<dynamic>> Function() action,
    List<File> images, {
    int? id,
  }) async {
    if (state.status == SubmitStatus.loading) return;
    emit((
      status: SubmitStatus.loading,
      message: '',
      warning: '',
      itemId: null,
    ));
    final result = await action();
    if (isClosed) return;
    if (!result.isSuccess) {
      emit((
        status: SubmitStatus.failure,
        message: _message(result),
        warning: '',
        itemId: null,
      ));
      return;
    }

    var warning = '';
    final itemId = id ?? createdId(result.data);
    if (images.isNotEmpty) {
      if (itemId == null) {
        warning = 'provider.service_form.images_later'.tr();
      } else {
        final upload = await _useCase.uploadItemImages(itemId, images);
        if (isClosed) return;
        if (!upload.isSuccess) {
          warning =
              '${'provider.service_form.images_failed'.tr()}\n${_message(upload)}';
        }
      }
    }
    emit((
      status: SubmitStatus.success,
      message: result.messageAsString,
      warning: warning,
      itemId: itemId,
    ));
  }

  String _message(ApiResult<dynamic> result) {
    if (result.isNoInternet) return 'general.no_internet'.tr();
    return result.messageAsString.isNotEmpty
        ? result.messageAsString
        : 'general.error'.tr();
  }
}
