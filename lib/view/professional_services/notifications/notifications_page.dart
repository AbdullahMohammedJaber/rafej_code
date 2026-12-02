import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/managment/notifications/notifications_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/api_format.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/professional_services/notifications/notification_router.dart';

/// Icon and color by the backend's `eventType` family (e.g. `NewBooking`,
/// `BookingCancelledByCustomer` → bookings).
extension on AppNotification {
  (IconData, Color) get look {
    final type = eventType;
    // The driver's events (guide section 5).
    if (type == 'DeliveryCancelled') {
      return (LucideIcons.circleX, AppColors.redDeep);
    }
    if (type.startsWith('Delivery')) {
      return (LucideIcons.package, AppColors.blue);
    }
    if (type.contains('Booking')) return (LucideIcons.calendar, AppColors.blue);
    if (type.contains('Order')) return (LucideIcons.package, AppColors.primary);
    if (type.contains('Subscription') ||
        type.contains('Settlement') ||
        type.contains('BankAccount')) {
      return (LucideIcons.dollarSign, AppColors.secondary);
    }
    if (type.contains('Complaint')) {
      return (LucideIcons.circleAlert, AppColors.amber);
    }
    if (type.startsWith('Ad')) {
      return (LucideIcons.megaphone, AppColors.primaryLight);
    }
    if (type.startsWith('Business')) {
      return (LucideIcons.store, AppColors.primary);
    }
    return (LucideIcons.bell, AppColors.primary);
  }
}

/// `GET notifications`: newest first, paged on scroll, pull to refresh.
/// Tapping one marks it read and opens its screen ([NotificationRouter]);
/// "mark all as read" when any is unread.
class NotificationsPage extends StatelessWidget {
  /// False when shown as a tab (the driver's), not pushed.
  final bool showBack;

  const NotificationsPage({super.key, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationsCubit(),
      child: DashPage(
        title: 'dashboard.notifications.title'.tr(),
        showBack: showBack,
        body: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, state) {
            return AppStateSwitcher(
              child: switch (state.status) {
                NotificationsStatus.loading => const Center(
                  key: ValueKey('loading'),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                NotificationsStatus.failed => _Failed(
                  key: const ValueKey('failed'),
                  message: state.message,
                ),
                NotificationsStatus.loaded => _List(
                  key: const ValueKey('list'),
                  state: state,
                ),
              },
            );
          },
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  final NotificationsState state;

  const _List({super.key, required this.state});

  Future<void> _run(Future<String?> action) async {
    final message = await action;
    if (message != null) showMessage(message, value: false);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationsCubit>();
    final items = state.items;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: cubit.load,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 300) cubit.loadMore();
          return false;
        },
        child:
            items.isEmpty
                ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.6,
                      child: Center(
                        child: Text(
                          'dashboard.notifications.empty'.tr(),
                          style: AppTextStyles.cairo(
                            12.88,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
                : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14.72, 11.04, 14.72, 24),
                  children: [
                    if (state.hasUnread)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => _run(cubit.markAllRead()),
                          child: Text(
                            'dashboard.notifications.mark_all_read'.tr(),
                            style: AppTextStyles.cairo(
                              11.04,
                              weight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 7.36),
                      FadeSlideIn.staggered(
                        key: ValueKey(items[i].id),
                        index: i,
                        offsetY: 16,
                        child: _NotificationCard(
                          item: items[i],
                          onTap: () {
                            _run(cubit.markRead(items[i]));
                            NotificationRouter.open(context, items[i]);
                          },
                        ),
                      ),
                    ],
                    if (state.loadingMore)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator(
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

class _NotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  /// `منذ 5 دقائق` within a day, else the date (both in Kuwait time).
  static String _when(DateTime? createdAt, String locale) {
    if (createdAt == null) return '';
    final now = ApiFormat.toKuwait(DateTime.now());
    final minutes = now.difference(createdAt).inMinutes;
    if (minutes < 24 * 60) {
      return DashFormat.timeAgo(minutes < 1 ? 1 : minutes, long: true);
    }
    return DashFormat.date(createdAt, locale);
  }

  @override
  Widget build(BuildContext context) {
    final arabic = context.locale.languageCode == 'ar';
    final (icon, color) = item.look;

    return DashCard(
      highlighted: !item.isRead,
      padding: const EdgeInsets.all(11.04),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.8,
            height: 36.8,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14.72),
            ),
            child: Icon(icon, size: 16.56, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title(arabic),
                  style: AppTextStyles.cairo(
                    12.88,
                    weight: FontWeight.w700,
                    lineHeight: 18.4,
                  ),
                ),
                const SizedBox(height: 1.84),
                Text(
                  item.body(arabic),
                  style: AppTextStyles.cairo(
                    11.04,
                    color: AppColors.muted,
                    lineHeight: 15.2,
                  ),
                ),
                const SizedBox(height: 3.68),
                Text(
                  _when(item.createdAt, context.locale.languageCode),
                  style: AppTextStyles.cairo(
                    9.2,
                    color: AppColors.hint,
                    lineHeight: 13.8,
                  ),
                ),
              ],
            ),
          ),
          AnimatedOpacity(
            duration: AppMotion.fast,
            opacity: item.isRead ? 0 : 1,
            child: Container(
              width: 7.36,
              height: 7.36,
              margin: const EdgeInsets.only(top: 6),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A failed first load: the backend's message and a retry.
class _Failed extends StatelessWidget {
  final String message;

  const _Failed({super.key, required this.message});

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
            TextButton(
              onPressed: context.read<NotificationsCubit>().load,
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
