import 'package:rafeg/core/data/datasource/reports/reports_data_source.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class ReportsRepo {
  Future<ApiResult<dynamic>> bookings(ReportQuery query);
}

class ReportsRepoImpl implements ReportsRepo {
  final ReportsDataSource _source;

  ReportsRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> bookings(ReportQuery query) =>
      _source.bookings(query);
}
