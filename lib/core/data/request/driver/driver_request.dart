// Driver requests, as in Swagger (`SetDriverOnlineRequest`,
// `DriverLocationRequest`, `DriverCancelRequest`).

/// `PUT driver/status`: the location is required to go online.
class DriverStatusRequest {
  final bool isOnline;
  final double? latitude;
  final double? longitude;

  const DriverStatusRequest({
    required this.isOnline,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() => {
    'isOnline': isOnline,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
  };
}

/// `POST driver/location` and the body of every delivery step.
class DriverLocationRequest {
  final double latitude;
  final double longitude;

  const DriverLocationRequest({
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };
}

/// `POST driver/deliveries/{orderId}/cancel`: before pickup only; the reason
/// is required (1–300).
class DriverCancelRequest {
  final String reason;
  final double latitude;
  final double longitude;

  const DriverCancelRequest({
    required this.reason,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() => {
    'reason': reason,
    'latitude': latitude,
    'longitude': longitude,
  };
}
