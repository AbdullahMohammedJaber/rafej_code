import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

// Built after the web dashboard's "معلومات الاشتراك" card (Figma 2013:8164):
// a titled card with an icon chip, grey rounded rows (icon, label, value)
// and the green "تجديد الاشتراك" button; receipts use the dashboard's
// stat cards (colored top line, icon chip, big value). No mobile design.

/// `1 يناير 2026` in the app language, or `—`.
String subscriptionDate(BuildContext context, DateTime? date) =>
    date == null ? '—' : DashFormat.date(date, context.locale.languageCode);

/// A plan price's name from the backend (`شهري`, `تجربة مجانية`…).
String periodLabel(BuildContext context, PlanPrice price) {
  final name = price.name.of(context.locale.languageCode);
  return name.isNotEmpty ? name : durationLabel(price);
}

/// `14 يوم` / `1 شهر` / `1 سنة` from `durationType` + `durationValue`.
String durationLabel(PlanPrice price) {
  final key = switch (price.durationType) {
    'Day' => 'subscription.period.days',
    'Month' => 'subscription.period.months',
    'Year' => 'subscription.period.years',
    _ => null,
  };
  return key == null
      ? '${price.durationValue} ${price.durationType}'
      : key.tr(args: ['${price.durationValue}']);
}

/// A limit type in the app language (`limitType` is a code, with no label
/// from the backend); an unknown one shows as sent.
String limitLabel(PlanLimit limit) {
  final key = switch (limit.type) {
    'Branches' => 'branches',
    'Staff' => 'staff',
    'CatalogItems' => 'catalog_items',
    'ActiveOffers' => 'active_offers',
    'ServiceStaff' => 'service_staff',
    _ => null,
  };
  return key == null ? limit.type : 'subscription.limit_type.$key'.tr();
}

/// A subscription or payment status: the app's wording for the known ones,
/// else the backend's value as is.
({String label, BadgeTone tone}) statusOf(String status) {
  final key = status.toLowerCase();
  final known = switch (key) {
    'active' => BadgeTone.done,
    'trial' => BadgeTone.info,
    'paid' => BadgeTone.done,
    'pending' || 'pendingpayment' || 'scheduled' => BadgeTone.pending,
    'expired' || 'cancelled' || 'canceled' || 'failed' => BadgeTone.danger,
    _ => null,
  };
  if (known == null) return (label: status, tone: BadgeTone.neutral);
  return (label: 'subscription.status.$key'.tr(), tone: known);
}

/// The web card: icon chip + title, then [children].
class SubscriptionSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final bool highlighted;

  const SubscriptionSection({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return DashCard(
      highlighted: highlighted,
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(
                icon: icon,
                color: AppColors.primary,
                size: 34,
                iconSize: 17,
                circle: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.cairo(
                    14,
                    weight: FontWeight.w700,
                    lineHeight: 21,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (children.isNotEmpty) const SizedBox(height: 12),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// The web card's grey row: `[icon] label ........ value`.
class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;

  /// Shown instead of [value], e.g. a status badge.
  final Widget? valueWidget;
  final Color? valueColor;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.valueWidget,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.neutralFill),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.muted),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTextStyles.cairo(
              11.5,
              weight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child:
                  valueWidget ??
                  Text(
                    value ?? '—',
                    textAlign: TextAlign.end,
                    style: AppTextStyles.cairo(
                      12,
                      weight: FontWeight.w700,
                      color: valueColor ?? AppColors.ink,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An outlined button (the web's secondary action, e.g. "أرشيف الاشتراك").
class OutlineAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const OutlineAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cairo(
                  12,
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

/// The dashboard's statistic card: a colored top line, an icon chip, a big
/// value and its label.
class StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const StatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.fieldBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 3, color: color),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon: icon, color: color, size: 32, iconSize: 16),
                const SizedBox(height: 10),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cairo(
                    15,
                    weight: FontWeight.w800,
                    lineHeight: 22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppTextStyles.cairo(
                    11,
                    weight: FontWeight.w600,
                    color: AppColors.muted,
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

/// A plan limit: `label ..... used / max` with a bar (or "unlimited").
class LimitRow extends StatelessWidget {
  final PlanLimit limit;

  const LimitRow({super.key, required this.limit});

  @override
  Widget build(BuildContext context) {
    final max = limit.max;
    final used = limit.used;
    final ratio =
        max == null || used == null || max <= 0
            ? null
            : (used / max).clamp(0.0, 1.0);
    final full = !limit.canAdd;
    final value =
        max == null
            ? 'subscription.unlimited'.tr()
            : used == null
            ? '$max'
            : '$used / $max';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                limitLabel(limit),
                style: AppTextStyles.cairo(12, weight: FontWeight.w600),
              ),
            ),
            Text(
              value,
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w700,
                color: full ? AppColors.redDeep : AppColors.primary,
              ),
            ),
          ],
        ),
        if (ratio != null) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: AppColors.neutralFill,
              color: full ? AppColors.redDeep : AppColors.primary,
            ),
          ),
        ],
      ],
    );
  }
}

/// The body of a [DataCubit] screen: a loader, the failure with a retry, or
/// [builder] with the value (pull to refresh).
class DataBody<T> extends StatelessWidget {
  final DataState<T> state;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T value) builder;

  const DataBody({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final value = state.value;
    final Widget body;
    if (value != null) {
      body = KeyedSubtree(
        key: const ValueKey('value'),
        child: builder(context, value),
      );
    } else if (state.status == ListStatus.failed) {
      body = ListView(
        key: const ValueKey('failed'),
        children: [
          const SizedBox(height: 120),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              state.message,
              textAlign: TextAlign.center,
              style: AppTextStyles.cairo(12.88, color: AppColors.muted),
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: Text('general.retry'.tr()),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ),
        ],
      );
    } else {
      body = const Center(key: ValueKey('loading'), child: AppLoader.page());
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: AppStateSwitcher(child: body),
    );
  }
}
