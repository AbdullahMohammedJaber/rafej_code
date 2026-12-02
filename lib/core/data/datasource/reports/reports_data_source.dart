import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/reports/bookings`: the service provider's only report (it has
/// no orders, Eng. Ola). No response shape is documented: returns the raw
/// `data` (parsed by `BookingsReport`, keys unconfirmed).
abstract class ReportsDataSource {
  Future<ApiResult<dynamic>> bookings(ReportQuery query);
}

class ReportsDataSourceImpl implements ReportsDataSource {
  final RawApi _api;

  const ReportsDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> bookings(ReportQuery query) =>
      _api.send('GET', ApiService.bookingsReport, query: query.toQuery());
}
