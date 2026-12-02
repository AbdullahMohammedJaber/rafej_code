import 'package:rafeg/core/data/datasource/subscription/subscription_data_source.dart';
import 'package:rafeg/core/data/request/subscription/subscription_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/result.dart';

abstract class SubscriptionRepo {
  Future<ApiResult<dynamic>> plans();

  Future<ApiResult<dynamic>> discounts();

  Future<ApiResult<dynamic>> subscription();

  Future<ApiResult<dynamic>> history(PageQuery query);

  Future<ApiResult<dynamic>> quote(SubscribeRequest request);

  Future<ApiResult<dynamic>> subscribe(SubscribeRequest request);

  Future<ApiResult<dynamic>> cancelScheduled();

  Future<ApiResult<dynamic>> addOns();

  Future<ApiResult<dynamic>> buyAddOn(PurchaseAddOnRequest request);

  Future<ApiResult<dynamic>> limits();

  Future<ApiResult<dynamic>> payment(int id);

  Future<ApiResult<dynamic>> receipt(String receiptNumber);
}

class SubscriptionRepoImpl implements SubscriptionRepo {
  final SubscriptionDataSource _source;

  SubscriptionRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> plans() => _source.plans();

  @override
  Future<ApiResult<dynamic>> discounts() => _source.discounts();

  @override
  Future<ApiResult<dynamic>> subscription() => _source.subscription();

  @override
  Future<ApiResult<dynamic>> history(PageQuery query) => _source.history(query);

  @override
  Future<ApiResult<dynamic>> quote(SubscribeRequest request) =>
      _source.quote(request);

  @override
  Future<ApiResult<dynamic>> subscribe(SubscribeRequest request) =>
      _source.subscribe(request);

  @override
  Future<ApiResult<dynamic>> cancelScheduled() => _source.cancelScheduled();

  @override
  Future<ApiResult<dynamic>> addOns() => _source.addOns();

  @override
  Future<ApiResult<dynamic>> buyAddOn(PurchaseAddOnRequest request) =>
      _source.buyAddOn(request);

  @override
  Future<ApiResult<dynamic>> limits() => _source.limits();

  @override
  Future<ApiResult<dynamic>> payment(int id) => _source.payment(id);

  @override
  Future<ApiResult<dynamic>> receipt(String receiptNumber) =>
      _source.receipt(receiptNumber);
}
