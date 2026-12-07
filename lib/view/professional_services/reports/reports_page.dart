import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/reports/bookings_report.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart'
    hide StatCard;
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_charts.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';

/// The guide's quick periods (Kuwait days, `yyyy-MM-dd`, max 366).
enum ReportPeriod {
  today,
  week,
  month,
  thisMonth;

  ReportQuery get query {
    final now = ApiFormat.nowKuwait();
    final today = DateTime(now.year, now.month, now.day);
    final from = switch (this) {
      ReportPeriod.today => today,
      ReportPeriod.week => today.subtract(const Duration(days: 6)),
      ReportPeriod.month => today.subtract(const Duration(days: 29)),
      ReportPeriod.thisMonth => DateTime(today.year, today.month),
    };
    return ReportQuery(from: from, to: today);
  }
}

typedef _ReportCubit = DataCubit<BookingsReport>;

/// The reports tab (`ViewReports`): the service provider's only report is
/// `business/reports/bookings` (guide v1.5 section 13), by appointment date;
/// a branch employee only gets their branch. Cards with the change against
/// the previous period, the bookings by day / hour / weekday, and the top
/// services, service providers and branches. Keys unconfirmed
/// (`BookingsReport`).
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  // The guide's default: the last 30 days.
  ReportPeriod _period = ReportPeriod.month;

  late final _cubit = _ReportCubit(
    fetch: () => UserCaseState().reportsUseCase.bookings(_period.query),
    parse: (data) => BookingsReport.fromJson(JsonRead.object(data)),
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _select(ReportPeriod period) {
    if (period == _period) return;
    setState(() => _period = period);
    _cubit.load();
  }

  List<Widget> _sections(BookingsReport report) {
    const gap = SizedBox(height: 14.72);
    return [
      _Cards(report: report),
      if (report.closed > 0) ...[gap, _DistributionCard(report: report)],
      if (report.daily.length >= 2) ...[gap, _DailyCard(points: report.daily)],
      if (report.hours.isNotEmpty) ...[
        gap,
        _BarsCard(
          title: 'dashboard.reports.by_hour'.tr(),
          points: report.hours,
          label:
              (point, locale) =>
                  point.hour == null
                      ? ''
                      : DateFormat.j(
                        locale,
                      ).format(DateTime(2000, 1, 1, point.hour!)),
        ),
      ],
      if (report.weekdays.isNotEmpty) ...[
        gap,
        _BarsCard(
          title: 'dashboard.reports.by_weekday'.tr(),
          points: report.weekdays,
          label:
              (point, locale) =>
                  weekdayName(point.weekday ?? '', locale, short: true),
        ),
      ],
      if (report.services.isNotEmpty) ...[
        gap,
        _RowsCard(
          icon: LucideIcons.scissors,
          title: 'dashboard.reports.top_services'.tr(),
          rows: report.services,
        ),
      ],
      if (report.providers.isNotEmpty) ...[
        gap,
        _RowsCard(
          icon: LucideIcons.users,
          title: 'dashboard.reports.top_providers'.tr(),
          rows: report.providers,
          providers: true,
        ),
      ],
      if (report.branches.isNotEmpty) ...[
        gap,
        _RowsCard(
          icon: LucideIcons.network,
          title: 'dashboard.reports.branches'.tr(),
          rows: report.branches,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: DashPage(
        title: 'dashboard.reports.title'.tr(),
        showBack: false,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14.72, 11.04, 14.72, 0),
              child: _PeriodSwitch(value: _period, onChanged: _select),
            ),
            Expanded(
              child: BlocBuilder<_ReportCubit, DataState<BookingsReport>>(
                builder:
                    (context, state) => DataBody<BookingsReport>(
                      state: state,
                      onRefresh: () async {
                        await _cubit.load();
                      },
                      builder:
                          (context, report) => ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              14.72,
                              14.72,
                              14.72,
                              24,
                            ),
                            children: [
                              AppStateSwitcher(
                                child: StaggeredColumn(
                                  key: ValueKey(_period),
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  offsetY: 12,
                                  children: _sections(report),
                                ),
                              ),
                            ],
                          ),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A .NET `DayOfWeek` name (`Sunday`…) or number (0 = Sunday) in the app
/// language; anything else as is.
String weekdayName(String day, String locale, {bool short = false}) {
  const names = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];
  var index = names.indexOf(day);
  if (index < 0) index = int.tryParse(day) ?? -1;
  if (index < 0 || index > 6) return day;
  // 2023-01-01 was a Sunday.
  final date = DateTime(2023, 1, 1 + index);
  return (short ? DateFormat.E(locale) : DateFormat.EEEE(locale)).format(date);
}

class _PeriodSwitch extends StatelessWidget {
  final ReportPeriod value;
  final ValueChanged<ReportPeriod> onChanged;

  const _PeriodSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36.8,
      padding: const EdgeInsets.all(3.68),
      decoration: BoxDecoration(
        color: AppColors.neutralFill,
        borderRadius: BorderRadius.circular(14.72),
      ),
      child: Row(
        children: [
          for (final period in ReportPeriod.values)
            Expanded(
              child: Pressable(
                onTap: () => onChanged(period),
                pressedScale: 0.97,
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        period == value
                            ? AppColors.primary
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(18.4),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'dashboard.reports.periods.${period.name}'.tr(),
                      maxLines: 1,
                      style: AppTextStyles.cairo(
                        10.5,
                        weight: FontWeight.w700,
                        color:
                            period == value ? AppColors.white : AppColors.muted,
                        lineHeight: 14.72,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A figure with its change against the previous period: an arrow and a
/// colour, no percentage when the backend sends none (guide). [inverse]: a
/// rise is bad (cancelled, no-show).
class MetricCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final ReportMetric metric;
  final bool inverse;
  final bool highlighted;

  const MetricCard({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.metric,
    this.inverse = false,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final change = metric.changePercent;
    final up = (change ?? 0) >= 0;
    final good = inverse ? !up : up;
    final changeColor = good ? AppColors.primaryLight : AppColors.redDeep;
    return DashCard(
      highlighted: highlighted,
      padding: const EdgeInsets.all(11.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: icon,
                color: color,
                size: 29.44,
                iconSize: 14.72,
                circle: true,
              ),
              const Spacer(),
              if (change != null) ...[
                Icon(
                  up ? LucideIcons.trendingUp : LucideIcons.trendingDown,
                  size: 11,
                  color: changeColor,
                ),
                const SizedBox(width: 2),
                Text(
                  '${change.abs().toStringAsFixed(change % 1 == 0 ? 0 : 1)}%',
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.cairo(
                    9.5,
                    weight: FontWeight.w700,
                    color: changeColor,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7.36),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cairo(
              10.12,
              color: AppColors.muted,
              lineHeight: 12.7,
            ),
          ),
          const SizedBox(height: 1.84),
          Text(
            value,
            maxLines: 1,
            style: AppTextStyles.cairo(
              14.72,
              weight: FontWeight.w700,
              lineHeight: 18.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  final BookingsReport report;

  const _Cards({required this.report});

  @override
  Widget build(BuildContext context) {
    String count(ReportMetric metric) =>
        DashFormat.number(metric.value.round());
    final cards = [
      MetricCard(
        icon: LucideIcons.circleCheck,
        color: AppColors.secondary,
        label: 'dashboard.reports.completed'.tr(),
        value: count(report.completed),
        metric: report.completed,
      ),
      MetricCard(
        icon: LucideIcons.receipt,
        color: AppColors.purple,
        label: 'dashboard.reports.average'.tr(),
        value: DashFormat.money(report.average.value),
        metric: report.average,
      ),
      MetricCard(
        icon: LucideIcons.circleX,
        color: AppColors.redDeep,
        label: 'dashboard.reports.cancelled'.tr(),
        value: count(report.cancelled),
        metric: report.cancelled,
        inverse: true,
      ),
      MetricCard(
        icon: LucideIcons.userX,
        color: AppColors.blue,
        label: 'dashboard.reports.no_show'.tr(),
        value: count(report.noShow),
        metric: report.noShow,
        inverse: true,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The income, the main figure, on its own row.
        MetricCard(
          icon: LucideIcons.wallet,
          color: AppColors.primary,
          highlighted: true,
          label: 'dashboard.reports.income'.tr(),
          value: DashFormat.money(report.income.value),
          metric: report.income,
        ),
        for (var i = 0; i < cards.length; i += 2) ...[
          const SizedBox(height: 7.36),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[i]),
                const SizedBox(width: 7.36),
                Expanded(child: cards[i + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

Widget _title(String text) => Text(
  text,
  style: AppTextStyles.cairo(
    11.04,
    weight: FontWeight.w600,
    color: AppColors.muted,
    lineHeight: 14.72,
  ),
);

class _DistributionCard extends StatelessWidget {
  final BookingsReport report;

  const _DistributionCard({required this.report});

  static const _colors = [AppColors.primary, AppColors.redDeep, AppColors.blue];
  static const _keys = ['completed', 'cancelled', 'no_show'];

  @override
  Widget build(BuildContext context) {
    final closed = report.closed;
    final values = [
      report.completed.value / closed,
      report.cancelled.value / closed,
      report.noShow.value / closed,
    ];
    return DashCard(
      padding: const EdgeInsets.all(14.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('dashboard.reports.distribution'.tr()),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < values.length; i++) ...[
                      if (i > 0) const SizedBox(height: 7.36),
                      Row(
                        children: [
                          Container(
                            width: 7.36,
                            height: 7.36,
                            decoration: BoxDecoration(
                              color: _colors[i],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5.52),
                          Text(
                            'dashboard.reports.${_keys[i]}'.tr(),
                            style: AppTextStyles.cairo(
                              11.04,
                              color: AppColors.muted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(values[i] * 100).round()}%',
                            style: AppTextStyles.cairo(
                              12.88,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 14.72),
              SizedBox.square(
                dimension: 103,
                child: DonutChart(values: values, colors: _colors),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bookings day by day.
class _DailyCard extends StatelessWidget {
  final List<ReportPoint> points;

  const _DailyCard({required this.points});

  @override
  Widget build(BuildContext context) {
    return DashCard(
      padding: const EdgeInsets.all(14.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title('dashboard.reports.by_day'.tr()),
          const SizedBox(height: 11),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              height: 120,
              child: SmoothAreaChart(
                points: [for (final point in points) point.count],
                color: AppColors.primaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bookings per hour or weekday as bars (the busiest in gold).
class _BarsCard extends StatelessWidget {
  final String title;
  final List<ReportPoint> points;
  final String Function(ReportPoint point, String locale) label;

  const _BarsCard({
    required this.title,
    required this.points,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final locale = context.locale.languageCode;
    final max = points.fold<double>(
      0,
      (max, point) => point.count > max ? point.count : max,
    );
    return DashCard(
      padding: const EdgeInsets.all(14.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(title),
          const SizedBox(height: 11),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final point in points)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor:
                                    max <= 0
                                        ? 0.02
                                        : (point.count / max).clamp(0.02, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color:
                                        point.count == max && max > 0
                                            ? AppColors.secondary
                                            : AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            label(point, locale),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: AppTextStyles.cairo(
                              8,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A table: name, bookings, (services and hours for a service provider) and
/// income.
class _RowsCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<ReportRow> rows;
  final bool providers;

  const _RowsCard({
    required this.icon,
    required this.title,
    required this.rows,
    this.providers = false,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return SubscriptionSection(
      icon: icon,
      title: title,
      children: [
        for (final row in rows.take(10))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name.of(lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cairo(12, weight: FontWeight.w600),
                      ),
                      Text(
                        [
                          DashFormat.count(
                            'dashboard.reports.bookings_count',
                            row.count,
                          ),
                          if (providers && row.services != null)
                            DashFormat.count(
                              'dashboard.reports.services_count',
                              row.services!,
                            ),
                          if (providers && row.hours != null)
                            'dashboard.reports.hours'.tr(
                              args: [
                                row.hours!.toStringAsFixed(
                                  row.hours! % 1 == 0 ? 0 : 1,
                                ),
                              ],
                            ),
                        ].join(' · '),
                        style: AppTextStyles.cairo(
                          10.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (row.income != null) ...[
                  const SizedBox(width: 10),
                  Text(
                    DashFormat.money(row.income!),
                    style: AppTextStyles.cairo(11.5, weight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
