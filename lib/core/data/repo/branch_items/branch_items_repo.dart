import 'package:rafeg/core/data/datasource/branch_items/branch_items_data_source.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class BranchItemsRepo {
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

class BranchItemsRepoImpl implements BranchItemsRepo {
  final BranchItemsDataSource _source;

  BranchItemsRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> items(int branchId, BranchItemsQuery query) =>
      _source.items(branchId, query);

  @override
  Future<ApiResult<dynamic>> setPrice(
    int branchId,
    int itemId,
    double? price,
  ) => _source.setPrice(branchId, itemId, price);

  @override
  Future<ApiResult<dynamic>> setAvailability(
    int branchId,
    int itemId,
    AvailabilityRequest request,
  ) => _source.setAvailability(branchId, itemId, request);

  @override
  Future<ApiResult<dynamic>> setBulkAvailability(
    int branchId,
    AvailabilityRequest request,
  ) => _source.setBulkAvailability(branchId, request);
}
