import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';

/// The services from `GET business/catalog/items` (first page of 100),
/// parsed by [ServiceModel.fromJson] (keys unconfirmed).
class ServicesCubit extends ListCubit<ServiceModel> {
  ServicesCubit()
    : super(
        fetch:
            () => UserCaseState().catalogUseCase.items(
              const CatalogItemsQuery(
                page: PageQuery(pageSize: PageQuery.maxPageSize),
              ),
            ),
        parse: ServiceModel.fromJson,
      );

  /// Hide or show (`ManageCatalog`).
  Future<({bool ok, String message})> setActive(
    ServiceModel service,
    bool active,
  ) => act(
    () => UserCaseState().catalogUseCase.updateItemStatus(service.id!, active),
  );

  /// Refused while the service is in an active offer.
  Future<({bool ok, String message})> delete(ServiceModel service) =>
      act(() => UserCaseState().catalogUseCase.deleteItem(service.id!));
}
