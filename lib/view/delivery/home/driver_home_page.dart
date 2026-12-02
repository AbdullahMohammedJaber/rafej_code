import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/managment/notifications/notifications_badge.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/delivery/delivery/delivery_page.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// The driver's home (Figma `2465:562`): greeting, the big available /
/// unavailable switch, company and vehicle, and the active deliveries
/// (`driver/me`, `driver/status`, `driver/deliveries`).
class DriverHomePage extends StatelessWidget {
  /// Opens a tab of the shell (the bell → notifications, avatar → account).
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenAccount;

  const DriverHomePage({
    super.key,
    required this.onOpenNotifications,
    required this.onOpenAccount,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(onBell: onOpenNotifications, onAvatar: onOpenAccount),
            Expanded(
              child: BlocBuilder<DriverCubit, DriverState>(
                builder: (context, state) {
                  final cubit = context.read<DriverCubit>();
                  return AppStateSwitcher(
                    child: switch (state.status) {
                      ListStatus.loading => const Center(
                        key: ValueKey('loading'),
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                      ListStatus.failed => _Failed(
                        key: const ValueKey('failed'),
                        message: state.message,
                        onRetry: cubit.load,
                      ),
                      ListStatus.loaded => RefreshIndicator(
                        key: const ValueKey('loaded'),
                        color: AppColors.primary,
                        onRefresh: () async {
                          await cubit.load();
                          await cubit.checkOffer();
                        },
                        child: _Body(state: state),
                      ),
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onBell;
  final VoidCallback onAvatar;

  const _Header({required this.onBell, required this.onAvatar});

  @override
  Widget build(BuildContext context) {
    final hour = ApiFormat.nowKuwait().hour;
    final name =
        context.select<DriverCubit, String?>((c) => c.state.profile?.name) ??
        HelperAuth.me?.fullName ??
        '';
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.fieldBorder)),
      ),
      child: Row(
        children: [
          Pressable(
            onTap: onAvatar,
            child: Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                gradient: AppGradients.goldDiagonal,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                LucideIcons.user,
                size: 17,
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (hour < 12 ? 'driver.home.morning' : 'driver.home.evening')
                      .tr(),
                  style: AppTextStyles.cairo(
                    11,
                    color: AppColors.muted,
                    lineHeight: 21,
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cairo(
                    12.9,
                    weight: FontWeight.w700,
                    lineHeight: 24,
                  ),
                ),
              ],
            ),
          ),
          Pressable(
            onTap: onBell,
            child: Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: AppColors.neutralFill,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    LucideIcons.bell,
                    size: 17,
                    color: AppColors.muted,
                  ),
                  // Unread notifications (`notifications/unread-count`).
                  ValueListenableBuilder<int>(
                    valueListenable: NotificationsBadge.unread,
                    builder:
                        (context, count, _) =>
                            count == 0
                                ? const SizedBox.shrink()
                                : PositionedDirectional(
                                  top: 7,
                                  end: 7,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: AppColors.redDeep,
                                      shape: BoxShape.circle,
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

class _Body extends StatelessWidget {
  final DriverState state;

  const _Body({required this.state});

  @override
  Widget build(BuildContext context) {
    final profile = state.profile!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 24),
      children: [
        StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            _AvailabilityCard(online: profile.isOnline, busy: state.toggling),
            const SizedBox(height: 14),
            DashCard(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Expanded(
                    child: DriverInfoRow(
                      icon: LucideIcons.building2,
                      caption: 'driver.home.company'.tr(),
                      value: profile.company,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DriverInfoRow(
                      icon: LucideIcons.truck,
                      caption: 'driver.home.vehicle'.tr(),
                      value: [
                        profile.vehicleLabel,
                        profile.plateNumber,
                      ].where((part) => part.isNotEmpty).join(' · '),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'driver.home.active'.tr(),
                    style: AppTextStyles.cairo(
                      12.9,
                      weight: FontWeight.w700,
                      lineHeight: 24,
                    ),
                  ),
                ),
                if (state.deliveries.isNotEmpty)
                  StatusBadge(
                    label: '${state.deliveries.length}',
                    tone: BadgeTone.success,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (state.deliveries.isEmpty)
              _EmptyDeliveries(online: profile.isOnline)
            else
              for (final delivery in state.deliveries) ...[
                _DeliveryCard(delivery: delivery),
                const SizedBox(height: 12),
              ],
            if (profile.isOnline) ...[
              const SizedBox(height: 2),
              const _OfferHint(),
            ],
          ],
        ),
      ],
    );
  }
}

/// The green card with the switch (guide: "a big available / unavailable
/// button"). Going online sends the location; online keeps sending it.
class _AvailabilityCard extends StatelessWidget {
  final bool online;
  final bool busy;

  const _AvailabilityCard({required this.online, required this.busy});

  Future<void> _toggle(BuildContext context) async {
    final result = await context.read<DriverCubit>().setOnline(!online);
    if (!context.mounted) return;
    await showDriverResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: busy ? null : () => _toggle(context),
      pressedScale: 0.98,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient:
              online
                  ? AppGradients.primaryDiagonal
                  : AppGradients.css(135, const [
                    AppColors.slate,
                    AppColors.hint,
                  ]),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'driver.home.status_now'.tr(),
                        style: AppTextStyles.cairo(
                          11,
                          color: AppColors.white.withValues(alpha: 0.7),
                          lineHeight: 21,
                        ),
                      ),
                      Text(
                        (online ? 'driver.home.online' : 'driver.home.offline')
                            .tr(),
                        style: AppTextStyles.cairo(
                          15,
                          weight: FontWeight.w700,
                          color: AppColors.white,
                          lineHeight: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                busy
                    ? const SizedBox(
                      width: 44,
                      height: 24,
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    )
                    : _Toggle(on: online),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color:
                        online
                            ? const Color(0xFF86EFAC)
                            : AppColors.white.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    (online
                            ? 'driver.home.online_hint'
                            : 'driver.home.offline_hint')
                        .tr(),
                    style: AppTextStyles.cairo(
                      10,
                      color: AppColors.white.withValues(alpha: 0.75),
                      lineHeight: 19,
                    ),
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

class _Toggle extends StatelessWidget {
  final bool on;

  const _Toggle({required this.on});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.medium,
      width: 44,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: on ? 0.3 : 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: AnimatedAlign(
        duration: AppMotion.medium,
        curve: AppMotion.enter,
        alignment:
            on
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  final Delivery delivery;

  const _DeliveryCard({required this.delivery});

  @override
  Widget build(BuildContext context) {
    final ready = minutesUntil(
      delivery.estimatedReadyAt,
      ApiFormat.nowKuwait(),
    );
    return DashCard(
      padding: const EdgeInsets.all(13),
      onTap: () => openDelivery(context, delivery.orderId),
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
                      delivery.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cairo(
                        11,
                        weight: FontWeight.w600,
                        lineHeight: 21,
                      ),
                    ),
                    Text(
                      delivery.orderNumber,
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
              StatusBadge(
                label: delivery.status.label,
                tone: delivery.status.tone,
              ),
            ],
          ),
          const SizedBox(height: 10),
          DriverInfoRow(
            icon: LucideIcons.store,
            caption: 'driver.delivery.pickup_from'.tr(),
            value: delivery.branch.line,
            iconBox: 26,
          ),
          const SizedBox(height: 10),
          DriverInfoRow(
            icon: LucideIcons.mapPin,
            color: AppColors.primary,
            caption: 'driver.delivery.deliver_to'.tr(),
            value: [
              delivery.customer.name,
              delivery.customer.line,
            ].where((part) => part.isNotEmpty).join(' - '),
            iconBox: 26,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.fieldBorder),
          ),
          Row(
            children: [
              if (delivery.distanceKm != null)
                _Meta(LucideIcons.route, formatKm(delivery.distanceKm)),
              if (delivery.status.toBranch && ready.isNotEmpty) ...[
                const SizedBox(width: 10),
                _Meta(LucideIcons.chefHat, 'driver.ready_in'.tr(args: [ready])),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: AppGradients.primaryButton,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'driver.home.open_delivery'.tr(),
                  style: AppTextStyles.cairo(
                    10,
                    weight: FontWeight.w700,
                    color: AppColors.white,
                    lineHeight: 19,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTextStyles.cairo(
            10,
            color: AppColors.muted,
            lineHeight: 19,
          ),
        ),
      ],
    );
  }
}

class _EmptyDeliveries extends StatelessWidget {
  final bool online;

  const _EmptyDeliveries({required this.online});

  @override
  Widget build(BuildContext context) {
    return DashCard(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          const Icon(LucideIcons.package, size: 26, color: AppColors.hint),
          const SizedBox(height: 8),
          Text(
            (online ? 'driver.home.empty_online' : 'driver.home.empty_offline')
                .tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              11,
              color: AppColors.muted,
              lineHeight: 19,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferHint extends StatelessWidget {
  const _OfferHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.clock, size: 14, color: AppColors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'driver.home.offer_hint'.tr(),
              style: AppTextStyles.cairo(
                10,
                color: const Color(0xFF1E40AF),
                lineHeight: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _Failed({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.cairo(12.88, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: Text(
                'general.retry'.tr(),
                style: AppTextStyles.cairo(
                  12.88,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a delivery's screen, sharing the shell's [DriverCubit].
Future<void> openDelivery(BuildContext context, int orderId) {
  final cubit = context.read<DriverCubit>();
  return To(
    context,
    BlocProvider.value(value: cubit, child: DeliveryPage(orderId: orderId)),
  );
}
