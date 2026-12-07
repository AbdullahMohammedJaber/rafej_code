import 'dart:async';

import 'package:bot_toast/bot_toast.dart';
import 'package:device_preview/device_preview.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_storage/get_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rafeg/core/config/env.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/app_update/app_update.dart';
import 'package:rafeg/managment/notifications/push_notifications.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/animation/app_page_transitions.dart';
import 'package:rafeg/util/app_text_scaler.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/util/storge/token_storage.dart';
import 'package:rafeg/view/auth/session_router.dart';
import 'package:rafeg/view/auth/login_page.dart';
import 'package:rafeg/view/professional_services/subscription/subscription_gate.dart';
import 'package:rafeg/view/shared/missing_env_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Keys and addresses come from `.env` (bundled asset, or
  // `--dart-define-from-file`). Read them before anything touches the API.
  // Without them nothing else can work: say so instead of failing later.
  await Env.load();
  if (Env.missing.isNotEmpty) {
    debugPrint(
      'Missing env values ${Env.missing}: fill them in .env '
      '(see .env.example), then stop and run again.',
    );
    runApp(MissingEnvApp(missing: Env.missing));
    return;
  }
  // Cairo is bundled in assets/google_fonts/: never fetch fonts from
  // fonts.gstatic.com (fails offline and on blocked networks). A weight
  // missing from the folder then throws in debug instead of downloading.
  GoogleFonts.config.allowRuntimeFetching = false;

  await GetStorage.init();
  await TokenStorage.init();
  await EasyLocalization.ensureInitialized();
  // Firebase + push (registered with the backend once a session opens).
  await PushNotifications.init();
  // Update dialog from Remote Config (needs Firebase; never waits).
  AppUpdate.init();

  DioClient.onSessionExpired = () => toRemoveAll(const LoginPage());
  // Status and permissions can change: reload `auth/me` after each refresh.
  DioClient.onSessionRenewed =
      () => unawaited(UserCaseState().authUseCase.me());
  // Any request refused for having no active subscription offers the plans.
  DioClient.onSubscriptionRequired = SubscriptionGate.show;

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/language',
      fallbackLocale: const Locale('ar'),
      startLocale: const Locale('ar'),
      // Add the app-wide cubits here with a MultiBlocProvider.
      // Device preview (frame + device picker) is for debug/profile only;
      // release builds run the app as is.
      child: DevicePreview(
        enabled: !kReleaseMode,
        builder: (_) => const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final botToastBuilder = BotToastInit();

  /// Picked once (the locale refresher rebuilds the tree). With a saved
  /// session it's the loading page, which loads `auth/me` first.
  late final Widget _home = SessionRouter.start();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'app_name'.tr(),
      debugShowCheckedModeBanner: false,
      navigatorKey: NavigationService.navigatorKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        textTheme: GoogleFonts.cairoTextTheme(),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: const AppPageTransitionsBuilder(),
          },
        ),
      ),
      navigatorObservers: [BotToastNavigatorObserver()],
      home: _home,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      builder: (context, child) {
        child = botToastBuilder(context, child);
        // Built under DevicePreview's MediaQuery, so the fixed text scale
        // (AppTextScaler: the design's sizes, enlarged a little)
        // applies to the previewed device's metrics, not the host window's.
        final app = _LocaleRefresher(child: child);
        return DevicePreview.appBuilder(
          context,
          Builder(
            builder:
                (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const AppTextScaler()),
                  child: app,
                ),
          ),
        );
      },
    );
  }
}

/// Rebuilds every screen once the app language changes.
///
/// `'key'.tr()` reads the translations without depending on the locale, so
/// `const` screens (and any widget that doesn't read the locale) would keep
/// their old text while only the text direction flips. Marking the whole
/// tree dirty refreshes the text and keeps each screen's state.
class _LocaleRefresher extends StatefulWidget {
  final Widget child;

  const _LocaleRefresher({required this.child});

  @override
  State<_LocaleRefresher> createState() => _LocaleRefresherState();
}

class _LocaleRefresherState extends State<_LocaleRefresher> {
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Localizations only switches once the new translations are loaded.
    final locale = Localizations.localeOf(context);
    // Read by the API headers and by DioClient to pick message_Ar/message_En;
    // easy_localization doesn't set it.
    Intl.defaultLocale = locale.languageCode;
    if (_locale != null && locale != _locale) {
      void rebuild(Element element) {
        element.markNeedsBuild();
        element.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    }
    _locale = locale;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
