import 'package:rafeg/core/data/repo/reports/reports_repo.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Reports (`ViewReports`). The service provider has bookings only, so its
/// report is `business/reports/bookings` (Eng. Ola); it also feeds the home
/// screen's statistics.
class ReportsUseCase {
  final ReportsRepo _repo;

  ReportsUseCase(this._repo);

  Future<ApiResult<dynamic>> bookings(ReportQuery query) =>
      _repo.bookings(query);
}
