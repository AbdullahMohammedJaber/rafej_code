import 'dart:io';

import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/ads/ad_request.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/ads/*` (guide section 13). No response shape is documented:
/// reads return the raw `data` (`AdModel`, keys unconfirmed).
class AdsDataSource {
  final RawApi _api;

  const AdsDataSource(this._api);

  Future<ApiResult<dynamic>> packages() =>
      _api.send('GET', ApiService.adPackages);

  Future<ApiResult<dynamic>> ads(AdsQuery query) =>
      _api.send('GET', ApiService.ads, query: query.toQuery());

  Future<ApiResult<dynamic>> ad(int id) =>
      _api.send('GET', ApiService.adDetails, params: {'id': id});

  Future<ApiResult<dynamic>> create(AdRequest request) =>
      _api.send('POST', ApiService.ads, data: request.toJson());

  Future<ApiResult<dynamic>> update(int id, AdRequest request) => _api.send(
    'PUT',
    ApiService.adDetails,
    params: {'id': id},
    data: request.toJson(),
  );

  Future<ApiResult<dynamic>> delete(int id) =>
      _api.send('DELETE', ApiService.adDetails, params: {'id': id});

  Future<ApiResult<dynamic>> submit(int id) =>
      _api.send('POST', ApiService.adSubmit, params: {'id': id});

  Future<ApiResult<dynamic>> withdraw(int id) =>
      _api.send('POST', ApiService.adWithdraw, params: {'id': id});

  Future<ApiResult<dynamic>> addImage(int id, File file) => _api.send(
    'POST',
    ApiService.adImages,
    params: {'id': id},
    data: {'File': file},
    isMultipart: true,
  );

  Future<ApiResult<dynamic>> deleteImage(int id, int imageId) => _api.send(
    'DELETE',
    ApiService.adImageDetails,
    params: {'id': id, 'imageId': imageId},
  );

  Future<ApiResult<dynamic>> orderImages(int id, List<int> imageIds) =>
      _api.send(
        'PUT',
        ApiService.adImagesOrder,
        params: {'id': id},
        data: {'imageIds': imageIds},
      );

  Future<ApiResult<dynamic>> pay(int id, {int? packagePriceId}) => _api.send(
    'POST',
    ApiService.adPay,
    params: {'id': id},
    data: {'adPackagePriceId': packagePriceId},
  );

  Future<ApiResult<dynamic>> requestRevision(int id, AdRequest request) =>
      _api.send(
        'POST',
        ApiService.adRevision,
        params: {'id': id},
        data: request.toJson(withPackage: false),
      );

  Future<ApiResult<dynamic>> cancelRevision(int id) =>
      _api.send('DELETE', ApiService.adRevision, params: {'id': id});

  Future<ApiResult<dynamic>> stats(int id, ReportQuery query) => _api.send(
    'GET',
    ApiService.adStats,
    params: {'id': id},
    query: query.toQuery(),
  );
}
