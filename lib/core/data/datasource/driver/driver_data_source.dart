import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/driver/driver_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `driver/*` (guide sections 7–8). Swagger documents no response body:
/// reads return the raw `data` (`driver_models.dart`, keys unconfirmed).
class DriverDataSource {
  final RawApi _api;

  const DriverDataSource(this._api);

  Future<ApiResult<dynamic>> me() => _api.send('GET', ApiService.driverMe);

  Future<ApiResult<dynamic>> setStatus(DriverStatusRequest request) =>
      _api.send('PUT', ApiService.driverStatus, data: request.toJson());

  Future<ApiResult<dynamic>> sendLocation(DriverLocationRequest request) =>
      _api.send('POST', ApiService.driverLocation, data: request.toJson());

  Future<ApiResult<dynamic>> currentOffer() =>
      _api.send('GET', ApiService.driverCurrentOffer);

  Future<ApiResult<dynamic>> acceptOffer(int assignmentId) => _api.send(
    'POST',
    ApiService.driverOfferAccept,
    params: {'assignmentId': assignmentId},
  );

  Future<ApiResult<dynamic>> rejectOffer(int assignmentId) => _api.send(
    'POST',
    ApiService.driverOfferReject,
    params: {'assignmentId': assignmentId},
  );

  Future<ApiResult<dynamic>> deliveries() =>
      _api.send('GET', ApiService.driverDeliveries);

  Future<ApiResult<dynamic>> step(
    int orderId,
    String step,
    DriverLocationRequest location,
  ) => _api.send(
    'POST',
    ApiService.driverDeliveryStep,
    params: {'orderId': orderId, 'step': step},
    data: location.toJson(),
  );

  Future<ApiResult<dynamic>> cancel(int orderId, DriverCancelRequest request) =>
      _api.send(
        'POST',
        ApiService.driverDeliveryCancel,
        params: {'orderId': orderId},
        data: request.toJson(),
      );
}
