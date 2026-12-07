import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/subscription/subscription_models.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/professional_services/subscription/receipt_page.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_formatters.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:url_launcher/url_launcher.dart';

enum _Stage {
  /// The payment page is open (or about to be).
  paying,

  /// Back in the app: checking `payments/{id}`.
  checking,

  /// Still `Pending` after about a minute of checks.
  stillPending,
  paid,
  failed,
}

/// Pays through MyFatoorah (guide, "payment from the app"): opens
/// [PaymentStart.url] in an in-app browser (Custom Tab / SFSafariViewController,
/// not a WebView: some banks refuse WebViews), then reads `payments/{id}`
/// when the user comes back: `Pending` is checked every 3 s for about a
/// minute, `Paid` shows success with the receipt, anything else a failure
/// with a retry. Pops with `true` once paid.
class PaymentPage extends StatefulWidget {
  final PaymentStart payment;

  const PaymentPage({super.key, required this.payment});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> with WidgetsBindingObserver {
  static const _pollEvery = Duration(seconds: 3);
  static const _pollTries = 20;

  /// While the browser is open (iOS keeps the app "resumed" over
  /// SFSafariViewController, so there may be no resume to wait for).
  static const _backgroundEvery = Duration(seconds: 5);

  _Stage _stage = _Stage.paying;
  PaymentModel? _payment;
  String _message = '';
  Timer? _timer;
  bool _browserOpen = false;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _browserOpen) {
      _browserOpen = false;
      _poll();
    }
  }

  Future<void> _open() async {
    _timer?.cancel();
    final run = ++_run;
    setState(() {
      _stage = _Stage.paying;
      _message = '';
    });
    final uri = Uri.tryParse(widget.payment.url);
    var opened = false;
    if (uri != null) {
      try {
        final mode =
            await supportsLaunchMode(LaunchMode.inAppBrowserView)
                ? LaunchMode.inAppBrowserView
                : LaunchMode.externalApplication;
        opened = await launchUrl(uri, mode: mode);
      } catch (_) {
        opened = false;
      }
    }
    if (!mounted || run != _run) return;
    if (!opened) {
      setState(() {
        _stage = _Stage.failed;
        _message = 'subscription.payment.open_failed'.tr();
      });
      return;
    }
    _browserOpen = true;
    _watchInBackground(run);
  }

  /// Checks quietly while the browser is open; stops it once paid.
  void _watchInBackground(int run) {
    _timer = Timer(_backgroundEvery, () async {
      if (!mounted || run != _run || !_browserOpen) return;
      final payment = await _fetch();
      if (!mounted || run != _run || !_browserOpen) return;
      if (payment?.isPaid ?? false) {
        _browserOpen = false;
        try {
          await closeInAppWebView();
        } catch (_) {}
        _show(payment!);
        return;
      }
      _watchInBackground(run);
    });
  }

  Future<PaymentModel?> _fetch() async {
    final result = await UserCaseState().subscriptionUseCase.payment(
      widget.payment.id,
    );
    if (!result.isSuccess) {
      _message = SubmitCubit.messageOf(result);
      return null;
    }
    final json = JsonRead.object(result.data);
    return json == null ? null : PaymentModel.fromJson(json);
  }

  /// Back from the browser: `Pending` is checked every 3 s for ~1 minute.
  Future<void> _poll() async {
    _timer?.cancel();
    final run = ++_run;
    setState(() {
      _stage = _Stage.checking;
      _message = '';
    });
    for (var i = 0; i < _pollTries; i++) {
      final payment = await _fetch();
      if (!mounted || run != _run) return;
      if (payment == null) {
        // The status couldn't be read: let the user check again.
        setState(() => _stage = _Stage.stillPending);
        return;
      }
      if (!payment.isPending) {
        _show(payment);
        return;
      }
      _payment = payment;
      await Future<void>.delayed(_pollEvery);
      if (!mounted || run != _run) return;
    }
    setState(() => _stage = _Stage.stillPending);
  }

  void _show(PaymentModel payment) {
    _timer?.cancel();
    setState(() {
      _payment = payment;
      _stage = payment.isPaid ? _Stage.paid : _Stage.failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Once paid, leaving reports it so the caller reloads.
      canPop: _stage != _Stage.paid,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: DashPage(
        title: 'subscription.payment.title'.tr(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
          // Each stage cross-fades into the next.
          child: AppStateSwitcher(
            child: KeyedSubtree(
              key: ValueKey(_stage),
              child: _content(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final payment = _payment;
    switch (_stage) {
      case _Stage.paying:
        return _Result(
          icon: LucideIcons.creditCard,
          color: AppColors.secondary,
          title: 'subscription.payment.paying'.tr(),
          body: 'subscription.payment.paying_note'.tr(),
          actions: [
            GradientButton(
              label: 'subscription.payment.done_paying'.tr(),
              onTap: _poll,
            ),
            const SizedBox(height: 10),
            OutlineAction(
              icon: LucideIcons.externalLink,
              label: 'subscription.payment.open_again'.tr(),
              onTap: _open,
            ),
          ],
        );
      case _Stage.checking:
        return Column(
          children: [
            const SizedBox(height: 40),
            const AppLoader.page(),
            const SizedBox(height: 16),
            Text(
              'subscription.payment.checking'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.cairo(13, color: AppColors.muted),
            ),
          ],
        );
      case _Stage.stillPending:
        return _Result(
          icon: LucideIcons.hourglass,
          color: AppColors.amber,
          title: 'subscription.payment.pending'.tr(),
          body:
              _message.isNotEmpty
                  ? _message
                  : 'subscription.payment.pending_note'.tr(),
          actions: [
            GradientButton(
              label: 'subscription.payment.check_again'.tr(),
              onTap: _poll,
            ),
          ],
        );
      case _Stage.paid:
        final receipt = payment?.receiptNumber;
        return _Result(
          icon: LucideIcons.circleCheck,
          color: AppColors.primary,
          title: 'subscription.payment.paid'.tr(),
          body:
              payment?.amount == null
                  ? 'subscription.payment.paid_note'.tr()
                  : '${'subscription.payment.paid_note'.tr()}\n'
                      '${DashFormat.money(payment!.amount!)}',
          actions: [
            if (receipt != null) ...[
              GradientButton(
                label: 'subscription.receipt.view'.tr(),
                onTap: () => To(context, ReceiptPage(receiptNumber: receipt)),
              ),
              const SizedBox(height: 10),
            ],
            OutlineAction(
              icon: LucideIcons.check,
              label: 'subscription.payment.finish'.tr(),
              onTap: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      case _Stage.failed:
        final status = payment == null ? null : statusOf(payment.status);
        return _Result(
          icon: LucideIcons.circleX,
          color: AppColors.redDeep,
          title: 'subscription.payment.failed'.tr(),
          body:
              _message.isNotEmpty
                  ? _message
                  : 'subscription.payment.failed_note'.tr(),
          badge: status?.label,
          actions: [
            GradientButton(
              label: 'subscription.payment.retry'.tr(),
              onTap: _open,
            ),
            const SizedBox(height: 10),
            OutlineAction(
              icon: LucideIcons.refreshCw,
              label: 'subscription.payment.check_again'.tr(),
              onTap: _poll,
            ),
          ],
        );
    }
  }
}

class _Result extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String? badge;
  final List<Widget> actions;

  const _Result({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.actions,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      offsetY: 14,
      children: [
        Center(
          child: _PopIn(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: color),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.cairo(17, weight: FontWeight.w800),
        ),
        if (badge != null && badge!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            badge!,
            textAlign: TextAlign.center,
            style: AppTextStyles.cairo(
              12,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: TextAlign.center,
          style: AppTextStyles.cairo(
            13,
            color: AppColors.muted,
            lineHeight: 22,
          ),
        ),
        const SizedBox(height: 28),
        ...actions,
      ],
    );
  }
}

/// Pops the result icon in with a springy zoom.
class _PopIn extends StatelessWidget {
  final Widget child;

  const _PopIn({required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.slow,
      curve: AppMotion.emphasized,
      builder:
          (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}
