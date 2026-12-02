import 'dart:io';

import 'package:rafeg/core/data/datasource/ads/ads_data_source.dart';
import 'package:rafeg/core/data/request/ads/ad_request.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Ads (guide section 13): reads `BusinessMember`, every change
/// `ManageAds`. The business writes the ad, sends it for review, pays after
/// approval (same payment flow as the subscription), and it shows in the
/// WhatsApp bot's results. The buttons follow the details' `canEdit`,
/// `canSubmit`, `canDelete`, `canPay`, `canRequestRevision`: never computed
/// in the app.
class AdsUseCase {
  final AdsDataSource _source;

  AdsUseCase(this._source);

  Future<ApiResult<dynamic>> packages() => _source.packages();

  Future<ApiResult<dynamic>> ads(AdsQuery query) => _source.ads(query);

  Future<ApiResult<dynamic>> ad(int id) => _source.ad(id);

  Future<ApiResult<dynamic>> create(AdRequest request) =>
      _source.create(request);

  Future<ApiResult<dynamic>> update(int id, AdRequest request) =>
      _source.update(id, request);

  Future<ApiResult<dynamic>> delete(int id) => _source.delete(id);

  Future<ApiResult<dynamic>> submit(int id) => _source.submit(id);

  Future<ApiResult<dynamic>> withdraw(int id) => _source.withdraw(id);

  Future<ApiResult<dynamic>> addImage(int id, File file) =>
      _source.addImage(id, file);

  Future<ApiResult<dynamic>> deleteImage(int id, int imageId) =>
      _source.deleteImage(id, imageId);

  Future<ApiResult<dynamic>> orderImages(int id, List<int> imageIds) =>
      _source.orderImages(id, imageIds);

  Future<ApiResult<dynamic>> pay(int id, {int? packagePriceId}) =>
      _source.pay(id, packagePriceId: packagePriceId);

  Future<ApiResult<dynamic>> requestRevision(int id, AdRequest request) =>
      _source.requestRevision(id, request);

  Future<ApiResult<dynamic>> cancelRevision(int id) =>
      _source.cancelRevision(id);

  Future<ApiResult<dynamic>> stats(int id, ReportQuery query) =>
      _source.stats(id, query);
}
