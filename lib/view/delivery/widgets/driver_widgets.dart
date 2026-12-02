import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/managment/driver/driver_cubit.dart';
import 'package:rafeg/managment/driver/driver_location.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';
import 'package:url_launcher/url_launcher.dart';

/// Calls and navigation from the driver's screens (guide section 7, c:
/// "navigation buttons to the branch then the customer, and call buttons").
class DriverLaunch {
  DriverLaunch._();

  /// The backend sends `965XXXXXXXX`; a bare local number gets `+965`.
  static Future<void> call(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final number = digits.startsWith('965') ? '+$digits' : '+965$digits';
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok) showMessage('general.error'.tr(), value: false);
  }

  /// Google Maps directions, or Apple Maps on iOS when the driver picks it.
  static Future<void> navigate(
    BuildContext context,
    DeliveryPlace place,
  ) async {
    Uri google;
    Uri? apple;
    if (place.hasLocation) {
      final at = '${place.latitude},${place.longitude}';
      google = Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': at,
      });
      apple = Uri.https('maps.apple.com', '/', {'daddr': at});
    } else if (place.line.isNotEmpty) {
      google = Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': place.line,
      });
      apple = Uri.https('maps.apple.com', '/', {'q': place.line});
    } else {
      AppToast.warning('driver.delivery.no_location'.tr());
      return;
    }
    var target = google;
    if (Platform.isIOS) {
      final picked = await showModalBottomSheet<Uri>(
        context: context,
        backgroundColor: AppColors.white,
        builder:
            (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(LucideIcons.map),
                    title: Text('driver.delivery.google_maps'.tr()),
                    onTap: () => Navigator.of(context).pop(google),
                  ),
                  ListTile(
                    leading: const Icon(LucideIcons.mapPinned),
                    title: Text('driver.delivery.apple_maps'.tr()),
                    onTap: () => Navigator.of(context).pop(apple),
                  ),
                ],
              ),
            ),
      );
      if (picked == null) return;
      target = picked;
    }
    final ok = await launchUrl(target, mode: LaunchMode.externalApplication);
    if (!ok) showMessage('general.error'.tr(), value: false);
  }
}

/// Explains a location problem, with a button to the system settings
/// (guide section 14: "location refused: can't go online; explain and open
/// the settings").
Future<void> showLocationProblem(
  BuildContext context,
  LocationProblem? problem,
) async {
  final open = await showAppDialog<bool>(
    context: context,
    builder:
        (context) => AlertDialog(
          backgroundColor: AppColors.white,
          title: Text(
            'driver.location.title'.tr(),
            style: AppTextStyles.cairo(16, weight: FontWeight.w700),
          ),
          content: Text(
            DriverCubit.problemText(problem),
            style: AppTextStyles.cairo(13.2, color: AppColors.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'dashboard.form.cancel'.tr(),
                style: AppTextStyles.cairo(13.2, color: AppColors.muted),
              ),
            ),
            if (problem != LocationProblem.failed)
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  'driver.location.open_settings'.tr(),
                  style: AppTextStyles.cairo(
                    13.2,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
  );
  if (open == true && problem != null) {
    await DriverLocation.openSettings(problem);
  }
}

/// Shows a [DriverResult]: the location explanation, or the message.
Future<void> showDriverResult(
  BuildContext context,
  DriverResult result, {
  String? successKey,
}) async {
  if (result.problem != null) {
    await showLocationProblem(context, result.problem);
    return;
  }
  if (result.ok) {
    final text =
        result.message.isNotEmpty ? result.message : successKey?.tr() ?? '';
    if (text.isNotEmpty) showMessage(text, value: true);
    return;
  }
  if (result.message.isNotEmpty) showMessage(result.message, value: false);
}

extension DeliveryStatusTone on DeliveryStatus {
  BadgeTone get tone => switch (this) {
    DeliveryStatus.driverAssigned ||
    DeliveryStatus.arrivedAtBranch => BadgeTone.pending,
    DeliveryStatus.pickedUp ||
    DeliveryStatus.arrivedAtCustomer => BadgeTone.info,
    DeliveryStatus.delivered => BadgeTone.done,
    _ => BadgeTone.neutral,
  };
}

/// A gold or green rounded icon tile with a caption and a value (the home's
/// company / vehicle row and the delivery's places).
class DriverInfoRow extends StatelessWidget {
  final IconData icon;
  final String caption;
  final String value;
  final Color color;
  final double iconBox;
  final int maxLines;

  const DriverInfoRow({
    super.key,
    required this.icon,
    required this.caption,
    required this.value,
    this.color = AppColors.secondary,
    this.iconBox = 30,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: iconBox,
          height: iconBox,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(iconBox / 3),
          ),
          child: Icon(icon, size: iconBox / 2, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                caption,
                style: AppTextStyles.cairo(
                  9.2,
                  color: AppColors.hint,
                  lineHeight: 16.6,
                ),
              ),
              Text(
                value.isEmpty ? '—' : value,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cairo(
                  maxLines > 1 ? 10.5 : 11,
                  weight: FontWeight.w600,
                  lineHeight: maxLines > 1 ? 18 : 20.7,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A grey number + caption box (order number, time, distance).
class DriverStatBox extends StatelessWidget {
  final String value;
  final String caption;

  /// White on a white sheet (the offer); grey otherwise.
  final bool white;

  const DriverStatBox({
    super.key,
    required this.value,
    required this.caption,
    this.white = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        color: white ? AppColors.white : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Column(
        children: [
          Text(
            value.isEmpty ? '—' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cairo(
              12,
              weight: FontWeight.w700,
              lineHeight: 22,
            ),
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cairo(
              9,
              color: AppColors.muted,
              lineHeight: 17,
            ),
          ),
        ],
      ),
    );
  }
}

/// The grey drag handle at the top of the driver's sheets.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.faint,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// `2.4 كم`
String formatKm(double? km) =>
    km == null ? '' : 'driver.km'.tr(args: [km.toStringAsFixed(1)]);

/// Minutes until [at] (Kuwait wall-clock), `8 د`; empty when unknown or past.
String minutesUntil(DateTime? at, DateTime nowKuwait) {
  if (at == null) return '';
  final minutes = at.difference(nowKuwait).inMinutes;
  if (minutes <= 0) return 'driver.ready_now'.tr();
  return 'driver.minutes'.tr(args: ['$minutes']);
}

/// The driver's 44–48 high buttons: filled green gradient, or outlined in
/// [color] (reject, back, "I arrived").
class DriverButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final Color color;

  /// A solid fill instead of the green gradient (the red "confirm drop").
  final Color? fill;

  const DriverButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
    this.outlined = false,
    this.color = AppColors.primary,
    this.fill,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = outlined ? color : AppColors.white;
    return Pressable(
      onTap: loading ? null : onTap,
      pressedScale: 0.98,
      child: Opacity(
        opacity: onTap == null && !loading ? 0.5 : 1,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: outlined ? AppColors.white : fill,
            gradient:
                outlined || fill != null ? null : AppGradients.primaryButton,
            borderRadius: BorderRadius.circular(12),
            border:
                outlined
                    ? Border.all(color: color.withValues(alpha: 0.45))
                    : null,
          ),
          child: Center(
            child:
                loading
                    ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                    : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cairo(
                              12,
                              weight: FontWeight.w700,
                              color: foreground,
                              lineHeight: 22,
                            ),
                          ),
                        ),
                        if (icon != null) ...[
                          const SizedBox(width: 6),
                          Icon(icon, size: 16, color: foreground),
                        ],
                      ],
                    ),
          ),
        ),
      ),
    );
  }
}
