import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

/// Layout of the dashboard's inner screens: a white header with a centered
/// title (and a back button on pushed screens) over the grey surface.
class DashPage extends StatelessWidget {
  final String title;
  final Widget body;
  final bool showBack;
  final VoidCallback? onAdd;

  const DashPage({
    super.key,
    required this.title,
    required this.body,
    this.showBack = true,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DashHeader(title: title, showBack: showBack),
            Expanded(child: body),
          ],
        ),
      ),
      // Bottom-left in Arabic, 15 from the edge as drawn.
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: onAdd == null ? null : AddButton(onTap: onAdd!),
    );
  }
}

class DashHeader extends StatelessWidget {
  final String title;
  final bool showBack;

  const DashHeader({super.key, required this.title, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      // 11 + the 29.4 back button + 11, or 11 + the title + 11 without it.
      height: showBack ? 53.4 : 42.9,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14.72),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.fieldBorder, width: 0.92),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: AppTextStyles.cairo(
              12.88,
              weight: FontWeight.w700,
              lineHeight: 18.4,
            ),
          ),
          // As drawn: the back button sits at the end (left in Arabic) and
          // points out of the screen.
          if (showBack)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Pressable(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 29.44,
                  height: 29.44,
                  decoration: const BoxDecoration(
                    color: AppColors.neutralFill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 16.56,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The square gold "+" button of list screens.
class AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const AddButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 44.16,
        height: 44.16,
        decoration: BoxDecoration(
          gradient: AppGradients.goldDiagonal,
          borderRadius: BorderRadius.circular(14.72),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(alpha: 0.4),
              offset: const Offset(0, 7.36),
              blurRadius: 22.08,
            ),
          ],
        ),
        child: const Icon(
          LucideIcons.plus,
          size: 20.24,
          color: AppColors.white,
        ),
      ),
    );
  }
}

/// A grey section caption above a card, e.g. `المنتجات`.
class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: AppTextStyles.cairo(
          11.04,
          weight: FontWeight.w600,
          color: AppColors.muted,
          lineHeight: 14.72,
        ),
      ),
    );
  }
}

/// A chevron pointing towards the reading direction's end.
class ForwardChevron extends StatelessWidget {
  final double size;
  final Color color;

  const ForwardChevron({
    super.key,
    this.size = 15,
    this.color = AppColors.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Icon(
      Directionality.of(context) == TextDirection.rtl
          ? LucideIcons.chevronLeft
          : LucideIcons.chevronRight,
      size: size,
      color: color,
    );
  }
}
