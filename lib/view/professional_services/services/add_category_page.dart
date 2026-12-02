import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/core/data/response/provider/catalog_category_model.dart';
import 'package:rafeg/managment/catalog/category_form_cubit.dart';
import 'package:rafeg/managment/registration/registration_cubit.dart'
    show SubmitStatus;
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Adds a services category (`POST business/catalog/categories`, Form,
/// `ManageCatalog`). Not in Figma; built in the app's form style.
///
/// [parent]: a new sub-category of this main category (`ParentCategoryId`);
/// none = a main category. [category]: edit it instead (`PUT {id}`, Form):
/// names, a new image (replaces the old) or `RemoveImage`.
class AddCategoryPage extends StatelessWidget {
  final CatalogCategoryModel? category;
  final CatalogCategoryModel? parent;

  const AddCategoryPage({super.key, this.category, this.parent});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CategoryFormCubit(),
      child: _AddCategoryView(category: category, parent: parent),
    );
  }
}

class _AddCategoryView extends StatefulWidget {
  final CatalogCategoryModel? category;
  final CatalogCategoryModel? parent;

  const _AddCategoryView({this.category, this.parent});

  @override
  State<_AddCategoryView> createState() => _AddCategoryViewState();
}

class _AddCategoryViewState extends State<_AddCategoryView> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  String? _image;
  bool _removeImage = false;

  CatalogCategoryModel? get _editing => widget.category;

  @override
  void initState() {
    super.initState();
    final category = _editing;
    if (category == null) return;
    _nameAr.text = category.nameAr;
    _nameEn.text = category.nameEn;
  }

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final image = _image;
    final request = CatalogCategoryRequest(
      nameAr: _nameAr.text.trim(),
      nameEn: _nameEn.text.trim(),
      parentCategoryId: widget.parent?.id,
      image: image == null ? null : File(image),
      removeImage: _removeImage && image == null,
    );
    final cubit = context.read<CategoryFormCubit>();
    final id = _editing?.id;
    if (id != null) {
      cubit.update(id, request);
    } else {
      cubit.create(request);
    }
  }

  void _onState(BuildContext context, CategoryFormState state) {
    switch (state.status) {
      case SubmitStatus.loading:
        showBoatToast();
      case SubmitStatus.success:
        closeAllLoading();
        showMessage(
          state.message.isNotEmpty
              ? state.message
              : 'provider.category_form.saved'.tr(),
          value: true,
        );
        Navigator.of(context).pop(true);
      case SubmitStatus.failure:
        closeAllLoading();
        showMessage(state.message, value: false);
      case SubmitStatus.idle:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return BlocListener<CategoryFormCubit, CategoryFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _onState,
      child: DashPage(
        title:
            _editing != null
                ? 'provider.category_form.title_edit'.tr()
                : widget.parent != null
                ? 'provider.category_form.title_sub'.tr(
                  args: [widget.parent!.name(context.locale.languageCode)],
                )
                : 'provider.category_form.title'.tr(),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: StaggeredColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            offsetY: 16,
            children: [
              DashField(
                large: true,
                label: 'provider.category_form.image'.tr(),
                optional: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DashImagePicker(
                      path: _image,
                      hint:
                          (_editing?.imageUrl != null && !_removeImage
                                  ? 'provider.business_profile.replace_image'
                                  : 'provider.category_form.image_hint')
                              .tr(),
                      onTap: () async {
                        final path = await pickImageFromCameraOrGallery(
                          context,
                        );
                        if (path != null) setState(() => _image = path);
                      },
                    ),
                    if (_editing?.imageUrl != null &&
                        !_removeImage &&
                        _image == null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => setState(() => _removeImage = true),
                          child: Text(
                            'provider.business_profile.remove_image'.tr(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              gap,
              DashField(
                large: true,
                label: 'provider.category_form.name_ar'.tr(),
                child: DashTextInput(
                  controller: _nameAr,
                  hint: 'provider.category_form.name_ar_hint'.tr(),
                ),
              ),
              gap,
              DashField(
                large: true,
                label: 'provider.category_form.name_en'.tr(),
                child: DashTextInput(
                  controller: _nameEn,
                  hint: 'provider.category_form.name_en_hint'.tr(),
                  textDirection: TextDirection.ltr,
                ),
              ),
              gap,
              DashFormActions(
                saveLabel: 'provider.category_form.save'.tr(),
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
