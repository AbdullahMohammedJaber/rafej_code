import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/datasource/dashboard/dashboard_mock_data.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  void _copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    showMessage('dashboard.support.copied'.tr(), value: true);
  }

  @override
  Widget build(BuildContext context) {
    // TODO: open the FAQ and support chat once they exist.
    void comingSoon() => showMessage('general.coming_soon'.tr(), value: true);

    return DashPage(
      title: 'dashboard.support.title'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: [
          StaggeredColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            offsetY: 16,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'dashboard.support.how_can_we_help'.tr(),
                  style: AppTextStyles.cairo(
                    12.88,
                    weight: FontWeight.w600,
                    color: AppColors.muted,
                    lineHeight: 18,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SupportTile(
                icon: LucideIcons.circleHelp,
                label: 'dashboard.support.faq'.tr(),
                onTap: comingSoon,
              ),
              const SizedBox(height: 12),
              _SupportTile(
                icon: LucideIcons.headphones,
                label: 'dashboard.support.contact_support'.tr(),
                onTap: comingSoon,
              ),
              const SizedBox(height: 12),
              Text(
                'dashboard.support.contact_info'.tr(),
                style: AppTextStyles.cairo(
                  13,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                  lineHeight: 18.2,
                ),
              ),
              const SizedBox(height: 10),
              DashCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ContactRow(
                      icon: LucideIcons.phone,
                      label: 'dashboard.support.call_us'.tr(),
                      value: DashboardMockData.supportPhone,
                      onTap: () => _copy(DashboardMockData.supportPhone),
                    ),
                    Container(height: 1.84, color: AppColors.neutralFill),
                    _ContactRow(
                      icon: LucideIcons.mail,
                      label: 'dashboard.support.email_us'.tr(),
                      value: DashboardMockData.supportEmail,
                      onTap: () => _copy(DashboardMockData.supportEmail),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SupportTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DashCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          IconTile(
            icon: icon,
            color: AppColors.primary,
            size: 36,
            iconSize: 18,
            radius: 10,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.cairo(
                12.88,
                weight: FontWeight.w600,
                lineHeight: 18,
              ),
            ),
          ),
          const ForwardChevron(size: 18),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            IconTile(
              icon: icon,
              color: AppColors.primary,
              size: 36,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.cairo(
                      13,
                      weight: FontWeight.w600,
                      lineHeight: 18.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    textDirection: TextDirection.ltr,
                    style: AppTextStyles.cairo(
                      12,
                      color: AppColors.muted,
                      lineHeight: 16.8,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
