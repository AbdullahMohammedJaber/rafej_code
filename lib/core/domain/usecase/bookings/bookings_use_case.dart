import 'package:rafeg/core/data/repo/bookings/bookings_repo.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Bookings (`ManageBookings`), the booking settings (GET `BusinessMember`,
/// PUT `EditProfile`) and a service's booking settings (GET
/// `BusinessMember`, PUT `ManageCatalog`) (guide section 11).
class BookingsUseCase {
  final BookingsRepo _repo;

  BookingsUseCase(this._repo);

  Future<ApiResult<dynamic>> bookings(BookingsQuery query) =>
      _repo.bookings(query);

  Future<ApiResult<dynamic>> booking(int id) => _repo.booking(id);

  Future<ApiResult<dynamic>> confirm(int id) => _repo.confirm(id);

  Future<ApiResult<dynamic>> reject(int id, String reason) =>
      _repo.reject(id, reason);

  Future<ApiResult<dynamic>> cancel(int id, String reason) =>
      _repo.cancel(id, reason);

  Future<ApiResult<dynamic>> complete(int id) => _repo.complete(id);

  Future<ApiResult<dynamic>> noShow(int id) => _repo.noShow(id);

  Future<ApiResult<dynamic>> settings() => _repo.settings();

  Future<ApiResult<dynamic>> saveSettings(BookingSettingsRequest request) =>
      _repo.saveSettings(request);

  Future<ApiResult<dynamic>> serviceSettings(int itemId) =>
      _repo.serviceSettings(itemId);

  Future<ApiResult<dynamic>> saveServiceSettings(
    int itemId,
    ServiceSettingsRequest request,
  ) => _repo.saveServiceSettings(itemId, request);
}
