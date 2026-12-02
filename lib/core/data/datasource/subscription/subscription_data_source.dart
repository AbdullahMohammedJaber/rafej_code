import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/subscription/subscription_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// Subscription, add-ons, limits, payments and receipts. No response shape
/// is documented: reads return the raw `data`, parsed by the tolerant models
/// in `core/data/response/subscription/` (keys unconfirmed).
abstract class SubscriptionDataSource {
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

class SubscriptionDataSourceImpl implements SubscriptionDataSource {
  /// This app is the service provider's only.
  static const _businessType = {'businessType': 'ServiceProvider'};

  final RawApi _api;

  const SubscriptionDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> plans() =>
      _api.send('GET', ApiService.plans, query: _businessType);

  @override
  Future<ApiResult<dynamic>> discounts() =>
      _api.send('GET', ApiService.discounts, query: _businessType);

  @override
  Future<ApiResult<dynamic>> subscription() =>
      _api.send('GET', ApiService.subscription);

  @override
  Future<ApiResult<dynamic>> history(PageQuery query) =>
      _api.send('GET', ApiService.subscriptionHistory, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> quote(SubscribeRequest request) =>
      _api.send('POST', ApiService.subscriptionQuote, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> subscribe(SubscribeRequest request) =>
      _api.send('POST', ApiService.subscription, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> cancelScheduled() =>
      _api.send('DELETE', ApiService.subscriptionScheduled);

  @override
  Future<ApiResult<dynamic>> addOns() =>
      _api.send('GET', ApiService.businessAddOns);

  @override
  Future<ApiResult<dynamic>> buyAddOn(PurchaseAddOnRequest request) =>
      _api.send('POST', ApiService.businessAddOns, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> limits() => _api.send('GET', ApiService.limits);

  @override
  Future<ApiResult<dynamic>> payment(int id) =>
      _api.send('GET', ApiService.paymentDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> receipt(String receiptNumber) => _api.send(
    'GET',
    ApiService.receiptDetails,
    params: {'receiptNumber': receiptNumber},
  );
}
