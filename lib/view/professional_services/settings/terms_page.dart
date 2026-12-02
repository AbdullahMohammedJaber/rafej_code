import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

const _sections = [
  'intro',
  'services',
  'account',
  'privacy',
  'payments',
  'disclaimer',
  'changes',
];

class TermsPage extends StatefulWidget {
  const TermsPage({super.key});

  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  String? _open = _sections.first;

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'dashboard.terms.title'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14.72, 20, 14.72, 20),
        children: [
          FadeSlideIn(
            offsetY: 12,
            child: Text(
              'dashboard.terms.updated'.tr(),
              style: AppTextStyles.cairo(
                11,
                weight: FontWeight.w600,
                color: AppColors.muted,
                lineHeight: 20.7,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            FadeSlideIn.staggered(
              index: i,
              offsetY: 12,
              child: _Accordion(
                section: _sections[i],
                expanded: _open == _sections[i],
                onTap:
                    () => setState(
                      () => _open = _open == _sections[i] ? null : _sections[i],
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Accordion extends StatelessWidget {
  final String section;
  final bool expanded;
  final VoidCallback onTap;

  const _Accordion({
    required this.section,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.fieldBorder, width: 1.84),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 3.68),
            blurRadius: 11.04,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'dashboard.terms.sections.$section.title'.tr(),
                        style: AppTextStyles.cairo(
                          13,
                          weight: FontWeight.w600,
                          lineHeight: 24.4,
                        ),
                      ),
                    ),
                    // Points forward while closed, down while open.
                    AnimatedRotation(
                      duration: AppMotion.fast,
                      turns: expanded ? 0 : (isRtl ? 0.25 : -0.25),
                      child: Icon(
                        LucideIcons.chevronDown,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.enter,
            alignment: Alignment.topCenter,
            child:
                expanded
                    ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(height: 1.84, color: AppColors.neutralFill),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Text(
                            'dashboard.terms.sections.$section.body'.tr(),
                            style: AppTextStyles.cairo(
                              12,
                              color: AppColors.muted,
                              lineHeight: 19.2,
                            ),
                          ),
                        ),
                      ],
                    )
                    : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
