import 'package:rafeg/core/data/repo/branch_items/branch_items_repo.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Per-branch price (`ManageCatalog`) and availability
/// (`ManageBranchAvailability`) of the services.
class BranchItemsUseCase {
  final BranchItemsRepo _repo;

  BranchItemsUseCase(this._repo);

  Future<ApiResult<dynamic>> items(int branchId, BranchItemsQuery query) =>
      _repo.items(branchId, query);

  Future<ApiResult<dynamic>> setPrice(
    int branchId,
    int itemId,
    double? price,
  ) => _repo.setPrice(branchId, itemId, price);

  Future<ApiResult<dynamic>> setAvailability(
    int branchId,
    int itemId,
    AvailabilityRequest request,
  ) => _repo.setAvailability(branchId, itemId, request);

  Future<ApiResult<dynamic>> setBulkAvailability(
    int branchId,
    AvailabilityRequest request,
  ) => _repo.setBulkAvailability(branchId, request);
}
