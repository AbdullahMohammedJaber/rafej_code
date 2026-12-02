import 'dart:io';

import 'package:rafeg/core/data/repo/catalog/catalog_repo.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/result.dart';

/// The services (the business's catalog: categories + items). Reads need
/// `BusinessMember`, every change `ManageCatalog` (`HelperAuth.can`).
class CatalogUseCase {
  final CatalogRepo _repo;

  CatalogUseCase(this._repo);

  Future<ApiResult<dynamic>> categories() => _repo.categories();

  Future<ApiResult<dynamic>> createCategory(CatalogCategoryRequest request) =>
      _repo.createCategory(request);

  Future<ApiResult<dynamic>> updateCategory(
    int id,
    CatalogCategoryRequest request,
  ) => _repo.updateCategory(id, request);

  Future<ApiResult<dynamic>> deleteCategory(int id) => _repo.deleteCategory(id);

  Future<ApiResult<dynamic>> reorderCategories(List<int> ids) =>
      _repo.reorderCategories(SortOrderRequest(ids));

  Future<ApiResult<dynamic>> updateCategoryStatus(int id, bool isActive) =>
      _repo.updateCategoryStatus(id, isActive);

  Future<ApiResult<dynamic>> items([
    CatalogItemsQuery query = const CatalogItemsQuery(),
  ]) => _repo.items(query);

  Future<ApiResult<dynamic>> item(int id) => _repo.item(id);

  Future<ApiResult<dynamic>> createItem(CatalogItemRequest request) =>
      _repo.createItem(request);

  Future<ApiResult<dynamic>> updateItem(int id, CatalogItemRequest request) =>
      _repo.updateItem(id, request);

  Future<ApiResult<dynamic>> deleteItem(int id) => _repo.deleteItem(id);

  Future<ApiResult<dynamic>> reorderItems(List<int> ids) =>
      _repo.reorderItems(SortOrderRequest(ids));

  Future<ApiResult<dynamic>> updateItemStatus(int id, bool isActive) =>
      _repo.updateItemStatus(id, isActive);

  Future<ApiResult<dynamic>> uploadItemImages(int id, List<File> files) =>
      _repo.uploadItemImages(id, files);

  Future<ApiResult<dynamic>> deleteItemImage(int id, int imageId) =>
      _repo.deleteItemImage(id, imageId);

  /// [imageIds] in their new order; the first becomes the main image.
  Future<ApiResult<dynamic>> reorderItemImages(int id, List<int> imageIds) =>
      _repo.reorderItemImages(id, SortOrderRequest(imageIds));
}
