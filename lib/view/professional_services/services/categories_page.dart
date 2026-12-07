import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/core/data/response/provider/catalog_category_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/catalog/catalog_categories_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/view/professional_services/services/add_category_page.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// The services' category tree (`GET business/catalog/categories`,
/// `ManageCatalog` for every change, guide section 10): add a main category
/// or a sub-category, edit (Form, `PUT {id}`), show/hide (`PATCH {id}/status`:
/// hiding hides its services and sub-categories), delete (only when empty:
/// the backend refuses otherwise with its message) and move up/down
/// (`PUT categories/order` with the siblings' new order). Keys unconfirmed
/// (`CatalogCategoryModel`).
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CatalogCategoriesCubit(),
      child: const _CategoriesView(),
    );
  }
}

class _CategoriesView extends StatelessWidget {
  const _CategoriesView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CatalogCategoriesCubit>();
    final useCase = UserCaseState().catalogUseCase;

    Future<void> open(Widget page) async {
      final saved = await To(context, page);
      if (saved == true) cubit.load();
    }

    Future<void> delete(CatalogCategoryModel category) async {
      final ok = await confirmAction(
        context,
        title: 'provider.categories.delete_title'.tr(),
        body: 'provider.categories.delete_confirm'.tr(
          namedArgs: {'name': category.name(context.locale.languageCode)},
        ),
        action: 'provider.categories.delete'.tr(),
      );
      if (!ok) return;
      await runListAction(
        () => cubit.act(() => useCase.deleteCategory(category.id!)),
        'provider.categories.deleted',
      );
    }

    /// Swaps [category] with its neighbour and sends the siblings' order.
    Future<void> move(
      List<CatalogCategoryModel> siblings,
      int index,
      int delta,
    ) async {
      final target = index + delta;
      if (target < 0 || target >= siblings.length) return;
      final order = [...siblings];
      final moved = order.removeAt(index);
      order.insert(target, moved);
      await runListAction(
        () => cubit.act(
          () => useCase.reorderCategories([
            for (final item in order)
              if (item.id != null) item.id!,
          ]),
        ),
        'provider.categories.ordered',
      );
    }

    return DashPage(
      title: 'provider.categories.title'.tr(),
      onAdd: () => open(const AddCategoryPage()),
      body: BlocBuilder<
        CatalogCategoriesCubit,
        ListState<CatalogCategoryModel>
      >(
        builder: (context, state) {
          final lang = context.locale.languageCode;

          Widget card(
            CatalogCategoryModel category,
            List<CatalogCategoryModel> siblings,
            int index, {
            CatalogCategoryModel? parent,
          }) {
            final id = category.id;
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: parent == null ? 0 : 24,
                bottom: 8,
              ),
              child: DashItemCard(
                icon:
                    parent == null
                        ? LucideIcons.folder
                        : LucideIcons.cornerDownLeft,
                imageUrl: category.imageUrl,
                title: category.name(lang),
                lines: [
                  if (category.itemsCount != null)
                    'provider.categories.items_count'.tr(
                      args: ['${category.itemsCount}'],
                    ),
                ],
                active: category.isActive,
                onActive:
                    id == null
                        ? null
                        : (active) => runListAction(
                          () => cubit.act(
                            () => useCase.updateCategoryStatus(id, active),
                          ),
                          'provider.categories.status_saved',
                        ),
                actions: [
                  if (id != null && index > 0)
                    DashItemAction(
                      LucideIcons.arrowUp,
                      () => move(siblings, index, -1),
                    ),
                  if (id != null && index < siblings.length - 1)
                    DashItemAction(
                      LucideIcons.arrowDown,
                      () => move(siblings, index, 1),
                    ),
                  if (id != null && parent == null)
                    DashItemAction(
                      LucideIcons.folderPlus,
                      () => open(AddCategoryPage(parent: category)),
                      color: AppColors.primary,
                    ),
                  if (id != null)
                    DashItemAction(
                      LucideIcons.pencil,
                      () => open(AddCategoryPage(category: category)),
                    ),
                  if (id != null)
                    DashItemAction(
                      LucideIcons.trash2,
                      () => delete(category),
                      color: Colors.red,
                    ),
                ],
              ),
            );
          }

          if (state.status == ListStatus.loading && state.items.isEmpty) {
            return const AppStateSwitcher(
              child: Center(key: ValueKey('loading'), child: AppLoader.page()),
            );
          }
          if (state.status == ListStatus.failed && state.items.isEmpty) {
            return AppStateSwitcher(
              child: Center(
                key: const ValueKey('failed'),
                child: TextButton(
                  onPressed: cubit.load,
                  child: Text(
                    '${state.message}\n${'general.retry'.tr()}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cairo(13, color: AppColors.muted),
                  ),
                ),
              ),
            );
          }
          final tree = state.items;
          var order = 0;
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: cubit.load,
            child: ListView(
              key: const ValueKey('list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 90),
              children: [
                if (tree.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 100),
                    child: Text(
                      'provider.categories.empty'.tr(),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.cairo(13, color: AppColors.muted),
                    ),
                  ),
                // Cards enter one after another; keyed by id so a reorder
                // doesn't replay it.
                for (final (index, main) in tree.indexed) ...[
                  FadeSlideIn.staggered(
                    key: main.id == null ? null : ValueKey('c${main.id}'),
                    index: order++,
                    offsetY: 16,
                    child: card(main, tree, index),
                  ),
                  for (final (subIndex, sub) in main.children.indexed)
                    FadeSlideIn.staggered(
                      key: sub.id == null ? null : ValueKey('c${sub.id}'),
                      index: order++,
                      offsetY: 16,
                      child: card(sub, main.children, subIndex, parent: main),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
