import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';

/// Runs a list action (`ListCubit.act`) behind the loading overlay and shows
/// the backend's message, or [successKey] when it sent none.
Future<bool> runListAction(
  Future<({bool ok, String message})> Function() action,
  String successKey,
) async {
  showBoatToast();
  final result = await action();
  closeAllLoading();
  showMessage(
    result.message.isNotEmpty
        ? result.message
        : result.ok
        ? successKey.tr()
        : 'general.error'.tr(),
    value: result.ok,
  );
  return result.ok;
}

/// A yes/no dialog for a destructive or important action; true = confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool danger = true,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder:
        (context) => AlertDialog(
          backgroundColor: AppColors.white,
          title: Text(
            title,
            style: AppTextStyles.cairo(16, weight: FontWeight.w700),
          ),
          content: Text(
            body,
            style: AppTextStyles.cairo(13.2, color: AppColors.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'dashboard.form.cancel'.tr(),
                style: AppTextStyles.cairo(13.2, color: AppColors.muted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                action,
                style: AppTextStyles.cairo(
                  13.2,
                  weight: FontWeight.w700,
                  color: danger ? AppColors.redDeep : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
  );
  return confirmed == true;
}

/// A small icon action on a [DashItemCard].
class DashItemAction {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const DashItemAction(this.icon, this.onTap, {this.color = AppColors.ink});
}

/// A list row of the management screens: an image or icon, a title, lines
/// under it, an optional warning, an optional active switch and icon
/// actions.
class DashItemCard extends StatelessWidget {
  final String title;
  final List<String> lines;
  final IconData icon;
  final String? imageUrl;
  final Widget? badge;
  final String? warning;
  final bool? active;
  final ValueChanged<bool>? onActive;
  final List<DashItemAction> actions;
  final VoidCallback? onTap;

  const DashItemCard({
    super.key,
    required this.title,
    this.lines = const [],
    this.icon = LucideIcons.circle,
    this.imageUrl,
    this.badge,
    this.warning,
    this.active,
    this.onActive,
    this.actions = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return DashCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (url != null && url.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    url,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, __, ___) => IconTile(
                          icon: icon,
                          color: AppColors.primary,
                          size: 46,
                          iconSize: 20,
                        ),
                  ),
                )
              else
                IconTile(
                  icon: icon,
                  color: AppColors.primary,
                  size: 46,
                  iconSize: 20,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cairo(
                              13.5,
                              weight: FontWeight.w800,
                              lineHeight: 20,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 6),
                          badge!,
                        ],
                      ],
                    ),
                    for (final line in lines)
                      if (line.trim().isNotEmpty)
                        Text(
                          line,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cairo(
                            11.04,
                            color: AppColors.muted,
                            lineHeight: 16.5,
                          ),
                        ),
                  ],
                ),
              ),
              if (active != null && onActive != null)
                SizedBox(
                  width: 44,
                  height: 24,
                  child: FittedBox(
                    child: CupertinoSwitch(
                      value: active!,
                      activeTrackColor: AppColors.primary,
                      onChanged: onActive,
                    ),
                  ),
                ),
            ],
          ),
          if (warning != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  LucideIcons.triangleAlert,
                  size: 14,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    warning!,
                    style: AppTextStyles.cairo(
                      10.5,
                      weight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(height: 0.92, color: AppColors.neutralFill),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final action in actions)
                  Pressable(
                    onTap: action.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Icon(action.icon, size: 18, color: action.color),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
