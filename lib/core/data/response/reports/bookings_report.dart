import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';

// `GET business/reports/bookings` (guide v1.5 section 13). The guide gives
// the shape of each main figure, `{value, previousValue, changePercent}`
// (no percentage when `changePercent = null`), and lists the cards
// (completed bookings, income, average booking, cancelled, no-show), the
// charts (by day, hour, weekday) and the tables (top services, service
// providers with services / hours / income, branches). The KEYS are still
// UNCONFIRMED: each field tries candidates in order (`JsonRead`), also inside
// a nested `summary` / `totals`. Replace them from the first real sample.

/// A main figure compared with the previous period of the same length.
class ReportMetric {
  final double value;
  final double? previous;

  /// null = no percentage shown (guide).
  final double? changePercent;

  const ReportMetric(this.value, {this.previous, this.changePercent});

  static const zero = ReportMetric(0);

  /// `{value, previousValue, changePercent}`, or a bare number.
  static ReportMetric read(JsonRead read, List<String> keys) {
    final raw = read.any(keys);
    if (raw is num) return ReportMetric(raw.toDouble());
    if (raw is Map<String, dynamic>) {
      final metric = JsonRead(raw);
      return ReportMetric(
        metric.number(['value', 'current']),
        previous: metric.optionalNumber(['previousValue', 'previous']),
        changePercent: metric.optionalNumber(['changePercent', 'change']),
      );
    }
    return zero;
  }
}

/// One row of a table (a service, a service provider or a branch).
class ReportRow {
  final Bilingual name;
  final int count;
  final double? income;

  /// Service providers: the services they gave and their working hours.
  final int? services;
  final double? hours;

  const ReportRow({
    required this.name,
    this.count = 0,
    this.income,
    this.services,
    this.hours,
  });

  factory ReportRow.fromJson(JsonRead read) => ReportRow(
    name: Bilingual.first(read, [
      'name',
      'serviceName',
      'catalogItemName',
      'itemName',
      'serviceStaffName',
      'staffName',
      'branchName',
    ]),
    count:
        read.integer([
          'bookings',
          'count',
          'bookingsCount',
          'completedBookings',
          'totalBookings',
        ]) ??
        0,
    income: read.optionalNumber(['income', 'revenue', 'totalIncome']),
    services: read.integer(['services', 'servicesCount', 'servicesGiven']),
    hours: read.optionalNumber(['hours', 'workedHours', 'bookedHours']),
  );
}

/// A chart point: a day (`date`), an hour (`hour`, Kuwait time) or a
/// weekday (`dayOfWeek`).
class ReportPoint {
  final DateTime? day;
  final int? hour;
  final String? weekday;
  final double count;
  final double income;

  const ReportPoint({
    this.day,
    this.hour,
    this.weekday,
    this.count = 0,
    this.income = 0,
  });

  factory ReportPoint.fromJson(JsonRead read) => ReportPoint(
    day: DateTime.tryParse(read.text(['date', 'day'])),
    hour: read.integer(['hour']),
    weekday: read.optionalText(['dayOfWeek', 'weekday']),
    count: read.number(['bookings', 'count', 'bookingsCount']),
    income: read.number(['income', 'revenue']),
  );
}

class BookingsReport {
  final ReportMetric completed;
  final ReportMetric income;
  final ReportMetric average;
  final ReportMetric cancelled;
  final ReportMetric noShow;
  final List<ReportPoint> daily;
  final List<ReportPoint> hours;
  final List<ReportPoint> weekdays;
  final List<ReportRow> services;
  final List<ReportRow> providers;
  final List<ReportRow> branches;

  const BookingsReport({
    this.completed = ReportMetric.zero,
    this.income = ReportMetric.zero,
    this.average = ReportMetric.zero,
    this.cancelled = ReportMetric.zero,
    this.noShow = ReportMetric.zero,
    this.daily = const [],
    this.hours = const [],
    this.weekdays = const [],
    this.services = const [],
    this.providers = const [],
    this.branches = const [],
  });

  /// Completed + cancelled + no-show (the breakdown chart).
  double get closed => completed.value + cancelled.value + noShow.value;

  factory BookingsReport.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BookingsReport();
    final root = JsonRead(json);
    final totals = root.child(['summary', 'totals', 'cards']) ?? root;
    List<ReportRow> rows(List<String> keys) => [
      for (final row in root.children(keys)) ReportRow.fromJson(row),
    ];
    List<ReportPoint> points(List<String> keys) => [
      for (final point in root.children(keys)) ReportPoint.fromJson(point),
    ];
    final charts = root.child(['charts']);
    List<ReportPoint> chart(List<String> keys) {
      final nested =
          charts == null
              ? const <ReportPoint>[]
              : [
                for (final point in charts.children(keys))
                  ReportPoint.fromJson(point),
              ];
      return nested.isNotEmpty ? nested : points(keys);
    }

    return BookingsReport(
      completed: ReportMetric.read(totals, [
        'completedBookings',
        'completed',
        'completedCount',
      ]),
      income: ReportMetric.read(totals, ['income', 'revenue', 'totalIncome']),
      average: ReportMetric.read(totals, [
        'averageBooking',
        'averageBookingValue',
        'averageBookingAmount',
        'average',
      ]),
      cancelled: ReportMetric.read(totals, [
        'cancelled',
        'cancelledBookings',
        'cancelledCount',
      ]),
      noShow: ReportMetric.read(totals, [
        'noShow',
        'noShowBookings',
        'noShowCount',
      ]),
      daily: chart(['daily', 'byDay', 'days']),
      hours: chart(['hours', 'byHour', 'hourly', 'peakHours']),
      weekdays: chart(['weekdays', 'byDayOfWeek', 'daysOfWeek', 'byWeekday']),
      services: rows(['services', 'topServices', 'byService']),
      providers: rows([
        'serviceStaff',
        'providers',
        'serviceProviders',
        'byServiceStaff',
      ]),
      branches: rows(['branches', 'byBranch']),
    );
  }
}
