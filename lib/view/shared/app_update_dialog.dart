import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/managment/app_update/app_update.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// The update dialog shown by [AppUpdate]. It follows [AppUpdate.current]
/// live: its texts change with the config, it turns forced (no "later", no
/// back) when the installed version falls below the minimum, and it closes
/// itself once there's nothing left to offer.
class AppUpdateDialog extends StatelessWidget {
  const AppUpdateDialog._();

  static Future<void> show(BuildContext context) {
    return showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AppUpdateDialog._(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUpdateInfo?>(
      valueListenable: AppUpdate.current,
      builder: (context, info, _) {
        if (info == null) {
          // Nothing to offer any more (config changed): close.
          // Only while this dialog is the top route: never pop the page below.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
              Navigator.of(context).pop();
            }
          });
          return const SizedBox.shrink();
        }
        return PopScope(canPop: !info.force, child: _content(context, info));
      },
    );
  }

  Widget _content(BuildContext context, AppUpdateInfo info) {
    final language = context.locale.languageCode;
    final title =
        info.title(language) ??
        (info.force ? 'app_update.force_title' : 'app_update.title').tr();
    final message =
        info.message(language) ??
        (info.force ? 'app_update.force_message' : 'app_update.message').tr();
    final color = info.force ? AppColors.error : AppColors.primary;

    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: FloatingMotion(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  info.force ? LucideIcons.shieldAlert : LucideIcons.download,
                  size: 30,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              13,
              color: AppColors.muted,
              lineHeight: 21,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'app_update.versions'.tr(
              args: [info.installedVersion, info.latestVersion],
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              11,
              color: AppColors.muted,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: 'app_update.update'.tr(),
            onTap: () => _openStore(info.storeUrl),
          ),
          if (!info.force) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                AppUpdate.snooze(info);
                Navigator.of(context).pop();
              },
              child: Text(
                'app_update.later'.tr(),
                style: AppTextStyles.cairo(13, color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// A forced dialog stays open: coming back from the store without
  /// updating shows it again.
  Future<void> _openStore(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('AppUpdate: cannot open $url: $error');
    }
  }
}
