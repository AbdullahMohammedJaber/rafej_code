import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// `Intl.defaultLocale` (kept in step with the app language in main.dart).
import 'package:easy_localization/easy_localization.dart' show Intl;
import 'package:rafeg/core/data/request/notifications/notification_request.dart';
import 'package:rafeg/core/data/response/notifications/app_notification.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/firebase_options.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:rafeg/managment/notifications/notifications_badge.dart';
import 'package:rafeg/util/NavigatorObserver/Navigator_observe.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/storge/storge.dart';
import 'package:rafeg/util/storge/storge_key.dart';
import 'package:rafeg/view/professional_services/notifications/notification_router.dart';

/// Push notifications (Firebase Cloud Messaging, project `rfeejproject`),
/// guide section 5:
///
/// - The backend sends each push with an Arabic title + text and a `data`
///   block `{eventType, titleAr, titleEn, bodyAr, bodyEn, referenceType,
///   referenceId}` (read as an [AppNotification]).
/// - A push is **only an alert**: screens always reload from their endpoint,
///   since a push may be late or never arrive.
///
/// The device token is the classic **FCM registration token**
/// (`getToken` / `onTokenRefresh` / `deleteToken`), which is what
/// `notifications/devices` takes ("رمز Firebase"). firebase_messaging 17
/// deprecates them in favour of `register()` / `onRegistered`, which return a
/// Firebase Installation ID (FID) instead: a different send target that the
/// backend would have to support first (open question for Eng. Ola).
///
/// Lifecycle:
/// 1. [init] in `main` (Firebase, the Android channel, tap listeners).
/// 2. [register] once a session screen opens (the shells, the "under review"
///    and "suspended" pages): asks permission, then `POST
///    notifications/devices {token, platform}`; again whenever Firebase
///    renews the token.
/// 3. [unregister] before `auth/logout`; [forget] on any sign-out (deletes
///    the device token, so a later account never gets this one's pushes).
///
/// What a push does:
/// - Background / closed app: the system shows it (icon `ic_notification`,
///   channel [_channelId], see AndroidManifest.xml); a tap opens the app and
///   [NotificationRouter.open] once a home is ready ([attachHome]).
/// - App open: shown as a local notification in the app language, the bell
///   count reloads, [events] tells the open screens (bookings reload, the
///   driver checks the offer) and [NotificationRouter.onReceived] reloads the
///   session for the business status events.
class PushNotifications {
  PushNotifications._();

  /// Same id as `default_notification_channel_id` in AndroidManifest.xml, so
  /// the system-shown pushes use it too. High importance = heads-up + sound.
  static const _channelId = 'rafeg_alerts';
  static const _channel = AndroidNotificationChannel(
    _channelId,
    'إشعارات رفيج',
    description: 'الحجوزات، التوصيلات، الاشتراك وحالة النشاط',
    importance: Importance.high,
  );

  static final _local = FlutterLocalNotificationsPlugin();
  static final _events = StreamController<AppNotification>.broadcast();

  /// Pushes received while the app is open, for the screens on show.
  static Stream<AppNotification> get events => _events.stream;

  static bool _ready = false;

  /// The token registered with the backend in this session.
  static String? _registered;
  static Future<void>? _registering;

  /// A tapped push waiting for a home screen (cold start, login…).
  static AppNotification? _pendingTap;
  static int _homes = 0;

  static FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  // ---------------------------------------------------------------- setup

  /// Called once in `main`, before `runApp`. A Firebase failure never stops
  /// the app: it only runs without push.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
      await _initLocal();

      // App open: the plugin shows it ([_onForeground]) in the app language,
      // so the system banner (Arabic only, iOS) is turned off.
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _onTap(_parse(message.data)),
      );
      // ignore: deprecated_member_use (FCM token, see the class doc)
      _messaging.onTokenRefresh.listen(_onTokenRefresh);

      // Opened by tapping a push while the app was closed.
      final initial = await _messaging.getInitialMessage();
      if (initial != null) _onTap(_parse(initial.data));
      // …or a local notification (shown by the background handler).
      final launch = await _local.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        _onLocalTap(response);
      }
      _ready = true;
    } catch (error, stack) {
      debugPrint('PushNotifications.init failed: $error\n$stack');
    }
  }

  static Future<void> _initLocal() async {
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // Permission is asked by [register] (after login), not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _onLocalTap,
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  // --------------------------------------------------------- registration

  /// Registers this device for the signed-in user. Safe to call often: it
  /// sends only when the token isn't registered yet in this session. Skipped
  /// while a first-login password change is pending (the backend answers
  /// 403 to everything else).
  static Future<void> register() {
    if (!_ready || !HelperAuth.isLoggedIn || HelperAuth.mustChangePassword) {
      return Future.value();
    }
    return _registering ??= _register().whenComplete(() => _registering = null);
  }

  static Future<void> _register() async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await _token();
      if (token == null || token == _registered) return;
      await _send(token);
    } catch (error) {
      // No Google Play services, no APNs (simulator)…: run without push.
      debugPrint('PushNotifications.register failed: $error');
    }
  }

  /// iOS gives the Firebase token only once APNs has answered.
  static Future<String?> _token() async {
    if (Platform.isIOS) {
      var apns = await _messaging.getAPNSToken();
      for (var i = 0; apns == null && i < 5; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        apns = await _messaging.getAPNSToken();
      }
      if (apns == null) return null;
    }
    // ignore: deprecated_member_use (FCM token, see the class doc)
    return _messaging.getToken();
  }

  static Future<void> _send(String token) async {
    final result = await UserCaseState().notificationsUseCase.registerDevice(
      RegisterDeviceRequest(token: token),
    );
    if (result.isSuccess) {
      _registered = token;
      await AppStorage.write(StorageKeys.pushToken, token);
    }
  }

  /// Firebase replaced the token: register the new one (guide: "register
  /// again when the token changes").
  static Future<void> _onTokenRefresh(String token) async {
    if (!HelperAuth.isLoggedIn || HelperAuth.mustChangePassword) return;
    try {
      await _send(token);
    } catch (error) {
      debugPrint('PushNotifications token refresh failed: $error');
    }
  }

  /// Before `auth/logout` (best effort): this device stops getting the
  /// account's pushes.
  static Future<void> unregister() async {
    final token = _registered ?? AppStorage.read<String>(StorageKeys.pushToken);
    if (token == null || token.isEmpty || !HelperAuth.isLoggedIn) return;
    await UserCaseState().notificationsUseCase.unregisterDevice(token);
  }

  /// On any sign-out: forget the token here and delete it in Firebase, so a
  /// token the backend still holds (e.g. an expired session, when unregister
  /// can't run) reaches nobody. The next login gets a new one.
  static Future<void> forget() async {
    final hadToken =
        _registered != null ||
        AppStorage.read<String>(StorageKeys.pushToken) != null;
    _registered = null;
    _pendingTap = null;
    await AppStorage.remove(StorageKeys.pushToken);
    if (!_ready || !hadToken) return;
    try {
      // ignore: deprecated_member_use (FCM token, see the class doc)
      await _messaging.deleteToken();
    } catch (error) {
      debugPrint('PushNotifications.forget failed: $error');
    }
  }

  // ---------------------------------------------------------- home screens

  /// A session's home is on screen (the service provider's or the driver's
  /// shell): register the device and open a push tapped before it was ready.
  static void attachHome() {
    _homes++;
    unawaited(register());
    final pending = _pendingTap;
    if (pending != null) {
      _pendingTap = null;
      // After the home's first frame, so its handlers are set.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onTap(pending));
    }
  }

  static void detachHome() {
    if (_homes > 0) _homes--;
  }

  // ------------------------------------------------------------- receiving

  static Future<void> _onForeground(RemoteMessage message) async {
    final item = _parse(message.data, message.notification);
    unawaited(NotificationsBadge.refresh());
    _events.add(item);
    unawaited(NotificationRouter.onReceived(item));
    // The driver's offer sheet is the alert (sound + vibration) already.
    final offerOnScreen =
        item.eventType == 'DeliveryOffer' &&
        NotificationRouter.driverHandler != null;
    if (!offerOnScreen) {
      await _show(item, message.data, arabic: _arabic);
    }
  }

  static bool get _arabic => (Intl.defaultLocale ?? 'ar').startsWith('ar');

  static Future<void> _show(
    AppNotification item,
    Map<String, dynamic> data, {
    required bool arabic,
  }) async {
    final title = item.title(arabic);
    final body = item.body(arabic);
    if (title.isEmpty && body.isEmpty) return;
    await _local.show(
      // A fresh id per notification, so they stack instead of replacing.
      DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_notification',
          color: AppColors.primary,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  // ----------------------------------------------------------------- taps

  static void _onLocalTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    try {
      final data = jsonDecode(payload);
      if (data is Map) _onTap(_parse(Map<String, dynamic>.from(data)));
    } catch (_) {}
  }

  /// Opens what the push is about, once a home is on screen.
  static void _onTap(AppNotification item) {
    if (item.eventType.isEmpty) return;
    final context = NavigationService.navigatorKey.currentContext;
    if (_homes == 0 || context == null || !HelperAuth.isLoggedIn) {
      // The business events need no screen: the app open already loads
      // `me` and routes by the new status.
      if (!NotificationRouter.isBusinessEvent(item.eventType)) {
        _pendingTap = item;
      }
      return;
    }
    unawaited(NotificationRouter.open(context, item));
    unawaited(NotificationsBadge.refresh());
  }

  /// The push's `data` (every FCM value is a string) as the list's model;
  /// the title / body fall back to the system notification's.
  static AppNotification _parse(
    Map<String, dynamic> data, [
    RemoteNotification? notification,
  ]) {
    final item = AppNotification.fromJson(data);
    if (item.titleAr.isNotEmpty || item.titleEn.isNotEmpty) return item;
    return AppNotification.fromJson({
      ...data,
      'titleAr': notification?.title ?? '',
      'bodyAr': notification?.body ?? '',
    });
  }
}

/// Runs in its own isolate while the app is in the background or closed. A
/// push with a `notification` block is shown by the system; a data-only one
/// would show nothing, so it is shown here (in Arabic: the app language
/// isn't known in this isolate, and it's the backend's own push language).
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  if (message.notification != null) return;
  final item = PushNotifications._parse(message.data);
  await PushNotifications._initLocal();
  await PushNotifications._show(item, message.data, arabic: true);
}
