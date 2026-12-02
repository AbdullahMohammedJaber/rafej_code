import 'package:rafeg/core/data/repo/subscription/subscription_repo.dart';
import 'package:rafeg/core/data/request/subscription/subscription_request.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/server/result.dart';

/// Subscription & add-ons (guide section 9): every call `ManageSubscription`
/// except `limits` (`BusinessMember`) and payments / receipts (the payer).
class SubscriptionUseCase {
  final SubscriptionRepo _repo;

  SubscriptionUseCase(this._repo);

  Future<ApiResult<dynamic>> plans() => _repo.plans();

  Future<ApiResult<dynamic>> discounts() => _repo.discounts();

  Future<ApiResult<dynamic>> subscription() => _repo.subscription();

  Future<ApiResult<dynamic>> history(PageQuery query) => _repo.history(query);

  /// The price exactly as subscribing will charge it. Never compute it in
  /// the app.
  Future<ApiResult<dynamic>> quote(SubscribeRequest request) =>
      _repo.quote(request);

  Future<ApiResult<dynamic>> subscribe(SubscribeRequest request) =>
      _repo.subscribe(request);

  Future<ApiResult<dynamic>> cancelScheduled() => _repo.cancelScheduled();

  Future<ApiResult<dynamic>> addOns() => _repo.addOns();

  Future<ApiResult<dynamic>> buyAddOn(PurchaseAddOnRequest request) =>
      _repo.buyAddOn(request);

  Future<ApiResult<dynamic>> limits() => _repo.limits();

  Future<ApiResult<dynamic>> payment(int id) => _repo.payment(id);

  Future<ApiResult<dynamic>> receipt(String receiptNumber) =>
      _repo.receipt(receiptNumber);
}
