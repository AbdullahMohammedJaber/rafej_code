import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/data/request/reports/report_request.dart';
import 'package:rafeg/core/data/response/auth/business_permission.dart';
import 'package:rafeg/core/data/response/dashboard/booking_model.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/reports/bookings_report.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/notifications/notifications_badge.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/subscription/subscription_status.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/bookings/bookings_page.dart';
import 'package:rafeg/view/professional_services/notifications/notifications_page.dart';
import 'package:rafeg/view/professional_services/professional_services_shell.dart';
import 'package:rafeg/view/professional_services/services/services_page.dart';
import 'package:rafeg/view/professional_services/subscription/plans_page.dart';
import 'package:rafeg/view/professional_services/subscription/subscription_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/business_logo.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_charts.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// Today's bookings (`GET business/bookings` from 00:00 to 24:00 Kuwait
/// time, keys unconfirmed: `BookingModel`).
class _Today {
  final List<BookingModel> bookings;

  /// `totalCount` of the page (more than shown when over 100).
  final int total;

  const _Today(this.bookings, this.total);

  int get pending => bookings.where((booking) => booking.isPending).length;
}

typedef _ReportCubit = DataCubit<BookingsReport>;
typedef _TodayCubit = DataCubit<_Today>;
typedef _OverviewCubit = DataCubit<SubscriptionOverview>;

/// The service provider's home (Eng. Ola): the month's figures from
/// `business/reports/bookings` (`ViewReports`), today's bookings from
/// `business/bookings` (`ManageBookings`) and the plan state from
/// `business/limits` (any member) with `business/subscription`
/// (`ManageSubscription`). The service provider has no orders. Each section
/// shows only with its permission.
class HomePage extends StatelessWidget {
  final ValueChanged<ProfessionalServicesTab> onOpenTab;

  const HomePage({super.key, required this.onOpenTab});

  static DateTime _todayStart() {
    final now = ApiFormat.nowKuwait();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final canReports = HelperAuth.can(BusinessPermission.viewReports);
    final canBookings = HelperAuth.can(BusinessPermission.manageBookings);
    final canSubscription = HelperAuth.can(
      BusinessPermission.manageSubscription,
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create:
              (_) => _ReportCubit(
                loadNow: canReports,
                fetch: () {
                  // This month so far (Kuwait days).
                  final today = _todayStart();
                  return UserCaseState().reportsUseCase.bookings(
                    ReportQuery(
                      from: DateTime(today.year, today.month),
                      to: today,
                    ),
                  );
                },
                parse: (data) => BookingsReport.fromJson(JsonRead.object(data)),
              ),
        ),
        BlocProvider(
          create:
              (_) => _TodayCubit(
                loadNow: canBookings,
                fetch: () {
                  final start = _todayStart();
                  return UserCaseState().bookingsUseCase.bookings(
                    BookingsQuery(
                      page: const PageQuery(pageSize: PageQuery.maxPageSize),
                      from: start,
                      to: start.add(const Duration(days: 1)),
                    ),
                  );
                },
                parse: (data) {
                  final items = [
                    for (final item in JsonRead.items(data))
                      BookingModel.fromJson(item),
                  ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
                  final total =
                      data is Map
                          ? JsonRead(Map.from(data)).integer(['totalCount'])
                          : null;
                  return _Today(items, total ?? items.length);
                },
              ),
        ),
        BlocProvider(
          create:
              (_) => _OverviewCubit(
                loadNow: canSubscription,
                fetch: UserCaseState().subscriptionUseCase.subscription,
                parse:
                    (data) =>
                        SubscriptionOverview.fromJson(JsonRead.object(data)),
              ),
        ),
      ],
      child: _HomeView(
        onOpenTab: onOpenTab,
        canReports: canReports,
        canBookings: canBookings,
        canSubscription: canSubscription,
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  final ValueChanged<ProfessionalServicesTab> onOpenTab;
  final bool canReports;
  final bool canBookings;
  final bool canSubscription;

  const _HomeView({
    required this.onOpenTab,
    required this.canReports,
    required this.canBookings,
    required this.canSubscription,
  });

  Future<void> _refresh(BuildContext context) async {
    final report = context.read<_ReportCubit>();
    final today = context.read<_TodayCubit>();
    final overview = context.read<_OverviewCubit>();
    await Future.wait([
      SubscriptionStatus.refresh(),
      if (canReports) report.load(),
      if (canBookings) today.load(),
      if (canSubscription) overview.load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const _Header(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _refresh(context),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 24),
                children: [
                  StaggeredColumn(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    offsetY: 16,
                    children: [
                      _PlanCard(
                        canSubscription: canSubscription,
                        onChanged: () => _refresh(context),
                      ),
                      if (canReports) ...[
                        const _IncomeCard(),
                        const SizedBox(height: 14.72),
                      ],
                      if (canReports || canBookings) ...[
                        _StatsRow(
                          canReports: canReports,
                          canBookings: canBookings,
                        ),
                        const SizedBox(height: 14.72),
                      ],
                      if (_QuickActions.anyAllowed) ...[
                        _sectionTitle('dashboard.home.quick_actions'.tr()),
                        const SizedBox(height: 11),
                        _QuickActions(onOpenTab: onOpenTab),
                        const SizedBox(height: 14.72),
                      ],
                      if (canBookings)
                        _TodayBookings(
                          onViewAll:
                              () => onOpenTab(ProfessionalServicesTab.bookings),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: AppTextStyles.cairo(
        11.04,
        weight: FontWeight.w600,
        color: AppColors.muted,
        lineHeight: 14.72,
      ),
    );
  }
}

/// Top bar: the business logo and name from `auth/me` (`business.logoUrl`,
/// `nameAr` / `nameEn` by app language), a greeting and notifications.
class _Header extends StatefulWidget {
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  @override
  void initState() {
    super.initState();
    // The bell's dot shows only while `notifications/unread-count` > 0.
    NotificationsBadge.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final name = BusinessLogo.name(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.fieldBorder)),
      ),
      child: Row(
        children: [
          const BusinessLogo(size: 36.8, iconSize: 16.56),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dashboard.home.greeting'.tr(),
                  style: AppTextStyles.cairo(
                    11.04,
                    color: AppColors.muted,
                    lineHeight: 14.72,
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cairo(
                    12.88,
                    weight: FontWeight.w700,
                    lineHeight: 18.4,
                  ),
                ),
              ],
            ),
          ),
          Pressable(
            onTap: () async {
              await To(context, const NotificationsPage());
              NotificationsBadge.refresh();
            },
            child: Container(
              width: 36.8,
              height: 36.8,
              decoration: BoxDecoration(
                color: AppColors.neutralFill,
                borderRadius: BorderRadius.circular(14.72),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(LucideIcons.bell, size: 17, color: AppColors.ink),
                  PositionedDirectional(
                    top: 7,
                    end: 7,
                    child: ValueListenableBuilder<int>(
                      valueListenable: NotificationsBadge.unread,
                      builder:
                          (context, unread, _) => AnimatedScale(
                            duration: AppMotion.fast,
                            scale: unread > 0 ? 1 : 0,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.redDeep,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.white,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The plan state. No active subscription (`limits.hasActiveSubscription
/// = false`): a warning, with "choose a plan" for `ManageSubscription`
/// (anyone else is told to ask the owner). Active: the current plan and its
/// end (`business/subscription`, `ManageSubscription` only) and the limits
/// close to full.
class _PlanCard extends StatelessWidget {
  final bool canSubscription;
  final VoidCallback onChanged;

  const _PlanCard({required this.canSubscription, required this.onChanged});

  Future<void> _open(BuildContext context, Widget page) async {
    await To(context, page);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LimitsOverview?>(
      valueListenable: SubscriptionStatus.limits,
      builder: (context, limits, _) {
        if (limits == null) return const SizedBox.shrink();
        if (limits.hasActiveSubscription == false) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14.72),
            child: _NoPlanCard(
              canSubscription: canSubscription,
              onChoose: () => _open(context, const PlansPage(required: true)),
            ),
          );
        }
        if (!canSubscription) return const SizedBox.shrink();
        // Limits used up or nearly (80 %+) are worth a look.
        final tight = [
          for (final limit in limits.limits)
            if (!limit.canAdd ||
                (limit.max != null &&
                    limit.used != null &&
                    limit.max! > 0 &&
                    limit.used! / limit.max! >= 0.8))
              limit,
        ];
        return BlocBuilder<_OverviewCubit, DataState<SubscriptionOverview>>(
          builder: (context, state) {
            final current = state.value?.current;
            if (current == null && tight.isEmpty) {
              return const SizedBox.shrink();
            }
            final lang = context.locale.languageCode;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14.72),
              child: DashCard(
                onTap: () => _open(context, const SubscriptionPage()),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (current != null)
                      Row(
                        children: [
                          const IconTile(
                            icon: LucideIcons.crown,
                            color: AppColors.secondary,
                            size: 32,
                            iconSize: 15,
                            circle: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  current.planName.of(lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.cairo(
                                    12.88,
                                    weight: FontWeight.w700,
                                    lineHeight: 18.4,
                                  ),
                                ),
                                if (current.end != null)
                                  Text(
                                    'dashboard.home.plan_ends'.tr(
                                      args: [
                                        DashFormat.date(current.end!, lang),
                                      ],
                                    ),
                                    style: AppTextStyles.cairo(
                                      10.12,
                                      color: AppColors.muted,
                                      lineHeight: 14,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const ForwardChevron(size: 12.88),
                        ],
                      ),
                    if (current != null && tight.isNotEmpty)
                      const SizedBox(height: 8),
                    for (final limit in tight) LimitRow(limit: limit),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _NoPlanCard extends StatelessWidget {
  final bool canSubscription;
  final VoidCallback onChoose;

  const _NoPlanCard({required this.canSubscription, required this.onChoose});

  @override
  Widget build(BuildContext context) {
    return DashCard(
      highlighted: true,
      onTap: canSubscription ? onChoose : null,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const IconTile(
            icon: LucideIcons.crown,
            color: AppColors.secondary,
            size: 36,
            iconSize: 17,
            circle: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'subscription.none_title'.tr(),
                  style: AppTextStyles.cairo(
                    12.88,
                    weight: FontWeight.w700,
                    lineHeight: 18.4,
                  ),
                ),
                Text(
                  canSubscription
                      ? 'subscription.required_note'.tr()
                      : 'dashboard.home.no_plan_staff'.tr(),
                  style: AppTextStyles.cairo(
                    10.12,
                    color: AppColors.muted,
                    lineHeight: 15,
                  ),
                ),
              ],
            ),
          ),
          if (canSubscription) ...[
            const SizedBox(width: 8),
            Text(
              'subscription.choose_plan'.tr(),
              style: AppTextStyles.cairo(
                11.04,
                weight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// This month's income from completed bookings (paid at the shop), as the
/// report returns it, with its daily trend when the report has one.
class _IncomeCard extends StatelessWidget {
  const _IncomeCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<_ReportCubit, DataState<BookingsReport>>(
      builder: (context, state) {
        final report = state.value;
        final points = [
          for (final point in report?.daily ?? const <ReportPoint>[])
            point.income,
        ];
        return Container(
          height: points.length >= 2 ? 164 : null,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: AppGradients.css(160, const [
              AppColors.primary,
              AppColors.primaryLight,
            ]),
            borderRadius: BorderRadius.circular(14.72),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                offset: const Offset(0, 8),
                blurRadius: 18,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Decorative, so placed as drawn whatever the text direction.
              Positioned(
                top: -22,
                right: -22,
                child: _bubble(88.3, AppColors.secondary),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'dashboard.home.month_income'.tr(),
                      style: AppTextStyles.cairo(
                        11.04,
                        color: AppColors.white.withValues(alpha: 0.7),
                        lineHeight: 14.72,
                      ),
                    ),
                    if (report == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          state.status == ListStatus.failed
                              ? state.message
                              : '…',
                          style: AppTextStyles.cairo(
                            12.88,
                            color: AppColors.white,
                          ),
                        ),
                      )
                    else ...[
                      CountUpText(
                        value: report.income.value,
                        format: DashFormat.money,
                        style: AppTextStyles.cairo(
                          24,
                          weight: FontWeight.w900,
                          color: AppColors.white,
                          lineHeight: 33.1,
                        ),
                      ),
                      Text(
                        'dashboard.home.month_completed'.tr(
                          args: [
                            DashFormat.number(report.completed.value.round()),
                          ],
                        ),
                        style: AppTextStyles.cairo(
                          11.04,
                          color: AppColors.white.withValues(alpha: 0.7),
                          lineHeight: 14.72,
                        ),
                      ),
                    ],
                    if (points.length >= 2) ...[
                      const SizedBox(height: 8),
                      Expanded(
                        child: SmoothAreaChart(
                          points: points,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final bool canReports;
  final bool canBookings;

  const _StatsRow({required this.canReports, required this.canBookings});

  @override
  Widget build(BuildContext context) {
    final today = context.watch<_TodayCubit>().state.value;
    final report = context.watch<_ReportCubit>().state.value;
    String count(int? value) => value == null ? '–' : DashFormat.number(value);
    final cards = [
      if (canBookings) ...[
        StatCard(
          icon: LucideIcons.calendar,
          color: AppColors.secondary,
          label: 'dashboard.home.today_bookings'.tr(),
          value: count(today?.total),
          highlighted: true,
        ),
        StatCard(
          icon: LucideIcons.hourglass,
          color: AppColors.blue,
          label: 'dashboard.home.pending_today'.tr(),
          value: count(today?.pending),
        ),
      ],
      if (canReports)
        StatCard(
          icon: LucideIcons.userX,
          color: AppColors.redDeep,
          label: 'dashboard.home.month_no_show'.tr(),
          value: count(report?.noShow.value.round()),
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            Expanded(child: cards[i]),
          ],
        ],
      ),
    );
  }
}

/// Small metric card: icon, optional `+n` trend, label and value.
class StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String? delta;
  final bool highlighted;

  const StatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.delta,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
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
              if (delta != null) ...[
                const Icon(
                  LucideIcons.trendingUp,
                  size: 9,
                  color: AppColors.primaryLight,
                ),
                const SizedBox(width: 2),
                Text(
                  delta!,
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.cairo(
                    9.2,
                    weight: FontWeight.w600,
                    color: AppColors.primaryLight,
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

class _QuickActions extends StatelessWidget {
  final ValueChanged<ProfessionalServicesTab> onOpenTab;

  const _QuickActions({required this.onOpenTab});

  static bool get _canServices =>
      HelperAuth.can(BusinessPermission.manageCatalog);

  /// False when the user has none of the actions' permissions (the whole
  /// section is then hidden).
  static bool get anyAllowed =>
      ProfessionalServicesTab.bookings.allowed ||
      ProfessionalServicesTab.reports.allowed ||
      _canServices;

  @override
  Widget build(BuildContext context) {
    // Each action needs the permission of the page it opens.
    final actions = [
      if (ProfessionalServicesTab.bookings.allowed)
        _action(
          LucideIcons.calendar,
          AppColors.secondary,
          'dashboard.home.bookings',
          () => onOpenTab(ProfessionalServicesTab.bookings),
        ),
      if (_canServices)
        _action(
          LucideIcons.scissors,
          AppColors.primary,
          'dashboard.home.services',
          () => To(context, const ServicesPage()),
        ),
      if (ProfessionalServicesTab.reports.allowed)
        _action(
          LucideIcons.chartColumn,
          AppColors.purple,
          'dashboard.tabs.reports',
          () => onOpenTab(ProfessionalServicesTab.reports),
        ),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions,
    );
  }

  Widget _action(IconData icon, Color color, String label, VoidCallback onTap) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 77,
        child: Column(
          children: [
            Container(
              width: 44.16,
              height: 44.16,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14.72),
                border: Border.all(
                  color: color.withValues(alpha: 0.13),
                  width: 1.84,
                ),
              ),
              child: Icon(icon, size: 18.4, color: color),
            ),
            const SizedBox(height: 5.52),
            Text(
              label.tr(),
              style: AppTextStyles.cairo(
                9.2,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 13.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The next bookings of today (up to 4); "view all" opens the bookings tab,
/// where the actions are.
class _TodayBookings extends StatelessWidget {
  final VoidCallback onViewAll;

  const _TodayBookings({required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<_TodayCubit, DataState<_Today>>(
      builder: (context, state) {
        final bookings = state.value?.bookings ?? const <BookingModel>[];
        final locale = context.locale.languageCode;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'dashboard.home.today_schedule'.tr(),
                    style: AppTextStyles.cairo(
                      12.88,
                      weight: FontWeight.w700,
                      lineHeight: 18.4,
                    ),
                  ),
                ),
                Pressable(
                  onTap: onViewAll,
                  child: Text(
                    'dashboard.home.view_all'.tr(),
                    style: AppTextStyles.cairo(
                      11.04,
                      weight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            if (state.value == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child:
                      state.status == ListStatus.failed
                          ? Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.cairo(
                              11.04,
                              color: AppColors.muted,
                            ),
                          )
                          : const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                ),
              )
            else if (bookings.isEmpty)
              DashCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'dashboard.home.no_bookings_today'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(11.04, color: AppColors.muted),
                ),
              )
            else
              for (final booking in bookings.take(4)) ...[
                DashCard(
                  key: ValueKey(booking.number),
                  onTap: onViewAll,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Text(
                        DateFormat.jm(locale).format(booking.startsAt),
                        style: AppTextStyles.cairo(
                          11.04,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cairo(
                                11.96,
                                weight: FontWeight.w700,
                                lineHeight: 16,
                              ),
                            ),
                            Text(
                              booking.service,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cairo(
                                10.12,
                                color: AppColors.hint,
                                lineHeight: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: booking.status.label,
                        tone: booking.status.tone,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7.36),
              ],
          ],
        );
      },
    );
  }
}
