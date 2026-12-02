import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_gradients.dart';
import 'package:rafeg/view/shared/widgets/icon_tile.dart';

/// The signed-in user's business logo, from `auth/me` (`business.logoUrl`).
/// A gold store icon stands in when there's no logo, while it loads, or if
/// it fails to load.
class BusinessLogo extends StatelessWidget {
  final double size;
  final double iconSize;
  final double radius;

  const BusinessLogo({
    super.key,
    required this.size,
    required this.iconSize,
    this.radius = 14.72,
  });

  /// The business name by app language (`nameAr` / `nameEn`); the saved
  /// user name when `auth/me` didn't load (offline).
  static String name(BuildContext context) =>
      HelperAuth.me?.business?.name(context.locale.languageCode) ??
      HelperAuth.currentUser?.fullName ??
      '';

  @override
  Widget build(BuildContext context) {
    final placeholder = IconTile(
      icon: LucideIcons.store,
      color: AppColors.secondary,
      gradient: AppGradients.goldDiagonal,
      size: size,
      iconSize: iconSize,
      radius: radius,
    );
    final url = HelperAuth.me?.business?.logoUrl;
    if (url == null) return placeholder;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.logoBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder:
            (context, child, progress) =>
                progress == null ? child : placeholder,
        errorBuilder: (context, error, stack) => placeholder,
      ),
    );
  }
}
