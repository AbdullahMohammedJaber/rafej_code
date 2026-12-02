import 'package:easy_localization/easy_localization.dart';
import 'package:rafeg/core/data/response/json_read.dart';

// `driver/me` is CONFIRMED (real sample, 2026-11-30). The offer and the
// delivery are still UNCONFIRMED: the test driver had none, so those models
// try the field names the guide uses (`assignmentId`, `expiresAt`,
// `distanceToBranchKm`, `deliveryDistanceKm`, `deliveryStatus`,
// `estimatedReadyAt`) and a few likely alternatives. Replace them with the
// real keys once a sample is in the debug log, then drop the extra
// candidates.

String _localized(JsonRead json, String base, [List<String> more = const []]) {
  final ar = Intl.defaultLocale?.startsWith('ar') ?? true;
  return json.text([
    if (ar) '${base}Ar' else '${base}En',
    if (ar) '${base}En' else '${base}Ar',
    base,
    ...more,
  ]);
}

/// `GET driver/me` (CONFIRMED): `{driverId, fullName, phoneNumber,
/// companyNameAr, companyNameEn, vehicleType: Car|Motorcycle, plateNumber,
/// isOnline, lastLocationAt, activeOrdersCount}`.
class DriverProfile {
  final int? driverId;
  final String name;
  final String phone;
  final String company;
  final String vehicleType;
  final String plateNumber;
  final bool isOnline;

  /// The last location the backend received (Kuwait wall-clock), null when
  /// none yet. Without one in 10 minutes no offer is sent.
  final DateTime? lastLocationAt;
  final int activeDeliveries;

  const DriverProfile({
    this.driverId,
    required this.name,
    required this.phone,
    required this.company,
    required this.vehicleType,
    required this.plateNumber,
    required this.isOnline,
    this.lastLocationAt,
    required this.activeDeliveries,
  });

  factory DriverProfile.fromJson(dynamic data) {
    final json = JsonRead(JsonRead.object(data) ?? const {});
    return DriverProfile(
      driverId: json.integer(['driverId']),
      name: json.text(['fullName']),
      phone: json.text(['phoneNumber']),
      company: _localized(json, 'companyName'),
      vehicleType: json.text(['vehicleType']),
      plateNumber: json.text(['plateNumber']),
      isOnline: json.flag(['isOnline']),
      lastLocationAt: json.kuwaitDate(['lastLocationAt']),
      activeDeliveries: json.integer(['activeOrdersCount']) ?? 0,
    );
  }

  /// `Car` / `Motorcycle` in the app's language (the raw value otherwise).
  String get vehicleLabel {
    final key = 'driver.vehicle.${vehicleType.toLowerCase()}';
    final label = key.tr();
    return label == key ? vehicleType : label;
  }

  DriverProfile copyWith({bool? isOnline}) => DriverProfile(
    driverId: driverId,
    name: name,
    phone: phone,
    company: company,
    vehicleType: vehicleType,
    plateNumber: plateNumber,
    isOnline: isOnline ?? this.isOnline,
    lastLocationAt: lastLocationAt,
    activeDeliveries: activeDeliveries,
  );
}

/// A place on a delivery: the branch or the customer.
class DeliveryPlace {
  final String name;
  final String phone;
  final String address;
  final String area;
  final String notes;
  final double? latitude;
  final double? longitude;

  const DeliveryPlace({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.area = '',
    this.notes = '',
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;

  factory DeliveryPlace.fromJson(JsonRead? json) {
    if (json == null) return const DeliveryPlace();
    final address = json.child(['address']);
    final source = address ?? json;
    return DeliveryPlace(
      name: _localized(json, 'name', ['fullName', 'customerName']),
      phone: json.text(['phoneNumber', 'phone']),
      address:
          address != null
              ? source.text(['fullAddress', 'addressLine', 'text'])
              : json.text(['fullAddress', 'address', 'addressText']),
      area: _localized(source, 'areaName', ['area']),
      notes: source.text(['notes', 'addressNotes', 'deliveryNotes']),
      latitude: source.optionalNumber(['latitude', 'lat']),
      longitude: source.optionalNumber(['longitude', 'lng', 'lon']),
    );
  }

  /// The address line, falling back to the area.
  String get line => address.isNotEmpty ? address : area;
}

/// `GET driver/offers/current` (`data = null` when there's no offer).
class DeliveryOffer {
  final int assignmentId;
  final String orderNumber;
  final String businessName;
  final String branchName;
  final String branchAddress;
  final String customerArea;
  final double? distanceToBranchKm;
  final double? deliveryDistanceKm;
  final double? deliveryFee;

  /// Kuwait wall-clock, flagged UTC ([ApiFormat.parseKuwait]).
  final DateTime? estimatedReadyAt;
  final DateTime? expiresAt;

  const DeliveryOffer({
    required this.assignmentId,
    required this.orderNumber,
    required this.businessName,
    required this.branchName,
    required this.branchAddress,
    required this.customerArea,
    this.distanceToBranchKm,
    this.deliveryDistanceKm,
    this.deliveryFee,
    this.estimatedReadyAt,
    this.expiresAt,
  });

  /// Null when there's no offer or its id can't be read.
  static DeliveryOffer? fromJson(dynamic data) {
    final map = JsonRead.object(data);
    if (map == null) return null;
    final json = JsonRead(map);
    final id = json.integer(['assignmentId', 'id', 'offerId']);
    if (id == null) return null;
    final branch = json.child(['branch']);
    final business = json.child(['business', 'restaurant', 'store']);
    final customer = json.child(['customer', 'delivery', 'dropoff']);
    return DeliveryOffer(
      assignmentId: id,
      orderNumber: json.text(['orderNumber', 'orderNo', 'number']),
      businessName:
          business != null
              ? _localized(business, 'name')
              : _localized(json, 'businessName', [
                'restaurantName',
                'storeName',
              ]),
      branchName:
          branch != null
              ? _localized(branch, 'name')
              : _localized(json, 'branchName'),
      branchAddress:
          branch != null
              ? DeliveryPlace.fromJson(branch).line
              : json.text(['branchAddress', 'pickupAddress']),
      customerArea:
          customer != null
              ? _localized(customer, 'areaName', ['area'])
              : _localized(json, 'customerAreaName', [
                'customerArea',
                'areaNameAr',
                'areaName',
              ]),
      distanceToBranchKm: json.optionalNumber(['distanceToBranchKm']),
      deliveryDistanceKm: json.optionalNumber(['deliveryDistanceKm']),
      deliveryFee: json.optionalNumber(['deliveryFee', 'driverFee', 'fee']),
      estimatedReadyAt: json.kuwaitDate(['estimatedReadyAt']),
      expiresAt: json.kuwaitDate(['expiresAt', 'expiresAtUtc']),
    );
  }
}

/// The delivery's `deliveryStatus` (guide section 6).
enum DeliveryStatus {
  searchingDriver('SearchingDriver'),
  driverAssigned('DriverAssigned'),
  arrivedAtBranch('ArrivedAtBranch'),
  pickedUp('PickedUp'),
  arrivedAtCustomer('ArrivedAtCustomer'),
  delivered('Delivered'),
  unknown('');

  final String value;

  const DeliveryStatus(this.value);

  static DeliveryStatus parse(String value) => values.firstWhere(
    (status) => status.value == value,
    orElse: () => unknown,
  );

  String get label => 'driver.delivery_status.$name'.tr();

  /// Before pickup: heading to the branch.
  bool get toBranch => this == driverAssigned || this == arrivedAtBranch;

  /// The buttons the guide allows in this status (section 7, c).
  List<DeliveryStep> get steps => switch (this) {
    driverAssigned => const [DeliveryStep.arrivedBranch, DeliveryStep.pickedUp],
    arrivedAtBranch => const [DeliveryStep.pickedUp],
    pickedUp => const [DeliveryStep.arrivedCustomer, DeliveryStep.delivered],
    arrivedAtCustomer => const [DeliveryStep.delivered],
    _ => const [],
  };

  /// Dropping the delivery is allowed before pickup only.
  bool get canCancel => toBranch;
}

/// A delivery step the driver sends (each with the current location).
enum DeliveryStep {
  arrivedBranch('arrived-branch'),
  pickedUp('picked-up'),
  arrivedCustomer('arrived-customer'),
  delivered('delivered');

  final String path;

  const DeliveryStep(this.path);

  String get label => 'driver.step.$name'.tr();

  /// The optional "I arrived" steps are drawn as outlined buttons.
  bool get optional => this == arrivedBranch || this == arrivedCustomer;
}

/// One active delivery from `GET driver/deliveries`.
class Delivery {
  final int orderId;
  final String orderNumber;
  final String businessName;
  final DeliveryStatus status;

  /// The order's own `status` (`Accepted`, `Ready`…).
  final String orderStatus;
  final DeliveryPlace branch;
  final DeliveryPlace customer;
  final double? deliveryFee;
  final double? distanceKm;
  final DateTime? estimatedReadyAt;

  /// When the driver accepted it (Kuwait wall-clock), "accepted at 10:42".
  final DateTime? acceptedAt;

  /// The expected delivery time, when the backend sends one.
  final DateTime? estimatedDeliveryAt;

  const Delivery({
    required this.orderId,
    required this.orderNumber,
    required this.businessName,
    required this.status,
    required this.orderStatus,
    required this.branch,
    required this.customer,
    this.deliveryFee,
    this.distanceKm,
    this.estimatedReadyAt,
    this.acceptedAt,
    this.estimatedDeliveryAt,
  });

  static List<Delivery> listFromJson(dynamic data) => [
    for (final item in JsonRead.items(data))
      if (Delivery.fromJson(item) case final delivery?) delivery,
  ];

  static Delivery? fromJson(Map<String, dynamic> map) {
    final json = JsonRead(map);
    final id = json.integer(['orderId', 'id']);
    if (id == null) return null;
    final business = json.child(['business', 'restaurant', 'store']);
    final branch = DeliveryPlace.fromJson(json.child(['branch']));
    return Delivery(
      orderId: id,
      orderNumber: json.text(['orderNumber', 'orderNo', 'number']),
      businessName:
          business != null
              ? _localized(business, 'name')
              : _localized(json, 'businessName', [
                'restaurantName',
                'storeName',
              ]),
      status: DeliveryStatus.parse(json.text(['deliveryStatus'])),
      orderStatus: json.text(['status', 'orderStatus']),
      branch: branch,
      customer: DeliveryPlace.fromJson(json.child(['customer'])),
      deliveryFee: json.optionalNumber(['deliveryFee', 'driverFee', 'fee']),
      distanceKm: json.optionalNumber(['deliveryDistanceKm', 'distanceKm']),
      estimatedReadyAt: json.kuwaitDate(['estimatedReadyAt']),
      acceptedAt: json.kuwaitDate([
        'acceptedAt',
        'assignedAt',
        'driverAssignedAt',
      ]),
      estimatedDeliveryAt: json.kuwaitDate([
        'estimatedDeliveryAt',
        'estimatedArrivalAt',
      ]),
    );
  }

  /// The place the driver is heading to now.
  DeliveryPlace get target => status.toBranch ? branch : customer;

  /// "Business · branch" when both are known.
  String get title =>
      [businessName, branch.name].where((part) => part.isNotEmpty).join(' · ');
}
