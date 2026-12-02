/// `SubscribeRequest` (Swagger): the plan is picked through one of its
/// prices (one per period), with an optional discount code. Shared by
/// `business/subscription/quote` and `POST business/subscription`.
class SubscribeRequest {
  final int planPriceId;
  final String? discountCode;

  const SubscribeRequest({required this.planPriceId, this.discountCode});

  Map<String, dynamic> toJson() => {
    'planPriceId': planPriceId,
    if (discountCode != null && discountCode!.trim().isNotEmpty)
      'discountCode': discountCode!.trim(),
  };
}

/// `PurchaseAddOnRequest` (Swagger): `units` 1–50.
class PurchaseAddOnRequest {
  static const int maxUnits = 50;

  final int addOnId;
  final int units;

  const PurchaseAddOnRequest({required this.addOnId, this.units = 1});

  Map<String, dynamic> toJson() => {
    'addOnId': addOnId,
    'units': units.clamp(1, maxUnits),
  };
}
