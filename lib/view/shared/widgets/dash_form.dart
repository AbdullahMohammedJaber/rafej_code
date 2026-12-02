import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';

const double _radius = 11;

BoxDecoration _boxDecoration() => BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(_radius),
  border: Border.all(color: AppColors.fieldBorder),
);

TextStyle get _inputStyle => AppTextStyles.cairo(14, lineHeight: 26.2);

TextStyle get _hintStyle =>
    AppTextStyles.cairo(14, color: AppColors.hint, lineHeight: 26.2);

/// A form field's caption, with an `(اختياري)` note for [optional] fields.
/// [large] is the 14px caption of the product and service forms; the other
/// forms use 12px.
class DashFieldLabel extends StatelessWidget {
  final String label;
  final bool optional;
  final bool large;

  const DashFieldLabel(
    this.label, {
    super.key,
    this.optional = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    // One wrapping text (not a Row), so a long caption in a narrow column
    // (e.g. two fields side by side on a small phone) wraps instead of
    // overflowing.
    return Text.rich(
      TextSpan(
        text: label,
        style: AppTextStyles.cairo(
          large ? 14 : 12,
          weight: FontWeight.w700,
          lineHeight: large ? 26.2 : 22.5,
        ),
        children: [
          if (optional)
            TextSpan(
              text: ' ${'dashboard.form.optional'.tr()}',
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w400,
                color: large ? AppColors.muted : AppColors.hint,
                lineHeight: 22.5,
              ),
            ),
        ],
      ),
    );
  }
}

/// [DashFieldLabel] above [child].
class DashField extends StatelessWidget {
  final String label;
  final bool optional;
  final bool large;
  final Widget child;

  const DashField({
    super.key,
    required this.label,
    required this.child,
    this.optional = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DashFieldLabel(label, optional: optional, large: large),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class DashTextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final double? height;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final IconData? icon;
  final TextDirection? textDirection;

  /// A unit shown at the end of the field: the currency in bold gold, other
  /// units (e.g. `وحدة`, [mutedSuffix]) in grey.
  final String? suffix;
  final bool mutedSuffix;

  const DashTextInput({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.height,
    this.keyboardType,
    this.inputFormatters,
    this.icon,
    this.textDirection,
    this.suffix,
    this.mutedSuffix = false,
  });

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;
    return Container(
      height: height ?? (multiline ? null : 48),
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: multiline ? 12 : 0,
      ),
      decoration: _boxDecoration(),
      child: Row(
        crossAxisAlignment:
            multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.hint),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              minLines: multiline ? maxLines : 1,
              keyboardType:
                  keyboardType ?? (multiline ? TextInputType.multiline : null),
              inputFormatters: inputFormatters,
              textDirection: textDirection,
              cursorColor: AppColors.primary,
              style: _inputStyle,
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: _hintStyle,
              ).copyWith(hintTextDirection: textDirection),
            ),
          ),
          if (suffix != null) ...[
            const SizedBox(width: 8),
            Text(
              suffix!,
              style: AppTextStyles.cairo(
                14,
                weight: mutedSuffix ? FontWeight.w600 : FontWeight.w700,
                color: mutedSuffix ? AppColors.muted : AppColors.secondary,
                lineHeight: 26.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// An input-looking box that opens a picker; shows [value] or [hint].
class DashPickerField extends StatelessWidget {
  final String? value;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final double height;

  const DashPickerField({
    super.key,
    required this.value,
    required this.hint,
    required this.onTap,
    this.icon = LucideIcons.chevronDown,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: _boxDecoration(),
        child: Row(
          children: [
            Expanded(
              // The picked value fades in over the hint.
              child: AnimatedSwitcher(
                duration: AppMotion.fast,
                layoutBuilder:
                    (current, previous) => Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [...previous, if (current != null) current],
                    ),
                child: Text(
                  value ?? hint,
                  key: ValueKey(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: value == null ? _hintStyle : _inputStyle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 14, color: AppColors.hint),
          ],
        ),
      ),
    );
  }
}

/// `حالة الإعلان ............ نشط [switch]`
class DashSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// The product and service forms' look: 14px caption, grey state text
  /// and a light-green switch.
  final bool large;

  /// Replaces `نشط` when on, e.g. `نشطة` for a service.
  final String? activeLabel;

  /// Replaces `غير نشط` when off. Empty labels on both sides hide the text.
  final String? inactiveLabel;

  const DashSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.large = false,
    this.activeLabel,
    this.inactiveLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: DashFieldLabel(label, large: large)),
        Text(
          value
              ? activeLabel ?? 'dashboard.status.active'.tr()
              : inactiveLabel ?? 'dashboard.status.inactive'.tr(),
          style: AppTextStyles.cairo(
            14,
            weight: large ? FontWeight.w400 : FontWeight.w600,
            color: value && !large ? AppColors.primary : AppColors.muted,
            lineHeight: 26.2,
          ),
        ),
        const SizedBox(width: 8),
        // The design's switch is 48×24, smaller than Cupertino's 51×31.
        SizedBox(
          width: 44,
          height: 24,
          child: FittedBox(
            child: CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeTrackColor:
                  large ? AppColors.primaryLight : AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Save (green) and cancel (outlined) buttons at the end of a form.
class DashFormActions extends StatelessWidget {
  final String saveLabel;
  final VoidCallback onSave;

  const DashFormActions({
    super.key,
    required this.saveLabel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GradientButton(
          label: saveLabel,
          onTap: onSave,
          height: 52,
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primary],
          ),
          shadows: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              offset: const Offset(0, 4),
              blurRadius: 12,
            ),
          ],
          fontSize: 12,
        ),
        const SizedBox(height: 12),
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          pressedScale: 0.98,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14.72),
              border: Border.all(color: AppColors.fieldBorder, width: 1.5),
            ),
            child: Text(
              'dashboard.form.cancel'.tr(),
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w700,
                color: AppColors.muted,
                lineHeight: 22.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Digits with up to three decimals (fils), for price inputs.
final priceInputFormatter = FilteringTextInputFormatter.allow(
  RegExp(r'^\d*\.?\d{0,3}'),
);

/// Lets the user pick a photo from the gallery; null when cancelled.
Future<String?> pickGalleryImage() async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    return file?.path;
  } on PlatformException {
    showMessage('general.error'.tr(), value: false);
    return null;
  }
}

/// Lets the user take a photo or pick one from the gallery (a sheet asks
/// which); null when cancelled.
Future<String?> pickImageFromCameraOrGallery(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder:
        (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  LucideIcons.camera,
                  color: AppColors.primary,
                ),
                title: Text(
                  'dashboard.form.camera'.tr(),
                  style: AppTextStyles.cairo(14, weight: FontWeight.w600),
                ),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  LucideIcons.image,
                  color: AppColors.primary,
                ),
                title: Text(
                  'dashboard.form.gallery'.tr(),
                  style: AppTextStyles.cairo(14, weight: FontWeight.w600),
                ),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    return file?.path;
  } on PlatformException {
    showMessage('general.error'.tr(), value: false);
    return null;
  }
}

/// The upload box of the add forms; shows the picked image. [dashed] draws
/// the green dashed frame and upload icon of the add-ad design.
class DashImagePicker extends StatelessWidget {
  final String? path;
  final String hint;
  final VoidCallback onTap;
  final double height;
  final bool dashed;

  const DashImagePicker({
    super.key,
    required this.path,
    required this.hint,
    required this.onTap,
    this.height = 140,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      // Dashed: the add-ad box. Plain: the grey add-product box.
      decoration: BoxDecoration(
        color: dashed ? AppColors.white : AppColors.neutralFill,
        borderRadius: BorderRadius.circular(dashed ? _radius : 14.72),
        border: dashed ? null : Border.all(color: AppColors.fieldBorder),
      ),
      child: _content(),
    );
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child:
          dashed && path == null
              ? CustomPaint(
                foregroundPainter: _DashedBorderPainter(
                  color: AppColors.primary,
                  radius: _radius,
                ),
                child: box,
              )
              : box,
    );
  }

  Widget _content() {
    return path != null
        ? Stack(
          fit: StackFit.expand,
          children: [
            Image.file(File(path!), fit: BoxFit.cover),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0x99000000),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.pencil,
                  size: 14,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        )
        : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (dashed)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.upload,
                  size: 22,
                  color: AppColors.primary,
                ),
              )
            else
              const Icon(
                LucideIcons.imagePlus,
                size: 32,
                color: AppColors.hint,
              ),
            const SizedBox(height: 8),
            Text(
              hint,
              style:
                  dashed
                      ? AppTextStyles.cairo(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                        lineHeight: 26.2,
                      )
                      : AppTextStyles.cairo(
                        12,
                        color: AppColors.muted,
                        lineHeight: 22.5,
                      ),
            ),
          ],
        );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 6.0, gap = 4.0, width = 1.5;
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width;
    final path =
        Path()..addRRect(
          RRect.fromRectAndRadius(
            (Offset.zero & size).deflate(width / 2),
            Radius.circular(radius),
          ),
        );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

/// A bottom sheet listing [options]; resolves to the picked one.
Future<T?> showOptionsSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required String Function(T option) labelOf,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                title,
                style: AppTextStyles.cairo(14.72, weight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (var i = 0; i < options.length; i++)
                    FadeSlideIn.staggered(
                      index: i,
                      baseDelay: AppMotion.stagger * 2,
                      offsetY: 10,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        title: Text(
                          labelOf(options[i]),
                          style: AppTextStyles.cairo(
                            13.2,
                            weight:
                                options[i] == selected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                            color:
                                options[i] == selected
                                    ? AppColors.primary
                                    : AppColors.ink,
                          ),
                        ),
                        trailing:
                            options[i] == selected
                                ? const Icon(
                                  LucideIcons.check,
                                  size: 18,
                                  color: AppColors.primary,
                                )
                                : null,
                        onTap: () => Navigator.of(context).pop(options[i]),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

/// Picks a date then a time (24-hour), from today on; null when cancelled.
/// The result is a plain wall-clock time, meant as Kuwait time.
Future<DateTime?> pickDateTime(BuildContext context, DateTime? current) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final initial = current ?? now;
  final date = await showDatePicker(
    context: context,
    initialDate: initial.isBefore(today) ? today : initial,
    firstDate: today,
    lastDate: DateTime(now.year + 2, 12, 31),
  );
  if (date == null || !context.mounted) return null;
  final time = await pickTime(context, TimeOfDay.fromDateTime(initial));
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

/// A 24-hour time picker; null when cancelled.
Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) {
  return showTimePicker(
    context: context,
    initialTime: initial,
    builder:
        (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
  );
}

/// `yyyy/MM/dd  HH:mm` with Western digits.
String formatDateTime(DateTime value) =>
    DateFormat('yyyy/MM/dd  HH:mm', 'en').format(value);

/// `HH:mm`, as the backend sends and receives times of day.
String formatHhMm(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// Wrapping choice chips: one or several picked. [isSelected] and [onTap]
/// let the caller keep a single value or a set.
class DashChoiceChips<T> extends StatelessWidget {
  final List<T> options;
  final String Function(T option) labelOf;
  final bool Function(T option) isSelected;
  final ValueChanged<T> onTap;

  const DashChoiceChips({
    super.key,
    required this.options,
    required this.labelOf,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          Pressable(
            onTap: () => onTap(option),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected(option) ? AppColors.primary : AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      isSelected(option)
                          ? AppColors.primary
                          : AppColors.fieldBorder,
                ),
              ),
              child: Text(
                labelOf(option),
                style: AppTextStyles.cairo(
                  12,
                  weight: FontWeight.w700,
                  color: isSelected(option) ? AppColors.white : AppColors.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Two fields side by side, stacked when the form is narrower than
/// [minRowWidth] (small phones), so neither label nor input gets squeezed.
class DashFieldPair extends StatelessWidget {
  final Widget first;
  final Widget second;
  final double minRowWidth;

  const DashFieldPair({
    super.key,
    required this.first,
    required this.second,
    this.minRowWidth = 340,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < minRowWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 20), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: first),
            const SizedBox(width: 16),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

/// A form section heading: a short gold bar and the title, with space above
/// it (none for the [first] section).
class DashSectionTitle extends StatelessWidget {
  final String title;
  final bool first;

  const DashSectionTitle(this.title, {super.key, this.first = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 28, bottom: 14),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.cairo(
                16,
                weight: FontWeight.w900,
                color: AppColors.primary,
                lineHeight: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The choices of a field that come from the backend (branches, services,
/// roles…): a small loader while [loading], the [error] with a retry, else
/// [builder].
class DashLoadedChoices extends StatelessWidget {
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final WidgetBuilder builder;

  const DashLoadedChoices({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }
    final message = error;
    if (message != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              message.isEmpty ? 'general.error'.tr() : message,
              style: AppTextStyles.cairo(12, color: AppColors.redDeep),
            ),
          ),
          Pressable(
            onTap: onRetry,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                'general.retry'.tr(),
                style: AppTextStyles.cairo(
                  12,
                  weight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return builder(context);
  }
}

/// A light notice box (info icon + text), e.g. for a part that is waiting
/// on data the app can't read yet.
class DashNotice extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;

  const DashNotice(
    this.text, {
    super.key,
    this.color = AppColors.secondary,
    this.icon = LucideIcons.info,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.cairo(
                12,
                weight: FontWeight.w600,
                color: color,
                lineHeight: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
