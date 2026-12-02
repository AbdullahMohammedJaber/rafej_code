import 'package:flutter/material.dart';

/// A rounded square holding an icon on a 10% tint of [color], or on
/// [gradient] with a white icon.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double? radius;
  final Gradient? gradient;
  final bool circle;

  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 29,
    this.iconSize = 15,
    this.radius,
    this.gradient,
    this.circle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gradient == null ? color.withValues(alpha: 0.1) : null,
        gradient: gradient,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius:
            circle ? null : BorderRadius.circular(radius ?? size * 0.32),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: gradient == null ? color : Colors.white,
      ),
    );
  }
}
