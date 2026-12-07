import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:rafeg/util/constants/app_colors.dart';

/// Shared timings so every screen moves at the same pace.
class AppMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 480);

  /// Gap between two staggered items.
  static const Duration stagger = Duration(milliseconds: 55);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Curves.easeOutBack;

  /// True when the user asked the OS to reduce motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  AppMotion._();
}

/// Fades its child in while sliding it up by [offsetY] pixels, once, when it's
/// first built. [delay] lets a screen reveal its sections one after another.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;
  final double offsetX;
  final double beginScale;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.slow,
    this.offsetY = 24,
    this.offsetX = 0,
    this.beginScale = 1,
  });

  /// Item [index] of a list or column: each one starts [AppMotion.stagger]
  /// after the previous. Only the first few are delayed, so items that are
  /// built later while scrolling appear right away.
  // ignore: prefer_const_constructors_in_immutables
  FadeSlideIn.staggered({
    super.key,
    required int index,
    required this.child,
    Duration baseDelay = Duration.zero,
    this.duration = AppMotion.slow,
    this.offsetY = 24,
    this.offsetX = 0,
    this.beginScale = 1,
  }) : delay = baseDelay + AppMotion.stagger * (index < 8 ? index : 0);

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.enter,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        final remaining = 1 - t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              widget.offsetX * remaining,
              widget.offsetY * remaining,
            ),
            child:
                widget.beginScale == 1
                    ? child
                    : Transform.scale(
                      scale: widget.beginScale + (1 - widget.beginScale) * t,
                      child: child,
                    ),
          ),
        );
      },
    );
  }
}

/// A [Column] whose children enter one after another with [FadeSlideIn].
/// Spacers ([SizedBox] without a child) are kept as they are.
class StaggeredColumn extends StatelessWidget {
  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisAlignment mainAxisAlignment;
  final MainAxisSize mainAxisSize;
  final Duration baseDelay;
  final double offsetY;

  const StaggeredColumn({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.max,
    this.baseDelay = Duration.zero,
    this.offsetY = 24,
  });

  @override
  Widget build(BuildContext context) {
    var index = 0;
    // Each wrapper is keyed by its child's key, or else by the child's type
    // and how many siblings of that type came before it. So when a section
    // is shown or hidden, the other children keep their state (form fields
    // included) instead of shifting into each other's wrappers.
    final seen = <Type, int>{};
    Key keyFor(Widget child) {
      if (child.key != null) return ValueKey(child.key);
      final n = seen.update(child.runtimeType, (v) => v + 1, ifAbsent: () => 0);
      return ValueKey('${child.runtimeType}#$n');
    }

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: mainAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: [
        for (final child in children)
          if ((child is SizedBox && child.child == null) ||
              child is Spacer ||
              child is Expanded ||
              child is Flexible)
            child
          else
            // Unlike a lazy list, a column is built all at once, so items past
            // the eighth wait as long as the eighth instead of jumping ahead.
            FadeSlideIn(
              key: keyFor(child),
              delay: baseDelay + AppMotion.stagger * math.min(index++, 8),
              offsetY: offsetY,
              child: child,
            ),
      ],
    );
  }
}

/// Shrinks its child slightly while pressed, for tactile feedback on cards,
/// chips and icon buttons. With a null [onTap] it only shows the child.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final HitTestBehavior behavior;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.behavior = HitTestBehavior.opaque,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: widget.behavior,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: AppMotion.fast,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Cross-fades (with a slight zoom) between loading, empty, error and content
/// states. Children of the same type and key update in place without a fade,
/// so refreshing data doesn't flicker.
class AppStateSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const AppStateSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.medium,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      layoutBuilder:
          (current, previous) => Stack(
            alignment: Alignment.topCenter,
            // Children get the parent's constraints, as without the switcher.
            fit: StackFit.passthrough,
            children: [...previous, if (current != null) current],
          ),
      transitionBuilder:
          (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
              child: child,
            ),
          ),
      child: child,
    );
  }
}

/// Pops between two icons (e.g. a favorite heart) with a springy scale.
class AnimatedToggleIcon extends StatelessWidget {
  final bool value;
  final Widget on;
  final Widget off;

  const AnimatedToggleIcon({
    super.key,
    required this.value,
    required this.on,
    required this.off,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.emphasized,
      switchOutCurve: Curves.easeIn,
      transitionBuilder:
          (child, animation) => ScaleTransition(scale: animation, child: child),
      child: KeyedSubtree(key: ValueKey(value), child: value ? on : off),
    );
  }
}

/// An [IndexedStack] (tabs keep their state) that fades and lifts the newly
/// selected tab in.
class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.enter,
  );

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(_curve),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}

/// A grey shimmering block used to sketch content while it loads.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Shimmering placeholder rows shaped like the app's list cards (a picture
/// block plus a few text lines), shown while a list's first page loads.
class SkeletonList extends StatelessWidget {
  final int count;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  final bool circleAvatar;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.itemHeight = 116,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.circleAvatar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFECEEF1),
      highlightColor: const Color(0xFFF8F9FA),
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder:
            (_, __) => SizedBox(
              height: itemHeight,
              child: Row(
                children: [
                  SkeletonBox(
                    width: circleAvatar ? 52 : 110,
                    height: circleAvatar ? 52 : itemHeight,
                    radius: circleAvatar ? 26 : 8,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonBox(width: 140, height: 14),
                        SizedBox(height: 10),
                        SkeletonBox(width: 100, height: 12),
                        SizedBox(height: 10),
                        SkeletonBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

/// Counts up from 0 to [value] the first time it's shown, and from the old
/// value to the new one when [value] changes (e.g. switching report period).
class CountUpText extends StatelessWidget {
  final num value;
  final String Function(num value) format;
  final TextStyle? style;
  final TextDirection? textDirection;
  final Duration duration;

  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.textDirection,
    this.duration = const Duration(milliseconds: 900),
  });

  @override
  Widget build(BuildContext context) {
    final decimals = value % 1 != 0;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: AppMotion.reduced(context) ? Duration.zero : duration,
      curve: AppMotion.enter,
      builder:
          (context, current, _) => Text(
            // Whole numbers stay whole while counting.
            format(
              decimals
                  ? double.parse(current.toStringAsFixed(1))
                  : current.round(),
            ),
            textDirection: textDirection,
            style: style,
          ),
    );
  }
}

/// [showDialog] with the app's motion: the dialog pops in with a soft zoom
/// over a fading barrier, and shrinks away on close.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: AppMotion.medium,
    pageBuilder: (context, _, __) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.emphasized,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.85, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Gently bobs its child up and down forever, for decorative icons and
/// illustrations (banners, empty states, the splash logo).
class FloatingMotion extends StatefulWidget {
  final Widget child;
  final double distance;
  final Duration period;

  const FloatingMotion({
    super.key,
    required this.child,
    this.distance = 6,
    this.period = const Duration(milliseconds: 2400),
  });

  @override
  State<FloatingMotion> createState() => _FloatingMotionState();
}

class _FloatingMotionState extends State<FloatingMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutSine,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder:
          (context, child) => Transform.translate(
            offset: Offset(0, -widget.distance * _curve.value),
            child: child,
          ),
    );
  }
}

/// Wiggles its child (rotates it back and forth) in short bursts, to draw the
/// eye to something that needs action now (e.g. a new offer's bell).
class Wiggle extends StatefulWidget {
  final Widget child;

  /// Largest tilt, in turns (0.03 ≈ 11°).
  final double angle;

  /// One burst plus the pause after it.
  final Duration period;

  const Wiggle({
    super.key,
    required this.child,
    this.angle = 0.03,
    this.period = const Duration(milliseconds: 1600),
  });

  @override
  State<Wiggle> createState() => _WiggleState();
}

class _WiggleState extends State<Wiggle> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        // The first 40% of the period shakes (fading out), the rest rests.
        final t = _controller.value / 0.4;
        final turns =
            t >= 1 ? 0.0 : math.sin(t * math.pi * 6) * widget.angle * (1 - t);
        return RotationTransition(
          turns: AlwaysStoppedAnimation(turns),
          child: child,
        );
      },
    );
  }
}

/// Gently grows and shrinks its child while [active], like a heartbeat, for
/// something urgent (e.g. a countdown's last seconds). Rests when inactive.
class Pulse extends StatefulWidget {
  final Widget child;
  final bool active;
  final double scale;
  final Duration period;

  const Pulse({
    super.key,
    required this.child,
    this.active = true,
    this.scale = 1.08,
    this.period = const Duration(milliseconds: 900),
  });

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  void _sync() {
    if (widget.active && !AppMotion.reduced(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.animateTo(0, duration: AppMotion.fast);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Pulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1, end: widget.scale).animate(_curve),
      child: widget.child,
    );
  }
}
