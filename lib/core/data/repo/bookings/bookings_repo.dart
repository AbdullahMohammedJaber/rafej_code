import 'package:rafeg/core/data/datasource/bookings/bookings_data_source.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class BookingsRepo {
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

class BookingsRepoImpl implements BookingsRepo {
  final BookingsDataSource _source;

  BookingsRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> bookings(BookingsQuery query) =>
      _source.bookings(query);

  @override
  Future<ApiResult<dynamic>> booking(int id) => _source.booking(id);

  @override
  Future<ApiResult<dynamic>> confirm(int id) => _source.confirm(id);

  @override
  Future<ApiResult<dynamic>> reject(int id, String reason) =>
      _source.reject(id, reason);

  @override
  Future<ApiResult<dynamic>> cancel(int id, String reason) =>
      _source.cancel(id, reason);

  @override
  Future<ApiResult<dynamic>> complete(int id) => _source.complete(id);

  @override
  Future<ApiResult<dynamic>> noShow(int id) => _source.noShow(id);

  @override
  Future<ApiResult<dynamic>> settings() => _source.settings();

  @override
  Future<ApiResult<dynamic>> saveSettings(BookingSettingsRequest request) =>
      _source.saveSettings(request);

  @override
  Future<ApiResult<dynamic>> serviceSettings(int itemId) =>
      _source.serviceSettings(itemId);

  @override
  Future<ApiResult<dynamic>> saveServiceSettings(
    int itemId,
    ServiceSettingsRequest request,
  ) => _source.saveServiceSettings(itemId, request);
}
