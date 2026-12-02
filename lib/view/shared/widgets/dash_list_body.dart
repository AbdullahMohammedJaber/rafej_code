import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/widgets/app_loader.dart';

/// The body of a backend list: a loader, the failure message with a retry,
/// the [emptyKey] text, or the items (pull to refresh).
class DashListBody<T> extends StatelessWidget {
  final ListState<T> state;
  final Future<void> Function() onRefresh;
  final String emptyKey;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final EdgeInsets padding;

  const DashListBody({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.emptyKey,
    required this.itemBuilder,
    this.padding = const EdgeInsets.fromLTRB(15, 15, 15, 90),
  });

  Widget _message(String text, {VoidCallback? retry}) {
    // Scrollable so pull to refresh still works.
    return ListView(
      key: ValueKey(text),
      children: [
        const SizedBox(height: 120),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(12.88, color: AppColors.muted),
          ),
        ),
        if (retry != null)
          Center(
            child: TextButton.icon(
              onPressed: retry,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: Text('general.retry'.tr()),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (state.status == ListStatus.loading && state.items.isEmpty) {
      body = const Center(key: ValueKey('loading'), child: AppLoader.page());
    } else if (state.status == ListStatus.failed && state.items.isEmpty) {
      body = _message(state.message, retry: onRefresh);
    } else if (state.items.isEmpty) {
      body = _message(emptyKey.tr());
    } else {
      body = ListView.separated(
        key: const ValueKey('list'),
        padding: padding,
        itemCount: state.items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder:
            (context, index) => FadeSlideIn.staggered(
              index: index,
              offsetY: 16,
              child: itemBuilder(context, state.items[index]),
            ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: AppStateSwitcher(child: body),
    );
  }
}
