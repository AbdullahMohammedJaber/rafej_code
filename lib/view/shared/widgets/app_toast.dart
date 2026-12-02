import 'dart:ui' show ImageFilter;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';

/// The single toast look for the whole app — success, error, warning and info
/// feedback after any operation (backend messages included).
///
/// A frosted glass card slides in from the top edge with a tone-colored icon
/// badge, a short title, the message and a thin countdown line. Tap or swipe
/// it away, hold it to pause; a new toast replaces the current one so
/// messages never stack.
///
/// Call [AppToast] (or `showMessage` in `message_flash.dart`) — never `SnackBar`.
enum ToastType { success, error, warning, info }

enum AppToastPosition { top, bottom }

extension on ToastType {
  Color get color {
    switch (this) {
      case ToastType.success:
        return AppColors.primary;
      case ToastType.error:
        return AppColors.redDeep;
      case ToastType.warning:
        return AppColors.amber;
      case ToastType.info:
        return AppColors.blue;
    }
  }

  IconData get icon {
    switch (this) {
      case ToastType.success:
        return Icons.check_rounded;
      case ToastType.error:
        return Icons.priority_high_rounded;
      case ToastType.warning:
        return Icons.warning_amber_rounded;
      case ToastType.info:
        return Icons.info_outline_rounded;
    }
  }

  String get title => 'toast.$name'.tr();
}

class AppToast {
  const AppToast._();

  static OverlayEntry? _entry;
  static GlobalKey<_AppToastViewState>? _viewKey;
  static String? _currentId;

  static void success(String message, {String? title}) =>
      show(message, type: ToastType.success, title: title);

  static void error(String message, {String? title}) =>
      show(message, type: ToastType.error, title: title);

  static void warning(String message, {String? title}) =>
      show(message, type: ToastType.warning, title: title);

  static void info(String message, {String? title}) =>
      show(message, type: ToastType.info, title: title);

  /// Animates the current toast out, if any.
  static void dismiss() => _viewKey?.currentState?._dismiss();

  static void show(
    String message, {
    required ToastType type,
    String? title,
    AppToastPosition position = AppToastPosition.top,
    Duration? duration,
  }) {
    if (message.trim().isEmpty) return;

    // Rebuilding the same toast (e.g. a cubit emitting twice) would just
    // flicker — keep the one on screen.
    final id = '${type.name}|$message';
    if (_entry != null && _currentId == id) return;

    final overlay = NavigationService.navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    _removeNow();

    switch (type) {
      case ToastType.error:
      case ToastType.warning:
        HapticFeedback.mediumImpact();
      case ToastType.success:
      case ToastType.info:
        HapticFeedback.lightImpact();
    }

    final key = GlobalKey<_AppToastViewState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder:
          (_) => _AppToastView(
            key: key,
            message: message,
            title: title ?? type.title,
            type: type,
            position: position,
            duration: duration ?? _readingTime(message, type),
            onDismissed: () {
              if (identical(_entry, entry)) _removeNow();
            },
          ),
    );

    _entry = entry;
    _viewKey = key;
    _currentId = id;
    overlay.insert(entry);
  }

  static void _removeNow() {
    _entry?.remove();
    _entry = null;
    _viewKey = null;
    _currentId = null;
  }

  /// Long enough to read the message; errors linger a little longer.
  static Duration _readingTime(String message, ToastType type) {
    final base = 2200 + message.length * 45;
    final extra = type == ToastType.error ? 800 : 0;
    return Duration(milliseconds: (base + extra).clamp(2800, 6000));
  }
}

class _AppToastView extends StatefulWidget {
  const _AppToastView({
    super.key,
    required this.message,
    required this.title,
    required this.type,
    required this.position,
    required this.duration,
    required this.onDismissed,
  });

  final String message;
  final String title;
  final ToastType type;
  final AppToastPosition position;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_AppToastView> createState() => _AppToastViewState();
}

class _AppToastViewState extends State<_AppToastView>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 240),
  );
  // The countdown is a timer, not decoration: `preserve` keeps the real
  // reading time when the device has animations disabled.
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _entrance.forward();
    _countdown
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _dismiss();
      })
      ..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    _countdown.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_closing || !mounted) return;
    _closing = true;
    _countdown.stop();
    await _entrance.reverse();
    widget.onDismissed();
  }

  // Holding the toast pauses the countdown so long messages can be read.
  void _pause() => _countdown.stop();

  void _resume() {
    if (!_closing) _countdown.forward();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.type.color;
    final isTop = widget.position == AppToastPosition.top;
    final media = MediaQuery.of(context);

    final slide = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    final fade = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    return Positioned(
      left: 0,
      right: 0,
      top: isTop ? media.padding.top + 10 : null,
      bottom:
          isTop ? null : media.viewInsets.bottom + media.padding.bottom + 90,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, isTop ? -.9 : .9),
                  end: Offset.zero,
                ).animate(slide),
                child: ScaleTransition(
                  scale: Tween<double>(begin: .94, end: 1).animate(slide),
                  child: Semantics(
                    liveRegion: true,
                    container: true,
                    label: '${widget.title}. ${widget.message}',
                    child: Dismissible(
                      key: const ValueKey('app-toast'),
                      direction:
                          isTop ? DismissDirection.up : DismissDirection.down,
                      onDismissed: (_) {
                        _closing = true;
                        widget.onDismissed();
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _dismiss,
                        onLongPressStart: (_) => _pause(),
                        onLongPressEnd: (_) => _resume(),
                        child: _ToastCard(
                          tone: tone,
                          icon: widget.type.icon,
                          title: widget.title,
                          message: widget.message,
                          countdown: _countdown,
                          onClose: _dismiss,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({
    required this.tone,
    required this.icon,
    required this.title,
    required this.message,
    required this.countdown,
    required this.onClose,
  });

  final Color tone;
  final IconData icon;
  final String title;
  final String message;
  final Animation<double> countdown;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);

    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: .08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: tone.withValues(alpha: .16),
              blurRadius: 32,
              spreadRadius: -6,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                // Tone tint over white keeps the card readable on any page
                // while still saying "success" / "error" at a glance.
                color: Color.alphaBlend(
                  tone.withValues(alpha: .05),
                  AppColors.white.withValues(alpha: .94),
                ),
                borderRadius: radius,
                border: Border.all(
                  color: tone.withValues(alpha: .28),
                  width: 1.2,
                ),
              ),
              child: Stack(
                children: [
                  // Glass sheen along the top edge.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 36,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.white.withValues(alpha: .40),
                              AppColors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      12,
                      8,
                      14,
                    ),
                    child: Row(
                      children: [
                        _ToastBadge(icon: icon, color: tone),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.cairo(
                                  14,
                                  weight: FontWeight.w700,
                                  color: tone,
                                  lineHeight: 18,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                message,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.cairo(
                                  13,
                                  weight: FontWeight.w500,
                                  color: AppColors.ink,
                                  lineHeight: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        _ToastCloseButton(onTap: onClose),
                      ],
                    ),
                  ),
                  // Countdown line — shrinks toward the reading-direction end.
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    bottom: 0,
                    child: AnimatedBuilder(
                      animation: countdown,
                      builder:
                          (context, _) => Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(
                              widthFactor: 1 - countdown.value,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: tone,
                                  borderRadius:
                                      const BorderRadiusDirectional.horizontal(
                                        end: Radius.circular(3),
                                      ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: tone.withValues(alpha: .35),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round tone-colored badge that pops in with a spring.
class _ToastBadge extends StatelessWidget {
  const _ToastBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const size = 40.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .3, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder:
          (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: Color.alphaBlend(
              color.withValues(alpha: .25),
              AppColors.white,
            ),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: .35), blurRadius: 12),
          ],
        ),
        child: Icon(
          icon,
          size: size * .52,
          color:
              ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                  ? AppColors.white
                  : AppColors.heading,
        ),
      ),
    );
  }
}

class _ToastCloseButton extends StatelessWidget {
  const _ToastCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).closeButtonLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 20,
        child: const Padding(
          padding: EdgeInsets.all(6),
          child: Icon(Icons.close_rounded, size: 18, color: AppColors.hint),
        ),
      ),
    );
  }
}
