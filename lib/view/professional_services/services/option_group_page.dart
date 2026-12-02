import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/request/catalog/catalog_request.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Edits one option group of a service (Swagger `OptionGroupRequest`), e.g.
/// "Hair length: short / medium / long" with extra prices. Not in Figma;
/// built in the app's form style. Nothing is sent here: the group is part of
/// the service's request, so the backend checks it when the service is saved.
///
/// Pops with the [CatalogOptionGroupRequest].
class OptionGroupPage extends StatefulWidget {
  final CatalogOptionGroupRequest? initial;

  const OptionGroupPage({super.key, this.initial});

  @override
  State<OptionGroupPage> createState() => _OptionGroupPageState();
}

/// Swagger: group and option names are 1–100 characters.
final _nameLimit = LengthLimitingTextInputFormatter(100);

/// The inputs of one option.
class _OptionFields {
  final int? id;
  final TextEditingController nameAr;
  final TextEditingController nameEn;
  final TextEditingController price;
  bool isDefault;

  _OptionFields([CatalogOptionRequest? option])
    : id = option?.id,
      nameAr = TextEditingController(text: option?.nameAr),
      nameEn = TextEditingController(text: option?.nameEn),
      price = TextEditingController(
        text:
            option == null || option.extraPrice == 0
                ? null
                : option.extraPrice.toStringAsFixed(3),
      ),
      isDefault = option?.isDefault ?? false;

  void dispose() {
    nameAr.dispose();
    nameEn.dispose();
    price.dispose();
  }

  CatalogOptionRequest toRequest(int index) => CatalogOptionRequest(
    id: id,
    nameAr: nameAr.text.trim(),
    nameEn: nameEn.text.trim(),
    extraPrice: double.tryParse(price.text) ?? 0,
    isDefault: isDefault,
    sortOrder: index,
  );
}

class _OptionGroupPageState extends State<OptionGroupPage> {
  late final _nameAr = TextEditingController(text: widget.initial?.nameAr);
  late final _nameEn = TextEditingController(text: widget.initial?.nameEn);
  late final _min = TextEditingController(
    text: '${widget.initial?.minSelections ?? 0}',
  );
  late final _max = TextEditingController(
    text: '${widget.initial?.maxSelections ?? 1}',
  );
  late final List<_OptionFields> _options = [
    for (final option in widget.initial?.options ?? const [])
      _OptionFields(option),
    if (widget.initial == null) _OptionFields(),
  ];

  @override
  void dispose() {
    for (final controller in [_nameAr, _nameEn, _min, _max]) {
      controller.dispose();
    }
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      CatalogOptionGroupRequest(
        id: widget.initial?.id,
        nameAr: _nameAr.text.trim(),
        nameEn: _nameEn.text.trim(),
        minSelections: int.tryParse(_min.text) ?? 0,
        maxSelections: int.tryParse(_max.text) ?? 1,
        sortOrder: widget.initial?.sortOrder,
        options: [
          for (final (index, option) in _options.indexed)
            option.toRequest(index),
        ],
      ),
    );
  }

  Widget _number(String key, TextEditingController controller) {
    return DashField(
      label: 'provider.option_group.$key'.tr(),
      child: DashTextInput(
        controller: controller,
        hint: '0',
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return DashPage(
      title:
          (widget.initial == null
                  ? 'provider.option_group.title_add'
                  : 'provider.option_group.title_edit')
              .tr(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          DashField(
            label: 'provider.option_group.name_ar'.tr(),
            child: DashTextInput(
              controller: _nameAr,
              hint: 'provider.option_group.name_ar_hint'.tr(),
              inputFormatters: [_nameLimit],
            ),
          ),
          gap,
          DashField(
            label: 'provider.option_group.name_en'.tr(),
            child: DashTextInput(
              controller: _nameEn,
              hint: 'provider.option_group.name_en_hint'.tr(),
              textDirection: TextDirection.ltr,
              inputFormatters: [_nameLimit],
            ),
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _number('min', _min)),
              const SizedBox(width: 16),
              Expanded(child: _number('max', _max)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'provider.option_group.min_note'.tr(),
            style: AppTextStyles.cairo(
              11,
              weight: FontWeight.w600,
              color: AppColors.muted,
              lineHeight: 18,
            ),
          ),
          gap,
          DashFieldLabel('provider.option_group.options'.tr()),
          const SizedBox(height: 8),
          for (final (index, option) in _options.indexed) ...[
            FadeSlideIn(
              key: ObjectKey(option),
              offsetY: 12,
              child: _OptionCard(
                option: option,
                onChanged: () => setState(() {}),
                onRemove:
                    () => setState(() {
                      _options.removeAt(index).dispose();
                    }),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Pressable(
            onTap: () => setState(() => _options.add(_OptionFields())),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.plus,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'provider.option_group.add_option'.tr(),
                    style: AppTextStyles.cairo(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          DashFormActions(
            saveLabel: 'provider.option_group.save'.tr(),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final _OptionFields option;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _OptionCard({
    required this.option,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return DashCard(
      padding: const EdgeInsets.all(12),
      radius: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DashTextInput(
                  controller: option.nameAr,
                  hint: 'provider.option_group.option_ar'.tr(),
                  inputFormatters: [_nameLimit],
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    LucideIcons.trash2,
                    size: 18,
                    color: AppColors.redDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DashTextInput(
            controller: option.nameEn,
            hint: 'provider.option_group.option_en'.tr(),
            textDirection: TextDirection.ltr,
            inputFormatters: [_nameLimit],
          ),
          const SizedBox(height: 8),
          DashTextInput(
            controller: option.price,
            hint: 'provider.option_group.extra_price'.tr(),
            suffix: 'dashboard.currency_symbol'.tr(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [priceInputFormatter],
          ),
          const SizedBox(height: 8),
          DashSwitchRow(
            label: 'provider.option_group.default'.tr(),
            activeLabel: '',
            inactiveLabel: '',
            value: option.isDefault,
            onChanged: (value) {
              option.isDefault = value;
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}
