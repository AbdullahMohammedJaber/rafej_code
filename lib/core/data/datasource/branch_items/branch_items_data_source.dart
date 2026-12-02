import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// The services' actual price and availability in one branch
/// (`business/branches/{branchId}/items/*`). No response shape is
/// documented: the list returns the raw `data`.
/// TODO: a model for the branch items page, from a real sample.
abstract class BranchItemsDataSource {
  Future<ApiResult<dynamic>> items(int branchId, BranchItemsQuery query);

  Future<ApiResult<dynamic>> setPrice(int branchId, int itemId, double? price);

  Future<ApiResult<dynamic>> setAvailability(
    int branchId,
    int itemId,
    AvailabilityRequest request,
  );

  Future<ApiResult<dynamic>> setBulkAvailability(
    int branchId,
    AvailabilityRequest request,
  );
}

class BranchItemsDataSourceImpl implements BranchItemsDataSource {
  final RawApi _api;

  const BranchItemsDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> items(int branchId, BranchItemsQuery query) =>
      _api.send(
        'GET',
        ApiService.branchItems,
        params: {'branchId': branchId},
        query: query.toQuery(),
      );

  /// [price] null = back to the base price (sent as an explicit null).
  @override
  Future<ApiResult<dynamic>> setPrice(
    int branchId,
    int itemId,
    double? price,
  ) => _api.send(
    'PUT',
    ApiService.branchItemPrice,
    params: {'branchId': branchId, 'itemId': itemId},
    data: {'priceOverride': price},
  );

  @override
  Future<ApiResult<dynamic>> setAvailability(
    int branchId,
    int itemId,
    AvailabilityRequest request,
  ) => _api.send(
    'PATCH',
    ApiService.branchItemAvailability,
    params: {'branchId': branchId, 'itemId': itemId},
    data: request.toJson(),
  );

  @override
  Future<ApiResult<dynamic>> setBulkAvailability(
    int branchId,
    AvailabilityRequest request,
  ) => _api.send(
    'PATCH',
    ApiService.branchItemsAvailability,
    params: {'branchId': branchId},
    data: request.toJson(),
  );
}
