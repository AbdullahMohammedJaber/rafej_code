import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/bookings/*`, the booking settings and a service's booking
/// settings. No response shape is documented: reads return the raw `data`.
/// TODO: models for the bookings page, booking details and both settings,
/// from real samples.
abstract class BookingsDataSource {
  Future<ApiResult<dynamic>> bookings(BookingsQuery query);

  Future<ApiResult<dynamic>> booking(int id);

  Future<ApiResult<dynamic>> confirm(int id);

  Future<ApiResult<dynamic>> reject(int id, String reason);

  Future<ApiResult<dynamic>> cancel(int id, String reason);

  Future<ApiResult<dynamic>> complete(int id);

  Future<ApiResult<dynamic>> noShow(int id);

  Future<ApiResult<dynamic>> settings();

  Future<ApiResult<dynamic>> saveSettings(BookingSettingsRequest request);

  Future<ApiResult<dynamic>> serviceSettings(int itemId);

  Future<ApiResult<dynamic>> saveServiceSettings(
    int itemId,
    ServiceSettingsRequest request,
  );
}

class BookingsDataSourceImpl implements BookingsDataSource {
  final RawApi _api;

  const BookingsDataSourceImpl(this._api);

  Future<ApiResult<dynamic>> _post(String endpoint, int id, [String? reason]) =>
      _api.send(
        'POST',
        endpoint,
        params: {'id': id},
        data: reason == null ? null : {'reason': reason},
      );

  @override
  Future<ApiResult<dynamic>> bookings(BookingsQuery query) =>
      _api.send('GET', ApiService.bookings, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> booking(int id) =>
      _api.send('GET', ApiService.bookingDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> confirm(int id) =>
      _post(ApiService.bookingConfirm, id);

  @override
  Future<ApiResult<dynamic>> reject(int id, String reason) =>
      _post(ApiService.bookingReject, id, reason);

  @override
  Future<ApiResult<dynamic>> cancel(int id, String reason) =>
      _post(ApiService.bookingCancel, id, reason);

  @override
  Future<ApiResult<dynamic>> complete(int id) =>
      _post(ApiService.bookingComplete, id);

  @override
  Future<ApiResult<dynamic>> noShow(int id) =>
      _post(ApiService.bookingNoShow, id);

  @override
  Future<ApiResult<dynamic>> settings() =>
      _api.send('GET', ApiService.bookingSettings);

  @override
  Future<ApiResult<dynamic>> saveSettings(BookingSettingsRequest request) =>
      _api.send('PUT', ApiService.bookingSettings, data: request.toJson());

  @override
  Future<ApiResult<dynamic>> serviceSettings(int itemId) =>
      _api.send('GET', ApiService.serviceSettings, params: {'itemId': itemId});

  @override
  Future<ApiResult<dynamic>> saveServiceSettings(
    int itemId,
    ServiceSettingsRequest request,
  ) => _api.send(
    'PUT',
    ApiService.serviceSettings,
    params: {'itemId': itemId},
    data: request.toJson(),
  );
}
