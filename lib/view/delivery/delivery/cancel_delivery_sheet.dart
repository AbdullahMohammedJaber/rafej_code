import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/delivery/widgets/driver_widgets.dart';

/// The ready reasons, as drawn (Figma `2466:708`); "other" needs the
/// driver's own text.
const _reasons = ['vehicle', 'branch_late', 'emergency', 'other'];

/// Dropping a delivery (Figma `2466:708`, guide section 7, d): before pickup
/// only, with a required reason (a ready reason + optional details) and the
/// location. The order goes back to the search and isn't offered to this
/// driver again. True when it was dropped.
Future<bool?> showCancelDeliverySheet(BuildContext context, Delivery delivery) {
  final cubit = context.read<DriverCubit>();
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => BlocProvider.value(
          value: cubit,
          child: _CancelSheet(delivery: delivery),
        ),
  );
}

class _CancelSheet extends StatefulWidget {
  final Delivery delivery;

  const _CancelSheet({required this.delivery});

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  final _text = TextEditingController();
  String _reason = _reasons.first;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The ready reason, with the driver's details after it when written.
  String get _fullReason {
    final text = _text.text.trim();
    if (_reason == 'other') return text;
    final label = 'driver.cancel.reasons.$_reason'.tr();
    return text.isEmpty ? label : '$label - $text';
  }

  bool get _valid => _fullReason.isNotEmpty && _fullReason.length <= 300;

  Future<void> _submit() async {
    if (!_valid || _sending) return;
    setState(() => _sending = true);
    final result = await context.read<DriverCubit>().cancel(
      widget.delivery,
      _fullReason,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    await showDriverResult(context, result, successKey: 'driver.cancel.done');
    if (!mounted) return;
    // Done, or refused because the state changed (e.g. already picked up).
    if (result.ok || result.stale) Navigator.of(context).pop(result.ok);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.redDeep.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      LucideIcons.circleX,
                      size: 18,
                      color: AppColors.redDeep,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'driver.cancel.title'.tr(),
                          style: AppTextStyles.cairo(
                            15,
                            weight: FontWeight.w700,
                            lineHeight: 28,
                          ),
                        ),
                        Text(
                          'driver.cancel.notice'.tr(),
                          style: AppTextStyles.cairo(
                            10,
                            color: AppColors.muted,
                            lineHeight: 19,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'driver.cancel.pick_reason'.tr(),
                style: AppTextStyles.cairo(
                  11,
                  weight: FontWeight.w700,
                  lineHeight: 21,
                ),
              ),
              const SizedBox(height: 14),
              for (final reason in _reasons) ...[
                _ReasonTile(
                  label: 'driver.cancel.reasons.$reason'.tr(),
                  selected: _reason == reason,
                  onTap: () => setState(() => _reason = reason),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _text,
                maxLength: 300,
                minLines: 1,
                maxLines: 4,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.cairo(10.5),
                decoration: InputDecoration(
                  counterText: '',
                  hintText:
                      (_reason == 'other'
                              ? 'driver.cancel.text_required'
                              : 'driver.cancel.text_hint')
                          .tr(),
                  hintStyle: AppTextStyles.cairo(10.5, color: AppColors.hint),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 13,
                  ),
                  border: _border(AppColors.fieldBorder),
                  enabledBorder: _border(AppColors.fieldBorder),
                  focusedBorder: _border(AppColors.primary),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 217,
                    child: DriverButton(
                      label: 'driver.cancel.submit'.tr(),
                      fill: AppColors.redDeep,
                      loading: _sending,
                      onTap: _valid ? _submit : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 96,
                    child: DriverButton(
                      label: 'driver.cancel.back'.tr(),
                      outlined: true,
                      color: AppColors.muted,
                      onTap:
                          _sending ? null : () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
}

/// A reason with a radio, green when picked (as drawn).
class _ReasonTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ReasonTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.99,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color:
              selected
                  ? AppColors.primary.withValues(alpha: 0.06)
                  : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                selected
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.fieldBorder,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: AppMotion.medium,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.faint,
                  width: selected ? 2 : 1.5,
                ),
              ),
              child:
                  selected
                      ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                      : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.cairo(
                  11,
                  weight: selected ? FontWeight.w600 : FontWeight.w400,
                  lineHeight: 21,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
