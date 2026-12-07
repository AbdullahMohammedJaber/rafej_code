import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/managment/notifications/notifications_badge.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/delivery/account/driver_account_page.dart';
import 'package:rafeg/view/delivery/home/driver_home_page.dart';
import 'package:rafeg/view/delivery/offer/offer_page.dart';
import 'package:rafeg/view/professional_services/notifications/notification_router.dart';
import 'package:rafeg/view/professional_services/notifications/notifications_page.dart';

enum DriverTab {
  home(LucideIcons.house),
  notifications(LucideIcons.bell),
  account(LucideIcons.user);

  final IconData icon;

  const DriverTab(this.icon);
}

/// The driver's interface (guide sections 7–8, Figma "تطبيق السائق"): home,
/// notifications and account. Owns the [DriverCubit] shared by every driver
/// screen.
///
/// - A new offer (from the 15 s poll, a resume or a notification) opens
///   [OfferPage] at once; accepting goes straight to the delivery.
/// - Back from the background: reload the deliveries and ask for the
///   current offer (push may be late or missing).
class DriverShell extends StatefulWidget {
  const DriverShell({super.key});

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> with WidgetsBindingObserver {
  final _cubit = DriverCubit();
  DriverTab _tab = DriverTab.home;

  /// The offer screen on top, so a second poll doesn't open it twice.
  int? _openOffer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationRouter.driverHandler = _onNotification;
    NotificationsBadge.refresh();
    _pushes = PushNotifications.events.listen(_onPush);
    // After the handler is set: a push tapped at launch goes through it.
    PushNotifications.attachHome();
  }

  StreamSubscription<AppNotification>? _pushes;

  /// A push while the app is open (guide section 5): only an alert, so the
  /// data is asked again (the offer sheet opens from [DriverCubit]).
  void _onPush(AppNotification item) {
    switch (item.eventType) {
      case 'DeliveryOffer':
        _cubit.checkOffer();
        _cubit.reloadDeliveries();
      case 'DeliveryCancelled':
        _cubit.load();
    }
  }

  @override
  void dispose() {
    _pushes?.cancel();
    PushNotifications.detachHome();
    WidgetsBinding.instance.removeObserver(this);
    if (NotificationRouter.driverHandler == _onNotification) {
      NotificationRouter.driverHandler = null;
    }
    _cubit.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.load();
      _cubit.checkOffer();
      NotificationsBadge.refresh();
    }
  }

  void _open(DriverTab tab) {
    setState(() => _tab = tab);
    // Leaving the notifications may have read some.
    if (tab != DriverTab.notifications) NotificationsBadge.refresh();
  }

  /// A tapped notification (guide section 5, driver's events).
  Future<void> _onNotification(AppNotification item) async {
    switch (item.eventType) {
      case 'DeliveryOffer':
        // A manual assignment shows directly in the deliveries.
        await _cubit.checkOffer();
        await _cubit.reloadDeliveries();
        if (_cubit.state.offer == null && mounted) _open(DriverTab.home);
      case 'DeliveryCancelled':
        await _cubit.load();
        if (mounted) _open(DriverTab.home);
    }
  }

  /// [context] is under the shell's [BlocProvider].
  Future<void> _showOffer(BuildContext context, DeliveryOffer offer) async {
    if (_openOffer == offer.assignmentId) return;
    _openOffer = offer.assignmentId;
    // Over the home, as drawn.
    _open(DriverTab.home);
    // The deliveries before accepting: the accepted one is the new one
    // (a driver may have several when the admin raised the limit).
    final before = {for (final d in _cubit.state.deliveries) d.orderId};
    final accepted = await showOfferSheet(context, offer);
    _openOffer = null;
    _cubit.offerClosed();
    if (!accepted || !mounted || !context.mounted) return;
    // Go to the accepted delivery (it now shows in `driver/deliveries`).
    await _cubit.reloadDeliveries();
    if (!mounted || !context.mounted) return;
    final added = _cubit.state.deliveries.where(
      (delivery) => !before.contains(delivery.orderId),
    );
    // Not found (yet): the home's list shows it.
    if (added.isEmpty) return;
    openDelivery(context, added.first.orderId);
  }

  Widget _page(DriverTab tab) => switch (tab) {
    DriverTab.home => DriverHomePage(
      onOpenNotifications: () => _open(DriverTab.notifications),
      onOpenAccount: () => _open(DriverTab.account),
    ),
    DriverTab.notifications => const NotificationsPage(showBack: false),
    DriverTab.account => const DriverAccountPage(),
  };

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocListener<DriverCubit, DriverState>(
        listenWhen:
            (previous, current) =>
                current.offer != null &&
                current.offer?.assignmentId != previous.offer?.assignmentId,
        listener: (context, state) => _showOffer(context, state.offer!),
        child: PopScope(
          canPop: _tab == DriverTab.home,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _open(DriverTab.home);
          },
          child: Scaffold(
            backgroundColor: AppColors.surface,
            body: FadeIndexedStack(
              index: _tab.index,
              children: [for (final tab in DriverTab.values) _page(tab)],
            ),
            bottomNavigationBar: _BottomNav(current: _tab, onTap: _open),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final DriverTab current;
  final ValueChanged<DriverTab> onTap;

  const _BottomNav({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.97),
        border: const Border(
          top: BorderSide(color: AppColors.fieldBorder, width: 0.92),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 45, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final tab in DriverTab.values)
                _NavItem(
                  tab: tab,
                  selected: tab == current,
                  onTap: () => onTap(tab),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final DriverTab tab;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.hint;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMotion.medium,
              curve: AppMotion.enter,
              width: 29.44,
              height: 29.44,
              decoration: BoxDecoration(
                color:
                    selected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(tab.icon, size: 16.56, color: color),
            ),
            const SizedBox(height: 1.84),
            // One line: a long label (e.g. in English) shrinks to fit.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'driver.tabs.${tab.name}'.tr(),
                maxLines: 1,
                style: AppTextStyles.cairo(
                  8.28,
                  weight: FontWeight.w600,
                  color: color,
                  lineHeight: 12.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
