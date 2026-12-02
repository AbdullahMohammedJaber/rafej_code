import 'package:rafeg/core/data/response/provider/catalog_category_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';

/// The catalog's category tree from `GET business/catalog/categories`
/// (`BusinessMember`). Parsed by [CatalogCategoryModel.fromJson] (keys
/// unconfirmed).
class CatalogCategoriesCubit extends ListCubit<CatalogCategoryModel> {
  CatalogCategoriesCubit()
    : super(
        fetch: UserCaseState().catalogUseCase.categories,
        parse: CatalogCategoryModel.fromJson,
      );
}
