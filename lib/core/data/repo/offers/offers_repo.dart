import 'package:rafeg/core/data/datasource/offers/offers_data_source.dart';
import 'dart:io';

import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class OffersRepo {
  Future<ApiResult<dynamic>> offers(OffersQuery query);

  Future<ApiResult<dynamic>> offer(int id);

  Future<ApiResult<dynamic>> create(OfferRequest request);

  Future<ApiResult<dynamic>> update(int id, OfferRequest request);

  Future<ApiResult<dynamic>> delete(int id);

  Future<ApiResult<dynamic>> setStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> uploadImage(int id, File file);

  Future<ApiResult<dynamic>> deleteImage(int id);
}

class OffersRepoImpl implements OffersRepo {
  final OffersDataSource _source;

  OffersRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> offers(OffersQuery query) => _source.offers(query);

  @override
  Future<ApiResult<dynamic>> offer(int id) => _source.offer(id);

  @override
  Future<ApiResult<dynamic>> create(OfferRequest request) =>
      _source.create(request);

  @override
  Future<ApiResult<dynamic>> update(int id, OfferRequest request) =>
      _source.update(id, request);

  @override
  Future<ApiResult<dynamic>> delete(int id) => _source.delete(id);

  @override
  Future<ApiResult<dynamic>> setStatus(int id, bool isActive) =>
      _source.setStatus(id, isActive);

  @override
  Future<ApiResult<dynamic>> uploadImage(int id, File file) =>
      _source.uploadImage(id, file);

  @override
  Future<ApiResult<dynamic>> deleteImage(int id) => _source.deleteImage(id);
}
