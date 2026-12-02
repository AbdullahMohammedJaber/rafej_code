import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/data/response/dashboard/booking_model.dart';
import 'package:rafeg/managment/dashboard/bookings_cubit.dart';
import 'package:rafeg/view/professional_services/employees/service_providers_page.dart';
import 'package:rafeg/core/data/response/provider/service_provider_model.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/bookings/booking_reason_sheet.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';
import 'package:url_launcher/url_launcher.dart';

extension BookingStateView on BookingState {
  String get label => 'dashboard.bookings.status.$name'.tr();

  BadgeTone get tone => switch (this) {
    BookingState.pendingConfirmation ||
    BookingState.pendingPayment => BadgeTone.info,
    BookingState.confirmed => BadgeTone.success,
    BookingState.completed => BadgeTone.done,
    BookingState.noShow ||
    BookingState.expired ||
    BookingState.cancelledByCustomer => BadgeTone.neutral,
    BookingState.cancelledByBusiness ||
    BookingState.rejected => BadgeTone.danger,
  };
}

/// The list filters: today, this week (Saturday to Friday), pending, all.
enum _Filter { today, week, pending, all }

/// The bookings tab (guide section 12), the screen reception uses all day:
/// quick filters (today / week / pending with a count), each card with its
/// status and, while pending, a countdown to `holdExpiresAt`; the details
/// sheet holds the actions the status allows, a call button and, for a home
/// service, a map button. Not in Figma (the design has the tab only).
class BookingsPage extends StatelessWidget {
  /// Pushed on its own (e.g. from a notification) instead of as a tab: then
  /// it has a back button.
  final bool standalone;

  const BookingsPage({super.key, this.standalone = false});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => BookingsCubit()),
        // For the per-provider filter (guide section 12: one person's
        // calendar). Any member may read the list.
        BlocProvider(create: (_) => ServiceProvidersCubit()),
      ],
      child: _BookingsView(standalone: standalone),
    );
  }
}

class _BookingsView extends StatefulWidget {
  final bool standalone;

  const _BookingsView({required this.standalone});

  @override
  State<_BookingsView> createState() => _BookingsViewState();
}

class _BookingsViewState extends State<_BookingsView> {
  String _query = '';
  _Filter _filter = _Filter.today;

  /// [now] and the bookings' times are Kuwait wall-clock times (flagged UTC,
  /// `ApiFormat.toKuwait`), so the day boundaries are built the same way.
  bool _matches(BookingModel booking, DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final query = _query.trim().toLowerCase();
    // The backend searches by booking number or customer phone.
    final found =
        query.isEmpty ||
        booking.number.toLowerCase().contains(query) ||
        booking.phone.contains(query) ||
        booking.customerName.toLowerCase().contains(query);
    if (!found) return false;
    switch (_filter) {
      case _Filter.today:
        return !booking.startsAt.isBefore(today) &&
            booking.startsAt.isBefore(today.add(const Duration(days: 1)));
      case _Filter.week:
        // The Kuwaiti week starts on Saturday.
        final start = today.subtract(Duration(days: (today.weekday + 1) % 7));
        return !booking.startsAt.isBefore(start) &&
            booking.startsAt.isBefore(start.add(const Duration(days: 7)));
      case _Filter.pending:
        return booking.isPending;
      case _Filter.all:
        return true;
    }
  }

  void _openDetails(BookingModel booking) {
    final cubit = context.read<BookingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (_) => BlocProvider.value(
            value: cubit,
            child: _BookingSheet(number: booking.number),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'dashboard.bookings.title'.tr(),
      showBack: widget.standalone,
      body: BlocBuilder<BookingsCubit, ListState<BookingModel>>(
        builder: (context, state) {
          final all = state.items;
          final now = ApiFormat.nowKuwait();
          final pending = all.where((booking) => booking.isPending).length;
          final bookings =
              all.where((booking) => _matches(booking, now)).toList()
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14.72, 11.04, 14.72, 0),
                child: _SearchBar(
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14.72, 10, 14.72, 0),
                  children: [
                    DashChoiceChips<_Filter>(
                      options: _Filter.values,
                      labelOf:
                          (filter) =>
                              filter == _Filter.pending && pending > 0
                                  ? '${'dashboard.bookings.filters.pending'.tr()} ($pending)'
                                  : 'dashboard.bookings.filters.${filter.name}'
                                      .tr(),
                      isSelected: (filter) => filter == _filter,
                      onTap: (filter) => setState(() => _filter = filter),
                    ),
                  ],
                ),
              ),
              const _ProviderFilter(),
              Expanded(
                child: DashListBody<BookingModel>(
                  key: ValueKey(_filter),
                  state: state.copyWith(items: bookings),
                  onRefresh: context.read<BookingsCubit>().load,
                  emptyKey: 'dashboard.bookings.empty',
                  padding: const EdgeInsets.fromLTRB(
                    14.72,
                    11.04,
                    14.72,
                    14.72,
                  ),
                  itemBuilder:
                      (context, booking) => _BookingCard(
                        booking: booking,
                        onTap: () => _openDetails(booking),
                      ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _SearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36.8,
      padding: const EdgeInsets.symmetric(horizontal: 14.72),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14.72),
        border: Border.all(color: AppColors.fieldBorder, width: 1.84),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: onChanged,
              cursorColor: AppColors.primary,
              style: AppTextStyles.cairo(12.88),
              decoration: InputDecoration.collapsed(
                hintText: 'dashboard.bookings.search'.tr(),
                hintStyle: AppTextStyles.cairo(
                  12.88,
                  color: AppColors.ink.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7.36),
          const Icon(LucideIcons.search, size: 12.88, color: AppColors.hint),
        ],
      ),
    );
  }
}

String _when(BuildContext context, DateTime at) {
  final locale = context.locale.languageCode;
  return '${DashFormat.date(at, locale)} · ${DateFormat.jm(locale).format(at)}';
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onTap;

  const _BookingCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyles.cairo(
      11.04,
      weight: FontWeight.w600,
      color: AppColors.hint,
      lineHeight: 14.72,
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return DashCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.customerName,
                      style: AppTextStyles.cairo(
                        12.88,
                        weight: FontWeight.w700,
                        lineHeight: 18.4,
                      ),
                    ),
                    const SizedBox(height: 1.84),
                    Text(
                      // The RLM keeps the Arabic service name after the
                      // Latin booking number.
                      '${booking.number} · ${rtl ? '‏' : ''}${booking.service}'
                      '${booking.staffName == null ? '' : ' · ${booking.staffName}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ],
                ),
              ),
              Text(
                DashFormat.money(booking.amountDueAtVenue),
                style: AppTextStyles.cairo(
                  12.88,
                  weight: FontWeight.w700,
                  lineHeight: 18.4,
                ),
              ),
              const SizedBox(width: 7.36),
              AppStateSwitcher(
                child: StatusBadge(
                  key: ValueKey(booking.status),
                  label: booking.status.label,
                  tone: booking.status.tone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(height: 0.92, color: AppColors.neutralFill),
          const SizedBox(height: 7.36),
          Row(
            children: [
              const Icon(
                LucideIcons.calendar,
                size: 12.88,
                color: AppColors.hint,
              ),
              const SizedBox(width: 5.52),
              Expanded(
                child: Text(_when(context, booking.startsAt), style: muted),
              ),
              if (booking.isPending && booking.holdExpiresAt != null) ...[
                _HoldCountdown(until: booking.holdExpiresAt!),
                const SizedBox(width: 6),
              ],
              const ForwardChevron(size: 12.88),
            ],
          ),
        ],
      ),
    );
  }
}

/// The time left to confirm a pending booking (`holdExpiresAt`), ticking
/// every second; "expired" once it's over.
class _HoldCountdown extends StatefulWidget {
  final DateTime until;

  const _HoldCountdown({required this.until});

  @override
  State<_HoldCountdown> createState() => _HoldCountdownState();
}

class _HoldCountdownState extends State<_HoldCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(ApiFormat.nowKuwait());
    final over = left.isNegative;
    final text =
        over
            ? 'dashboard.bookings.hold_over'.tr()
            : '${left.inMinutes.toString().padLeft(2, '0')}:'
                '${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    final color =
        over || left.inMinutes < 5 ? AppColors.redDeep : AppColors.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.timer, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            textDirection: TextDirection.ltr,
            style: AppTextStyles.cairo(
              11,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// The booking's details and the actions its status allows (guide 12):
/// pending → confirm / reject (reason); confirmed → cancel (reason), and
/// after the appointment starts done / no-show. Reads the booking from the
/// cubit, so it follows status changes.
class _BookingSheet extends StatefulWidget {
  final String number;

  const _BookingSheet({required this.number});

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

/// Loads `GET business/bookings/{id}` (services with their providers and
/// times, the address of a home service) over the list's row; the status
/// still follows the list, which reloads after every action.
class _BookingSheetState extends State<_BookingSheet> {
  BookingModel? _details;
  bool _loadingDetails = false;

  String get number => widget.number;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final matches = context.read<BookingsCubit>().state.items.where(
      (item) => item.number == number,
    );
    final id = matches.isEmpty ? null : matches.first.backendId;
    if (id == null) return;
    setState(() => _loadingDetails = true);
    final result = await UserCaseState().bookingsUseCase.booking(id);
    if (!mounted) return;
    final json = JsonRead.object(result.data);
    setState(() {
      _loadingDetails = false;
      if (result.isSuccess && json != null) {
        _details = BookingModel.fromJson(json);
      }
    });
    // 404: gone or not ours (guide): close and let the list reload.
    if (result.statusCode == 404 && mounted) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      Navigator.of(context).pop();
      context.read<BookingsCubit>().load();
    }
  }

  /// The list's row with what only the details carry.
  BookingModel _merge(BookingModel row) {
    final details = _details;
    if (details == null) return row;
    return BookingModel(
      backendId: row.backendId,
      number: row.number,
      customerName:
          details.customerName.isNotEmpty
              ? details.customerName
              : row.customerName,
      phone: details.phone.isNotEmpty ? details.phone : row.phone,
      service: details.service.isNotEmpty ? details.service : row.service,
      staffName: details.staffName ?? row.staffName,
      startsAt: row.startsAt,
      status: row.status,
      holdExpiresAt: row.holdExpiresAt,
      amountDueAtVenue:
          details.amountDueAtVenue > 0
              ? details.amountDueAtVenue
              : row.amountDueAtVenue,
      address: details.address ?? row.address,
      notes: details.notes ?? row.notes,
    );
  }

  Future<void> _act(
    BuildContext context,
    BookingModel booking,
    BookingAction action,
  ) async {
    var reason = '';
    if (action.needsReason) {
      final typed = await showBookingReasonSheet(
        context,
        titleKey: 'provider.booking_actions.${action.name}',
      );
      if (typed == null || !context.mounted) return;
      reason = typed;
    }
    showBoatToast();
    final result = await context.read<BookingsCubit>().run(
      booking,
      action,
      reason: reason,
    );
    closeAllLoading();
    if (result.message.isNotEmpty) {
      showMessage(result.message, value: result.ok);
    }
    if (mounted) _loadDetails();
  }

  Future<void> _call(String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: '+965$phone'));
    if (!ok) showMessage('general.error'.tr(), value: false);
  }

  Future<void> _map(String address) async {
    final ok = await launchUrl(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': address,
      }),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) showMessage('general.error'.tr(), value: false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingsCubit, ListState<BookingModel>>(
      builder: (context, state) {
        // The booking after the last reload (gone, e.g. 404: an empty sheet).
        final matches = state.items.where((item) => item.number == number);
        if (matches.isEmpty) return const SizedBox(height: 80);
        final booking = _merge(matches.first);
        final now = ApiFormat.nowKuwait();
        Widget row(String label, String value, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  label,
                  style: AppTextStyles.cairo(11.04, color: AppColors.muted),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: AppTextStyles.cairo(12.88, weight: FontWeight.w600),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        );

        final actions = <Widget>[
          if (booking.canAnswer(now))
            _ActionRow(
              primary: (
                'dashboard.bookings.actions.confirm',
                () => _act(context, booking, BookingAction.confirm),
              ),
              secondary: (
                'dashboard.bookings.actions.reject',
                () => _act(context, booking, BookingAction.reject),
              ),
            ),
          if (booking.canFinish(now))
            _ActionRow(
              primary: (
                'dashboard.bookings.actions.complete',
                () => _act(context, booking, BookingAction.complete),
              ),
              secondary: (
                'dashboard.bookings.actions.no_show',
                () => _act(context, booking, BookingAction.noShow),
              ),
            ),
          if (booking.canCancel)
            _OutlineAction(
              label: 'dashboard.bookings.actions.cancel'.tr(),
              onTap: () => _act(context, booking, BookingAction.cancel),
            ),
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          booking.number,
                          style: AppTextStyles.cairo(
                            16.56,
                            weight: FontWeight.w900,
                            lineHeight: 25.8,
                          ),
                        ),
                      ),
                      if (booking.isPending &&
                          booking.holdExpiresAt != null) ...[
                        _HoldCountdown(until: booking.holdExpiresAt!),
                        const SizedBox(width: 8),
                      ],
                      StatusBadge(
                        label: booking.status.label,
                        tone: booking.status.tone,
                        fontSize: 11.04,
                      ),
                    ],
                  ),
                  if (_loadingDetails)
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.primary,
                      backgroundColor: AppColors.neutralFill,
                    ),
                  const SizedBox(height: 14),
                  row('dashboard.bookings.customer'.tr(), booking.customerName),
                  row(
                    'dashboard.bookings.phone'.tr(),
                    '+965 ${booking.phone}',
                    trailing: _IconAction(
                      icon: LucideIcons.phone,
                      onTap: () => _call(booking.phone),
                    ),
                  ),
                  row('dashboard.bookings.service'.tr(), booking.service),
                  if (booking.staffName != null)
                    row('dashboard.bookings.staff'.tr(), booking.staffName!),
                  row(
                    'dashboard.bookings.when'.tr(),
                    _when(context, booking.startsAt),
                  ),
                  row(
                    'dashboard.bookings.due_at_venue'.tr(),
                    DashFormat.money(booking.amountDueAtVenue),
                  ),
                  if (booking.address != null)
                    row(
                      'dashboard.bookings.address'.tr(),
                      booking.address!,
                      trailing: _IconAction(
                        icon: LucideIcons.mapPin,
                        onTap: () => _map(booking.address!),
                      ),
                    ),
                  if (booking.notes != null)
                    row('dashboard.bookings.notes'.tr(), booking.notes!),
                  for (final action in actions) ...[
                    const SizedBox(height: 10),
                    action,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }
}

/// A green main action next to a red outlined one.
class _ActionRow extends StatelessWidget {
  final (String, VoidCallback) primary;
  final (String, VoidCallback) secondary;

  const _ActionRow({required this.primary, required this.secondary});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GradientButton(
            label: primary.$1.tr(),
            height: 44.16,
            onTap: primary.$2,
          ),
        ),
        const SizedBox(width: 11.04),
        Expanded(
          child: _OutlineAction(label: secondary.$1.tr(), onTap: secondary.$2),
        ),
      ],
    );
  }
}

class _OutlineAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlineAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        height: 44.16,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.redDeep.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14.72),
          border: Border.all(
            color: AppColors.redDeep.withValues(alpha: 0.3),
            width: 1.84,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.cairo(
            12.88,
            weight: FontWeight.w700,
            color: AppColors.redDeep,
          ),
        ),
      ),
    );
  }
}

/// "All / one service provider" chips; the choice is sent to the backend
/// (`serviceStaffId`). Hidden while there are no providers to pick.
class _ProviderFilter extends StatefulWidget {
  const _ProviderFilter();

  @override
  State<_ProviderFilter> createState() => _ProviderFilterState();
}

class _ProviderFilterState extends State<_ProviderFilter> {
  @override
  Widget build(BuildContext context) {
    final bookings = context.read<BookingsCubit>();
    final lang = context.locale.languageCode;
    return BlocBuilder<ServiceProvidersCubit, ListState<ServiceProviderModel>>(
      builder: (context, state) {
        final providers = [
          for (final provider in state.items)
            if (provider.id != null) provider,
        ];
        if (providers.isEmpty) return const SizedBox.shrink();
        final selected = bookings.filter.serviceStaffId;
        return SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14.72, 6, 14.72, 0),
            children: [
              DashChoiceChips<int?>(
                options: [null, for (final provider in providers) provider.id],
                labelOf: (id) {
                  if (id == null) {
                    return 'dashboard.bookings.all_providers'.tr();
                  }
                  return providers
                      .firstWhere((provider) => provider.id == id)
                      .name
                      .of(lang);
                },
                isSelected: (id) => id == selected,
                onTap: (id) async {
                  if (id == selected) return;
                  bookings.filter.serviceStaffId = id;
                  // The chip moves at once; the list reloads behind it.
                  setState(() {});
                  await bookings.filterByProvider(id);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
