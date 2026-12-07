import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// "Delivered" can't be undone, so the driver confirms first (Figma
/// `2467:663`, guide section 7, c). True = confirmed.
Future<bool> confirmDelivered(BuildContext context, Delivery delivery) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ConfirmSheet(delivery: delivery),
  );
  return confirmed == true;
}

class _ConfirmSheet extends StatelessWidget {
  final Delivery delivery;

  const _ConfirmSheet({required this.delivery});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: StaggeredColumn(
          offsetY: 16,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.circleCheck,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'driver.confirm.title'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.cairo(
                16,
                weight: FontWeight.w700,
                lineHeight: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'driver.confirm.body'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.cairo(
                10.5,
                color: AppColors.muted,
                lineHeight: 20,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: Column(
                children: [
                  _Row(
                    'driver.delivery.order_number'.tr(),
                    Text(delivery.orderNumber, style: _value),
                  ),
                  const SizedBox(height: 8),
                  _Row(
                    'driver.confirm.customer'.tr(),
                    Text(
                      delivery.customer.name.isEmpty
                          ? '—'
                          : delivery.customer.name,
                      style: _value,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Row(
                    'driver.confirm.payment'.tr(),
                    StatusBadge(
                      label: 'driver.confirm.paid_online'.tr(),
                      tone: BadgeTone.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 217,
                  child: DriverButton(
                    label: 'driver.confirm.submit'.tr(),
                    icon: LucideIcons.check,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 96,
                  child: DriverButton(
                    label: 'dashboard.form.cancel'.tr(),
                    outlined: true,
                    color: AppColors.muted,
                    onTap: () => Navigator.of(context).pop(false),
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

final _value = AppTextStyles.cairo(
  10.5,
  weight: FontWeight.w600,
  lineHeight: 20,
);

class _Row extends StatelessWidget {
  final String label;
  final Widget value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: AppTextStyles.cairo(
            10.5,
            color: AppColors.muted,
            lineHeight: 20,
          ),
        ),
        const Spacer(),
        value,
      ],
    );
  }
}
