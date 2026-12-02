import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/provider/service_model.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// A service: name and visibility, description, price and duration; with
/// the catalog permission a show/hide switch, its booking settings and
/// delete.
class ServiceCard extends StatelessWidget {
  final ServiceModel service;

  /// Null hides the switch.
  final ValueChanged<bool>? onActive;
  final VoidCallback? onSettings;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const ServiceCard({
    super.key,
    required this.service,
    this.onActive,
    this.onSettings,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final description = service.description(lang);
    final hasActions =
        onActive != null ||
        onSettings != null ||
        onDelete != null ||
        onEdit != null;
    return DashCard(
      padding: const EdgeInsets.all(15),
      radius: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  service.name(lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cairo(
                    14,
                    weight: FontWeight.w700,
                    lineHeight: 21,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label:
                    (service.isActive
                            ? 'provider.services.visible'
                            : 'provider.services.hidden')
                        .tr(),
                tone: service.isActive ? BadgeTone.done : BadgeTone.neutral,
                fontSize: 10,
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.cairo(
                11,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 16.5,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                DashFormat.money(service.price),
                style: AppTextStyles.cairo(
                  14,
                  weight: FontWeight.w900,
                  color: AppColors.primary,
                  lineHeight: 21,
                ),
              ),
              if (service.durationMinutes != null) ...[
                const SizedBox(width: 10),
                const Icon(LucideIcons.clock, size: 13, color: AppColors.hint),
                const SizedBox(width: 3),
                Text(
                  '${service.durationMinutes} ${'provider.service_form.minutes'.tr()}',
                  style: AppTextStyles.cairo(11, color: AppColors.muted),
                ),
              ],
            ],
          ),
          if (hasActions) ...[
            const SizedBox(height: 10),
            Container(height: 2, color: AppColors.neutralFill),
            const SizedBox(height: 8),
            Row(
              children: [
                if (onActive != null) ...[
                  Text(
                    'provider.services.show'.tr(),
                    style: AppTextStyles.cairo(11, weight: FontWeight.w600),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 44,
                    height: 24,
                    child: FittedBox(
                      child: CupertinoSwitch(
                        value: service.isActive,
                        activeTrackColor: AppColors.primary,
                        onChanged: onActive,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (onEdit != null) ...[
                  _IconButton(icon: LucideIcons.pencil, onTap: onEdit!),
                  const SizedBox(width: 8),
                ],
                if (onSettings != null)
                  _IconButton(icon: LucideIcons.settings2, onTap: onSettings!),
                if (onDelete != null) ...[
                  const SizedBox(width: 8),
                  _IconButton(
                    icon: LucideIcons.trash2,
                    color: AppColors.redDeep,
                    onTap: onDelete!,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconButton({
    required this.icon,
    required this.onTap,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 33,
        height: 33,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}
