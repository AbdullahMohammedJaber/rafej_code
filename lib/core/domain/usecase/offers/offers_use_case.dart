import 'package:rafeg/core/data/repo/offers/offers_repo.dart';
import 'dart:io';

import 'package:rafeg/core/data/request/offers/offer_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Offers: reads need `BusinessMember`, changes `ManageOffers`.
class OffersUseCase {
  final OffersRepo _repo;

  OffersUseCase(this._repo);

  Future<ApiResult<dynamic>> offers(OffersQuery query) => _repo.offers(query);

  Future<ApiResult<dynamic>> offer(int id) => _repo.offer(id);

  Future<ApiResult<dynamic>> create(OfferRequest request) =>
      _repo.create(request);

  Future<ApiResult<dynamic>> update(int id, OfferRequest request) =>
      _repo.update(id, request);

  Future<ApiResult<dynamic>> delete(int id) => _repo.delete(id);

  Future<ApiResult<dynamic>> setStatus(int id, bool isActive) =>
      _repo.setStatus(id, isActive);

  Future<ApiResult<dynamic>> uploadImage(int id, File file) =>
      _repo.uploadImage(id, file);

  Future<ApiResult<dynamic>> deleteImage(int id) => _repo.deleteImage(id);
}
