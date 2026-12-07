import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/maps_availability.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/delivery/delivery/cancel_delivery_sheet.dart';
import 'package:rafeg/view/delivery/delivery/confirm_delivered_sheet.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// One active delivery (guide section 7, c). Before pickup it's the details
/// screen (Figma `2466:566`): status + steps, the branch, the customer, the
/// payment note and "drop delivery". After pickup it's the tracking screen
/// (Figma `2467:548`): the map with the customer and the delivery buttons.
/// Every step sends the current location; a step out of order returns 409
/// and the data is reloaded.
class DeliveryPage extends StatefulWidget {
  final int orderId;

  const DeliveryPage({super.key, required this.orderId});

  @override
  State<DeliveryPage> createState() => _DeliveryPageState();
}

class _DeliveryPageState extends State<DeliveryPage> {
  /// The step in progress (its button shows a loader, the others are off).
  DeliveryStep? _running;

  Future<void> _step(Delivery delivery, DeliveryStep step) async {
    if (_running != null) return;
    // "Delivered" can't be undone: confirm first (guide section 7, c).
    if (step == DeliveryStep.delivered &&
        !await confirmDelivered(context, delivery)) {
      return;
    }
    if (!mounted) return;
    setState(() => _running = step);
    final result = await context.read<DriverCubit>().step(delivery, step);
    if (!mounted) return;
    setState(() => _running = null);
    await showDriverResult(
      context,
      result,
      successKey: 'driver.step.done.${step.name}',
    );
  }

  Future<void> _cancel(Delivery delivery) async {
    final dropped = await showCancelDeliverySheet(context, delivery);
    if (dropped == true && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DriverCubit, DriverState>(
      listenWhen:
          (previous, current) =>
              previous.delivery(widget.orderId) != null &&
              current.delivery(widget.orderId) == null,
      // Delivered, dropped or cancelled by the business / admin: it left the
      // active list.
      listener: (context, state) {
        showMessage('driver.delivery.closed'.tr(), value: true);
        Navigator.of(context).maybePop();
      },
      builder: (context, state) {
        final delivery = state.delivery(widget.orderId);
        if (delivery == null) {
          return const Scaffold(
            backgroundColor: AppColors.surface,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        final actions = _StepButtons(
          steps: delivery.status.steps,
          running: _running,
          onStep: (step) => _step(delivery, step),
        );
        return AppStateSwitcher(
          child:
              delivery.status.toBranch
                  ? _DetailsLayout(
                    key: const ValueKey('details'),
                    delivery: delivery,
                    actions: actions,
                    onCancel: _running == null ? () => _cancel(delivery) : null,
                  )
                  : _TrackingLayout(
                    key: const ValueKey('tracking'),
                    delivery: delivery,
                    actions: actions,
                  ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Before pickup: details (Figma `2466:566`)

class _DetailsLayout extends StatelessWidget {
  final Delivery delivery;
  final Widget actions;
  final VoidCallback? onCancel;

  const _DetailsLayout({
    super.key,
    required this.delivery,
    required this.actions,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final ready = minutesUntil(
      delivery.estimatedReadyAt,
      ApiFormat.nowKuwait(),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DashHeader(title: 'driver.delivery.details'.tr()),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: context.read<DriverCubit>().load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(15, 15, 15, 20),
                  children: [
                    _StatusCard(delivery: delivery),
                    const SizedBox(height: 12),
                    _PlaceCard(
                      icon: LucideIcons.store,
                      color: AppColors.secondary,
                      caption: 'driver.delivery.pickup_from'.tr(),
                      title: delivery.title,
                      place: delivery.branch,
                      footer:
                          ready.isEmpty
                              ? null
                              : _Note(
                                icon: LucideIcons.chefHat,
                                text: 'driver.delivery.ready_note'.tr(
                                  args: [ready],
                                ),
                                color: const Color(0xFFB45309),
                                fill: AppColors.amber.withValues(alpha: 0.1),
                                shrink: true,
                              ),
                    ),
                    const SizedBox(height: 12),
                    _PlaceCard(
                      icon: LucideIcons.user,
                      color: AppColors.primary,
                      caption: 'driver.delivery.deliver_to'.tr(),
                      title: delivery.customer.name,
                      place: delivery.customer,
                      footer:
                          delivery.customer.notes.isEmpty
                              ? null
                              : _Note(
                                icon: LucideIcons.notebookPen,
                                text: 'driver.delivery.customer_note'.tr(
                                  args: [delivery.customer.notes],
                                ),
                                color: const Color(0xFF92400E),
                                iconColor: AppColors.secondary,
                                fill: AppColors.cream,
                                border: AppColors.secondary.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                    ),
                    const SizedBox(height: 12),
                    const _PaidBanner(),
                    if (delivery.status.canCancel) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: onCancel,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.circleX,
                                size: 15,
                                color: AppColors.redDeep,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'driver.cancel.button'.tr(),
                                style: AppTextStyles.cairo(
                                  11,
                                  weight: FontWeight.w700,
                                  color: AppColors.redDeep,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'driver.cancel.before_pickup'.tr(),
                                style: AppTextStyles.cairo(
                                  9.5,
                                  color: AppColors.hint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                15,
                13,
                15,
                13 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.fieldBorder)),
              ),
              child: actions,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final Delivery delivery;

  const _StatusCard({required this.delivery});

  @override
  Widget build(BuildContext context) {
    final accepted = delivery.acceptedAt;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      delivery.orderNumber,
                      style: AppTextStyles.cairo(
                        12.9,
                        weight: FontWeight.w700,
                        lineHeight: 24,
                      ),
                    ),
                    if (accepted != null)
                      Text(
                        'driver.delivery.accepted_at'.tr(
                          args: [
                            DateFormat(
                              'h:mm a',
                              context.locale.languageCode,
                            ).format(accepted),
                          ],
                        ),
                        style: AppTextStyles.cairo(
                          9.2,
                          weight: FontWeight.w600,
                          color: AppColors.hint,
                          lineHeight: 17,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: StatusBadge(
                  label: delivery.status.label,
                  tone: delivery.status.tone,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.fieldBorder),
          ),
          _Stepper(status: delivery.status),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String caption;
  final String title;
  final DeliveryPlace place;
  final Widget? footer;

  const _PlaceCard({
    required this.icon,
    required this.color,
    required this.caption,
    required this.title,
    required this.place,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      caption,
                      style: AppTextStyles.cairo(
                        9.2,
                        color: AppColors.hint,
                        lineHeight: 17,
                      ),
                    ),
                    Text(
                      title.isEmpty ? '—' : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cairo(
                        12,
                        weight: FontWeight.w600,
                        lineHeight: 22,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundAction(
                icon: LucideIcons.phone,
                onTap:
                    place.phone.isEmpty
                        ? null
                        : () => DriverLaunch.call(place.phone),
              ),
              const SizedBox(width: 8),
              _RoundAction(
                icon: LucideIcons.navigation,
                onTap: () => DriverLaunch.navigate(context, place),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.fieldBorder),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(
                  LucideIcons.mapPin,
                  size: 13,
                  color: AppColors.hint,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  place.line.isEmpty ? '—' : place.line,
                  style: AppTextStyles.cairo(
                    10,
                    color: AppColors.muted,
                    lineHeight: 19,
                  ),
                ),
              ),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 10), footer!],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color? iconColor;
  final Color fill;
  final Color? border;

  /// Only as wide as its text (the "ready in" chip).
  final bool shrink;

  const _Note({
    required this.icon,
    required this.text,
    required this.color,
    required this.fill,
    this.iconColor,
    this.border,
    this.shrink = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: AppTextStyles.cairo(
        10,
        weight: shrink ? FontWeight.w600 : FontWeight.w400,
        color: color,
        lineHeight: 19,
      ),
    );
    final note = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Row(
        mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Icon(icon, size: 14, color: iconColor ?? color),
          const SizedBox(width: 6),
          shrink ? Flexible(child: label) : Expanded(child: label),
        ],
      ),
    );
    return shrink
        ? Align(alignment: AlignmentDirectional.centerStart, child: note)
        : note;
  }
}

/// Payment is online only, so the driver never collects money (guide
/// sections 1–2).
class _PaidBanner extends StatelessWidget {
  const _PaidBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.creditCard,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'driver.delivery.paid_note'.tr(),
              style: AppTextStyles.cairo(
                10.5,
                weight: FontWeight.w600,
                color: AppColors.primary,
                lineHeight: 20,
              ),
            ),
          ),
          StatusBadge(
            label: 'driver.delivery.paid'.tr(),
            tone: BadgeTone.success,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// After pickup: tracking with the map (Figma `2467:548`)

class _TrackingLayout extends StatefulWidget {
  final Delivery delivery;
  final Widget actions;

  const _TrackingLayout({
    super.key,
    required this.delivery,
    required this.actions,
  });

  @override
  State<_TrackingLayout> createState() => _TrackingLayoutState();
}

class _TrackingLayoutState extends State<_TrackingLayout> {
  /// Straight-line distance from the driver to the customer (km), from the
  /// device's position; null until known.
  double? _remainingKm;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    final customer = widget.delivery.customer;
    if (!customer.hasLocation) return;
    final position = await Geolocator.getLastKnownPosition();
    if (position == null || !mounted) return;
    final meters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      customer.latitude!,
      customer.longitude!,
    );
    setState(() => _remainingKm = math.max(0, meters / 1000));
  }

  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;
    final customer = delivery.customer;
    final eta = minutesUntil(
      delivery.estimatedDeliveryAt,
      ApiFormat.nowKuwait(),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          Positioned.fill(child: _Map(delivery: delivery)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 0),
              child: Row(
                children: [
                  const _BackButton(),
                  const Spacer(),
                  _StatusPill(status: delivery.status),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: _shadow,
              ),
              padding: EdgeInsets.fromLTRB(
                18,
                10,
                18,
                18 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          LucideIcons.user,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name.isEmpty ? '—' : customer.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cairo(
                                13,
                                weight: FontWeight.w700,
                                lineHeight: 24,
                              ),
                            ),
                            Text(
                              customer.line,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cairo(
                                10,
                                color: AppColors.muted,
                                lineHeight: 19,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _RoundAction(
                        icon: LucideIcons.phone,
                        filled: true,
                        onTap:
                            customer.phone.isEmpty
                                ? null
                                : () => DriverLaunch.call(customer.phone),
                      ),
                      const SizedBox(width: 8),
                      _RoundAction(
                        icon: LucideIcons.navigation,
                        onTap: () => DriverLaunch.navigate(context, customer),
                      ),
                    ],
                  ),
                  if (customer.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _Note(
                      icon: LucideIcons.notebookPen,
                      text: 'driver.delivery.customer_note'.tr(
                        args: [customer.notes],
                      ),
                      color: const Color(0xFF92400E),
                      iconColor: AppColors.secondary,
                      fill: AppColors.cream,
                      border: AppColors.secondary.withValues(alpha: 0.35),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _Stepper(status: delivery.status),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DriverStatBox(
                          value: delivery.orderNumber,
                          caption: 'driver.delivery.order_number'.tr(),
                        ),
                      ),
                      if (eta.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: DriverStatBox(
                            value: eta,
                            caption: 'driver.delivery.eta'.tr(),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      Expanded(
                        child: DriverStatBox(
                          value: formatKm(_remainingKm ?? delivery.distanceKm),
                          caption:
                              (_remainingKm != null
                                      ? 'driver.delivery.remaining'
                                      : 'driver.delivery.distance')
                                  .tr(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  widget.actions,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Google Maps with the branch and the customer. Without the Maps key the
/// tiles stay blank on Android, and iOS shows the blank box ([MapGate]); the
/// buttons still open the navigation apps.
class _Map extends StatelessWidget {
  final Delivery delivery;

  const _Map({required this.delivery});

  @override
  Widget build(BuildContext context) {
    final customer = delivery.customer;
    const blank = ColoredBox(
      color: Color(0xFFF1F3EF),
      child: Center(
        child: Icon(LucideIcons.map, size: 48, color: AppColors.faint),
      ),
    );
    if (!customer.hasLocation) return blank;
    final at = LatLng(customer.latitude!, customer.longitude!);
    // iOS crashes on a map without the key: show the blank box instead.
    return MapGate(
      fallback: blank,
      map:
          (context) => GoogleMap(
            initialCameraPosition: CameraPosition(target: at, zoom: 14),
            markers: {
              Marker(
                markerId: const MarkerId('customer'),
                position: at,
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
                infoWindow: InfoWindow(title: customer.name),
              ),
            },
            // The driver's dot needs the location permission (asked when going
            // online).
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            padding: EdgeInsets.only(
              bottom: MediaQuery.sizeOf(context).height * 0.4,
              top: 60,
            ),
          ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final DeliveryStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _shadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: AppTextStyles.cairo(
              11,
              weight: FontWeight.w700,
              lineHeight: 21,
            ),
          ),
        ],
      ),
    );
  }
}

const _shadow = [
  BoxShadow(color: Color(0x1A000000), blurRadius: 12, offset: Offset(0, 4)),
];

/// The round white back button over the map (start side, pointing back).
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.of(context).maybePop(),
      child: Container(
        width: 38,
        height: 38,
        decoration: const BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          boxShadow: _shadow,
        ),
        child: Icon(
          Directionality.of(context) == TextDirection.rtl
              ? LucideIcons.arrowRight
              : LucideIcons.arrowLeft,
          size: 18,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared pieces

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: child,
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  const _RoundAction({required this.icon, this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color:
                filled
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 16,
            color: filled ? AppColors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// The step buttons the status allows: the main one filled (start side),
/// the optional "I arrived" one outlined.
class _StepButtons extends StatelessWidget {
  final List<DeliveryStep> steps;
  final DeliveryStep? running;
  final ValueChanged<DeliveryStep> onStep;

  const _StepButtons({
    required this.steps,
    required this.running,
    required this.onStep,
  });

  IconData _icon(DeliveryStep step) => switch (step) {
    DeliveryStep.arrivedBranch => LucideIcons.store,
    DeliveryStep.pickedUp => LucideIcons.check,
    DeliveryStep.arrivedCustomer => LucideIcons.mapPin,
    DeliveryStep.delivered => LucideIcons.circleCheck,
  };

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    // Main (filled) first = the start side, as drawn.
    final ordered = [
      ...steps.where((step) => !step.optional),
      ...steps.where((step) => step.optional),
    ];
    return Row(
      children: [
        for (var i = 0; i < ordered.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: DriverButton(
              label: ordered[i].label,
              icon: _icon(ordered[i]),
              outlined: ordered[i].optional,
              loading: running == ordered[i],
              onTap: running == null ? () => onStep(ordered[i]) : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// Accepted → arrived at the branch → picked up → delivered.
class _Stepper extends StatelessWidget {
  final DeliveryStatus status;

  const _Stepper({required this.status});

  static const _order = [
    DeliveryStatus.driverAssigned,
    DeliveryStatus.arrivedAtBranch,
    DeliveryStatus.pickedUp,
    DeliveryStatus.delivered,
  ];

  /// How many of [_order] are done (arrived at the customer still counts as
  /// "picked up").
  int get _done => switch (status) {
    DeliveryStatus.driverAssigned => 1,
    DeliveryStatus.arrivedAtBranch => 2,
    DeliveryStatus.pickedUp || DeliveryStatus.arrivedAtCustomer => 3,
    DeliveryStatus.delivered => 4,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final done = _done;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _order.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(top: 10),
                color: i < done ? AppColors.primary : AppColors.fieldBorder,
              ),
            ),
          SizedBox(
            width: 52,
            child: Column(
              children: [
                _Dot(done: i < done, current: i == done),
                const SizedBox(height: 4),
                Text(
                  'driver.stepper.${_order[i].name}'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cairo(
                    9,
                    weight: i <= done ? FontWeight.w600 : FontWeight.w400,
                    color: i <= done ? AppColors.ink : AppColors.hint,
                    lineHeight: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final bool done;
  final bool current;

  const _Dot({required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color:
            done
                ? AppColors.primary
                : current
                ? AppColors.white
                : AppColors.neutralFill,
        shape: BoxShape.circle,
        border:
            done
                ? null
                : Border.all(
                  color: current ? AppColors.primary : AppColors.fieldBorder,
                  width: current ? 2 : 1,
                ),
      ),
      child:
          done
              ? const Icon(LucideIcons.check, size: 12, color: AppColors.white)
              : current
              ? Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              )
              : null,
    );
  }
}
