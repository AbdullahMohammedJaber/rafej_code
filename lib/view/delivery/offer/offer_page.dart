import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';

/// A new delivery offer as a sheet over the home (Figma `2465:695`, guide
/// section 7, b): the business, branch and its address, the customer's area
/// only, delivery and branch distances, when the order is ready, the fee,
/// and a countdown to `expiresAt`, with reject and accept.
///
/// The countdown is computed from `expiresAt` against the device clock (both
/// UTC), never from when the sheet opened, and never extended. When it ends
/// the sheet closes; accepting late returns 409 "offer expired".
/// True when accepted.
Future<bool> showOfferSheet(BuildContext context, DeliveryOffer offer) async {
  final cubit = context.read<DriverCubit>();
  final accepted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    // Only the buttons (or the end of the countdown) close it.
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.white,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => BlocProvider.value(
          value: cubit,
          child: PopScope(canPop: false, child: _OfferSheet(offer: offer)),
        ),
  );
  return accepted == true;
}

class _OfferSheet extends StatefulWidget {
  final DeliveryOffer offer;

  const _OfferSheet({required this.offer});

  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<_OfferSheet> {
  Timer? _ticker;
  late Duration _left = _remaining();
  late final Duration _total =
      _left > Duration.zero ? _left : const Duration(seconds: 30);
  bool _accepting = false;
  bool _rejecting = false;
  bool _closed = false;

  DeliveryOffer get _offer => widget.offer;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    _alert();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Sound and strong vibration (guide section 5: `DeliveryOffer`).
  Future<void> _alert() async {
    for (var i = 0; i < 3 && mounted; i++) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 600));
    }
  }

  Duration _remaining() {
    final expires = _offer.expiresAt;
    if (expires == null) return const Duration(seconds: 30);
    return expires.difference(ApiFormat.nowKuwait());
  }

  void _close(bool accepted) {
    if (_closed || !mounted) return;
    _closed = true;
    _ticker?.cancel();
    Navigator.of(context).pop(accepted);
  }

  void _tick() {
    if (_offer.expiresAt == null || _closed) return;
    final left = _remaining();
    if (left <= Duration.zero) {
      if (_accepting) return;
      showDriverResult(
        context,
        DriverResult(ok: false, message: 'driver.offer.expired'.tr()),
      );
      _close(false);
      return;
    }
    if (mounted) setState(() => _left = left);
  }

  Future<void> _accept() async {
    if (_accepting || _rejecting) return;
    setState(() => _accepting = true);
    final result = await context.read<DriverCubit>().accept(_offer);
    if (!mounted) return;
    setState(() => _accepting = false);
    await showDriverResult(
      context,
      result,
      successKey: 'driver.offer.accepted',
    );
    if (result.ok || result.stale) _close(result.ok);
  }

  Future<void> _reject() async {
    if (_accepting || _rejecting) return;
    setState(() => _rejecting = true);
    final result = await context.read<DriverCubit>().reject(_offer);
    if (!mounted) return;
    setState(() => _rejecting = false);
    // Rejected, expired or withdrawn: either way the offer is gone.
    if (!result.ok && !result.stale) {
      await showDriverResult(context, result);
      return;
    }
    _close(false);
  }

  /// The offer left `offers/current` while the sheet is open (cancelled by
  /// the restaurant or the admin, or given to another driver): close it
  /// (guide section 14). Not while a button's answer is awaited: that
  /// answer decides.
  void _onDriverState(BuildContext context, DriverState state) {
    if (_accepting || _rejecting || _closed) return;
    if (state.offer?.assignmentId == _offer.assignmentId) return;
    showDriverResult(
      context,
      DriverResult(ok: false, message: 'driver.offer.withdrawn'.tr()),
    );
    _close(false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DriverCubit, DriverState>(
      listenWhen:
          (previous, current) =>
              previous.offer?.assignmentId != current.offer?.assignmentId,
      listener: _onDriverState,
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final seconds = (_left.inMilliseconds / 1000).ceil().clamp(0, 9999);
    final progress =
        _total.inMilliseconds == 0
            ? 0.0
            : (_left.inMilliseconds / _total.inMilliseconds).clamp(0.0, 1.0);
    final ready = minutesUntil(_offer.estimatedReadyAt, ApiFormat.nowKuwait());
    final pickup = [
      _offer.businessName,
      _offer.branchName,
    ].where((part) => part.isNotEmpty).join(' · ');

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        // Rebuilt every tick: the entrance plays once (each part keeps its
        // wrapper), so only the countdown moves after that.
        child: StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          offsetY: 18,
          children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Wiggle(
                    child: Icon(
                      LucideIcons.bell,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'driver.offer.title'.tr(),
                        style: AppTextStyles.cairo(
                          15,
                          weight: FontWeight.w700,
                          lineHeight: 28,
                        ),
                      ),
                      Text(
                        'driver.offer.ends_in'.tr(args: ['$seconds']),
                        style: AppTextStyles.cairo(
                          10,
                          color: AppColors.muted,
                          lineHeight: 19,
                        ),
                      ),
                    ],
                  ),
                ),
                _Countdown(seconds: seconds, progress: progress),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: Column(
                children: [
                  _RouteRow(
                    icon: LucideIcons.store,
                    color: AppColors.secondary,
                    caption: 'driver.delivery.pickup_from'.tr(),
                    title: pickup,
                    subtitle: _offer.branchAddress,
                  ),
                  const SizedBox(height: 12),
                  _RouteRow(
                    icon: LucideIcons.mapPin,
                    color: AppColors.primary,
                    caption: 'driver.offer.customer_area'.tr(),
                    title: _offer.customerArea,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DriverStatBox(
                    value: formatKm(_offer.distanceToBranchKm),
                    caption: 'driver.offer.to_branch'.tr(),
                    white: true,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DriverStatBox(
                    value: formatKm(_offer.deliveryDistanceKm),
                    caption: 'driver.offer.delivery_distance'.tr(),
                    white: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DriverStatBox(
                    value:
                        ready.isEmpty ? '' : 'driver.within'.tr(args: [ready]),
                    caption: 'driver.offer.ready'.tr(),
                    white: true,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DriverStatBox(
                    value:
                        _offer.deliveryFee == null
                            ? ''
                            : DashFormat.money(_offer.deliveryFee!),
                    caption: 'driver.offer.fee'.tr(),
                    white: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 217,
                  child: DriverButton(
                    label: 'driver.offer.accept'.tr(),
                    icon: LucideIcons.check,
                    loading: _accepting,
                    onTap: _rejecting ? null : _accept,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 96,
                  child: DriverButton(
                    label: 'driver.offer.reject'.tr(),
                    color: AppColors.redDeep,
                    outlined: true,
                    loading: _rejecting,
                    onTap: _accepting ? null : _reject,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String caption;
  final String title;
  final String subtitle;

  const _RouteRow({
    required this.icon,
    required this.color,
    required this.caption,
    required this.title,
    this.subtitle = '',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 15, color: color),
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
                style: AppTextStyles.cairo(
                  11,
                  weight: FontWeight.w600,
                  lineHeight: 21,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: AppTextStyles.cairo(
                    10,
                    color: AppColors.muted,
                    lineHeight: 19,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The small ring with the seconds left ("25ث"); red for the last 10.
class _Countdown extends StatelessWidget {
  final int seconds;
  final double progress;

  const _Countdown({required this.seconds, required this.progress});

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 10;
    final color = urgent ? AppColors.redDeep : AppColors.primary;
    return Pulse(
      active: urgent,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
            CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              backgroundColor: color.withValues(alpha: 0.15),
              color: color,
            ),
            Center(
              child: Text(
                'driver.offer.seconds_short'.tr(args: ['$seconds']),
                style: AppTextStyles.cairo(
                  11,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
