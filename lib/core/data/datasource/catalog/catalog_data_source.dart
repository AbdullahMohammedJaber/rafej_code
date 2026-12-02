import 'dart:io';

import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/catalog/*` (guide section 10): for a service provider the
/// catalog items are its services.
///
/// Swagger documents no response shape. Until real samples arrive (from the
/// debug log), the reads return the envelope's raw `data` and nothing parses
/// it.
/// TODO: models for the category tree, the items page, the full item and the
/// created item's id, from real samples.
abstract class CatalogDataSource {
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

class CatalogDataSourceImpl implements CatalogDataSource {
  final DioClient _client;

  CatalogDataSourceImpl(this._client);

  /// The envelope's `data`, unparsed.
  static dynamic _data(dynamic json) => json is Map ? json['data'] : json;

  Future<ApiResult<dynamic>> _send(
    String method,
    String endpoint, {
    Map<String, Object> params = const {},
    dynamic data,
    Map<String, dynamic>? query,
    bool isMultipart = false,
  }) {
    return _client.request<dynamic>(
      path: params.isEmpty ? endpoint : ApiService.path(endpoint, params),
      method: method,
      data: data,
      queryParameters: query,
      isMultipart: isMultipart,
      converter: _data,
      debugLogLabel: endpoint,
    );
  }

  @override
  Future<ApiResult<dynamic>> categories() =>
      _send('GET', ApiService.catalogCategories);

  @override
  Future<ApiResult<dynamic>> createCategory(CatalogCategoryRequest request) =>
      _send(
        'POST',
        ApiService.catalogCategories,
        data: request.toForm(),
        isMultipart: true,
      );

  @override
  Future<ApiResult<dynamic>> updateCategory(
    int id,
    CatalogCategoryRequest request,
  ) => _send(
    'PUT',
    ApiService.catalogCategoryDetails,
    params: {'id': id},
    data: request.toForm(),
    isMultipart: true,
  );

  @override
  Future<ApiResult<dynamic>> deleteCategory(int id) =>
      _send('DELETE', ApiService.catalogCategoryDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> reorderCategories(SortOrderRequest request) =>
      _send('PUT', ApiService.catalogCategoriesOrder, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> updateCategoryStatus(int id, bool isActive) =>
      _send(
        'PATCH',
        ApiService.catalogCategoryStatus,
        params: {'id': id},
        data: {'isActive': isActive},
      );

  @override
  Future<ApiResult<dynamic>> items(CatalogItemsQuery query) =>
      _send('GET', ApiService.catalogItems, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> item(int id) =>
      _send('GET', ApiService.catalogItemDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> createItem(CatalogItemRequest request) =>
      _send('POST', ApiService.catalogItems, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> updateItem(int id, CatalogItemRequest request) =>
      _send(
        'PUT',
        ApiService.catalogItemDetails,
        params: {'id': id},
        data: request.toJson(),
      );

  @override
  Future<ApiResult<dynamic>> deleteItem(int id) =>
      _send('DELETE', ApiService.catalogItemDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> reorderItems(SortOrderRequest request) =>
      _send('PUT', ApiService.catalogItemsOrder, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> updateItemStatus(int id, bool isActive) => _send(
    'PATCH',
    ApiService.catalogItemStatus,
    params: {'id': id},
    data: {'isActive': isActive},
  );

  @override
  Future<ApiResult<dynamic>> uploadItemImages(int id, List<File> files) =>
      _send(
        'POST',
        ApiService.catalogItemImages,
        params: {'id': id},
        data: {'Files': files},
        isMultipart: true,
      );

  @override
  Future<ApiResult<dynamic>> deleteItemImage(int id, int imageId) => _send(
    'DELETE',
    ApiService.catalogItemImageDetails,
    params: {'id': id, 'imageId': imageId},
  );

  @override
  Future<ApiResult<dynamic>> reorderItemImages(
    int id,
    SortOrderRequest request,
  ) => _send(
    'PUT',
    ApiService.catalogItemImagesOrder,
    params: {'id': id},
    data: request.toJson(),
  );
}
