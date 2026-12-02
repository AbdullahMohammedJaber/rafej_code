import 'dart:io';

import 'package:rafeg/core/data/datasource/catalog/catalog_data_source.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class CatalogRepo {
  Future<ApiResult<dynamic>> categories();

  Future<ApiResult<dynamic>> createCategory(CatalogCategoryRequest request);

  Future<ApiResult<dynamic>> updateCategory(
    int id,
    CatalogCategoryRequest request,
  );

  Future<ApiResult<dynamic>> deleteCategory(int id);

  Future<ApiResult<dynamic>> reorderCategories(SortOrderRequest request);

  Future<ApiResult<dynamic>> updateCategoryStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> items(CatalogItemsQuery query);

  Future<ApiResult<dynamic>> item(int id);

  Future<ApiResult<dynamic>> createItem(CatalogItemRequest request);

  Future<ApiResult<dynamic>> updateItem(int id, CatalogItemRequest request);

  Future<ApiResult<dynamic>> deleteItem(int id);

  Future<ApiResult<dynamic>> reorderItems(SortOrderRequest request);

  Future<ApiResult<dynamic>> updateItemStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> uploadItemImages(int id, List<File> files);

  Future<ApiResult<dynamic>> deleteItemImage(int id, int imageId);

  Future<ApiResult<dynamic>> reorderItemImages(
    int id,
    SortOrderRequest request,
  );
}

class CatalogRepoImpl implements CatalogRepo {
  final CatalogDataSource _source;

  CatalogRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> categories() => _source.categories();

  @override
  Future<ApiResult<dynamic>> createCategory(CatalogCategoryRequest request) =>
      _source.createCategory(request);

  @override
  Future<ApiResult<dynamic>> updateCategory(
    int id,
    CatalogCategoryRequest request,
  ) => _source.updateCategory(id, request);

  @override
  Future<ApiResult<dynamic>> deleteCategory(int id) =>
      _source.deleteCategory(id);

  @override
  Future<ApiResult<dynamic>> reorderCategories(SortOrderRequest request) =>
      _source.reorderCategories(request);

  @override
  Future<ApiResult<dynamic>> updateCategoryStatus(int id, bool isActive) =>
      _source.updateCategoryStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> items(CatalogItemsQuery query) =>
      _source.items(query);

  @override
  Future<ApiResult<dynamic>> item(int id) => _source.item(id);

  @override
  Future<ApiResult<dynamic>> createItem(CatalogItemRequest request) =>
      _source.createItem(request);

  @override
  Future<ApiResult<dynamic>> updateItem(int id, CatalogItemRequest request) =>
      _source.updateItem(id, request);

  @override
  Future<ApiResult<dynamic>> deleteItem(int id) => _source.deleteItem(id);

  @override
  Future<ApiResult<dynamic>> reorderItems(SortOrderRequest request) =>
      _source.reorderItems(request);

  @override
  Future<ApiResult<dynamic>> updateItemStatus(int id, bool isActive) =>
      _source.updateItemStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> uploadItemImages(int id, List<File> files) =>
      _source.uploadItemImages(id, files);

  @override
  Future<ApiResult<dynamic>> deleteItemImage(int id, int imageId) =>
      _source.deleteItemImage(id, imageId);

  @override
  Future<ApiResult<dynamic>> reorderItemImages(
    int id,
    SortOrderRequest request,
  ) => _source.reorderItemImages(id, request);
}
