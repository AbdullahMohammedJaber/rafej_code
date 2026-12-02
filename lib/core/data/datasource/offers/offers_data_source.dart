import 'dart:io';

import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/offers/*`. No response shape is documented: reads return the
/// raw `data`.
/// TODO: models for the offers page and the full offer, from real samples.
abstract class OffersDataSource {
  Future<ApiResult<dynamic>> offers(OffersQuery query);

  Future<ApiResult<dynamic>> offer(int id);

  Future<ApiResult<dynamic>> create(OfferRequest request);

  Future<ApiResult<dynamic>> update(int id, OfferRequest request);

  Future<ApiResult<dynamic>> delete(int id);

  Future<ApiResult<dynamic>> setStatus(int id, bool isActive);

  Future<ApiResult<dynamic>> uploadImage(int id, File file);

  Future<ApiResult<dynamic>> deleteImage(int id);
}

class OffersDataSourceImpl implements OffersDataSource {
  final RawApi _api;

  const OffersDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> offers(OffersQuery query) =>
      _api.send('GET', ApiService.offers, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> offer(int id) =>
      _api.send('GET', ApiService.offerDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> create(OfferRequest request) =>
      _api.send('POST', ApiService.offers, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> update(int id, OfferRequest request) => _api.send(
    'PUT',
    ApiService.offerDetails,
    params: {'id': id},
    data: request.toJson(),
  );

  @override
  Future<ApiResult<dynamic>> delete(int id) =>
      _api.send('DELETE', ApiService.offerDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> setStatus(int id, bool isActive) => _api.send(
    'PATCH',
    ApiService.offerStatus,
    params: {'id': id},
    data: {'isActive': isActive},
  );

  @override
  Future<ApiResult<dynamic>> uploadImage(int id, File file) => _api.send(
    'POST',
    ApiService.offerImage,
    params: {'id': id},
    data: {'File': file},
    isMultipart: true,
  );

  @override
  Future<ApiResult<dynamic>> deleteImage(int id) =>
      _api.send('DELETE', ApiService.offerImage, params: {'id': id});
}
