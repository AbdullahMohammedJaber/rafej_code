import 'package:rafeg/core/data/datasource/driver/driver_data_source.dart';
import 'package:rafeg/core/data/request/driver/driver_request.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/core/server/result.dart';

/// The driver (guide sections 6–8): online status and location, delivery
/// offers, and the steps of each delivery. The backend decides every status;
/// the app only sends the step the driver tapped.
class DriverUseCase {
  final DriverDataSource _source;

  DriverUseCase(this._source);

  Future<ApiResult<dynamic>> me() => _source.me();

  Future<ApiResult<dynamic>> setStatus(DriverStatusRequest request) =>
      _source.setStatus(request);

  Future<ApiResult<dynamic>> sendLocation(DriverLocationRequest request) =>
      _source.sendLocation(request);

  Future<ApiResult<dynamic>> currentOffer() => _source.currentOffer();

  Future<ApiResult<dynamic>> acceptOffer(int assignmentId) =>
      _source.acceptOffer(assignmentId);

  Future<ApiResult<dynamic>> rejectOffer(int assignmentId) =>
      _source.rejectOffer(assignmentId);

  Future<ApiResult<dynamic>> deliveries() => _source.deliveries();

  Future<ApiResult<dynamic>> step(
    int orderId,
    DeliveryStep step,
    DriverLocationRequest location,
  ) => _source.step(orderId, step.path, location);

  Future<ApiResult<dynamic>> cancel(int orderId, DriverCancelRequest request) =>
      _source.cancel(orderId, request);
}
