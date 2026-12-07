import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';

/// Asks for the reason of rejecting a pending booking or cancelling a
/// confirmed one (`{reason}`, up to 500 characters; the customer receives
/// it). Resolves to the typed reason, or null when dismissed. Not in Figma.
///
/// TODO: call it from the booking actions once the bookings list is parsed
/// (`BookingsUseCase.reject` / `cancel` need the backend's booking id).
Future<String?> showBookingReasonSheet(
  BuildContext context, {
  required String titleKey,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ReasonSheet(titleKey: titleKey),
  );
}

class _ReasonSheet extends StatefulWidget {
  final String titleKey;

  const _ReasonSheet({required this.titleKey});

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        child: StaggeredColumn(
          offsetY: 16,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.titleKey.tr(),
              style: AppTextStyles.cairo(15, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'provider.booking_actions.reason_note'.tr(),
              style: AppTextStyles.cairo(11, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            DashTextInput(
              controller: _reason,
              hint: 'provider.booking_actions.reason_hint'.tr(),
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            DashFormActions(
              saveLabel: 'provider.booking_actions.send'.tr(),
              onSave: () => Navigator.of(context).pop(_reason.text.trim()),
            ),
          ],
        ),
      ),
    );
  }
}
