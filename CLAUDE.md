# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Rafeg (رفيج) — one Flutter app (Android + iOS) with **two interfaces chosen by the user's account**: the **driver** (delivery-company drivers) and the **service provider** (salons, centers… and their employees). The admin panel, the delivery-company panel and restaurants/stores are web-only and must **not** be built here — anything outside these two interfaces was removed on purpose. Arabic-first (RTL, `startLocale`/`fallbackLocale` = `ar`), UI implemented from Figma. The backend is an ASP.NET API (documented by the backend guide + Swagger).

## Backend rules (from the project manager — mandatory)

- **The backend is the source of truth.** If the backend (guide or Swagger) differs from the Figma design, the current UI, or any other file — field name, response shape, step order, business rule, error message — follow the backend and adapt the UI to it.
- **Important objections are not worked around.** If something seems to break the user experience, cannot be implemented, or looks clearly wrong, do not change it your own way or skip it. Stop that part and raise it with the project manager, Eng. Ola (المهندسة علا), before implementing.
- **Never build on assumptions.** Anything unclear in the guide or in Swagger is a question for Eng. Ola, not a guess. List open questions for the user instead of inventing endpoints, fields or rules.

## Business rules (from Eng. Ola, for web and mobile)

- Every business (نشاط) registers → the admin reviews and approves it → it picks a package (subscription). Customers only see a business that is **approved + activated + has an active subscription**.
- Payment is **online only, through MyFatoorah** — there is no cash payment for orders. **Bookings are paid at the shop.**
- Refunds happen outside the platform; the admin only records them in the system. The app has no refund action.
- The platform supports Arabic and English, and every backend message comes in both (`messageAr` / `messageEn`, picked in `DioClient` by `Intl.defaultLocale`, which `_LocaleRefresher` in `main.dart` keeps in sync with the app language).

## Backend API (Swagger)

- **`docs/` is git-ignored** (guide, Swagger copy, `endpoints.md`, `release.md`, legal and store texts): it exists only on this machine, so a fresh clone lacks it. Ask the user for it rather than assuming it is gone.
- **The mobile guide (backend's app guide) v1.5 is saved at `docs/guide/mobile-guide-v1.5.pdf`** (32 pages; sections 9–13 = the service provider, 6–8 = the driver). Read the relevant section before building or changing a screen. When a new version arrives, add it beside this one and update this line.
- The backend guide explains the full picture and the scenarios; Swagger on the **test server** is the live documentation of every field and request shape. Swagger UI: https://api.rfeej.com/swagger/index.html. A local copy of the spec is at `docs/api/swagger-v1.json`; re-download it from `https://api.rfeej.com/swagger/v1/swagger.json` when the backend changes. Auth: `Bearer` JWT.
- Server address per environment (test / production) comes from Eng. Ola. It lives in **`.env`** (`API_BASE_URL`, `APP_ENV`), read by `Env` (`lib/core/config/env.dart`); `ApiService.url` = `Env.apiBaseUrl`, `testMode` = `APP_ENV != production`. The production address is still a TODO (`.env.production`). All paths start after `<server>/api/`.
- All requests and responses are JSON with **camelCase** fields. **Enum values are sent and received as strings** (e.g. `"Delivery"`, `"PendingAcceptance"`), never numbers.
- Every endpoint returns the envelope `ServiceResult`: `{success, messageAr, messageEn, statusCode, errorsAr[], errorsEn[], data}`.
- Messages: show `messageAr` / `messageEn` by UI language (`DioClient` prefers `errorsXx`, then `messageXx`). **Don't write your own error messages for cases the backend answers with a message.** App-side text is only for cases with no backend message (no internet, unexpected failure → `general.error`). Field-validation failures return **400 with an `errorsAr` / `errorsEn` list: show all of them** (`ApiResult.messageAsString` joins them with new lines). A success response may carry a message (e.g. "تم الحفظ"), which can be shown as a small toast.
- Exception decided by the user: the auth screens keep their **local `Form` validation** (empty phone / password, password mismatch, incomplete code) as inline field errors. Don't remove it.
- Endpoints relevant to the app: `auth/*`, `business/*` (the service provider; employees see only their own branch), `driver/*` (the driver), `notifications/*`, `payments/*`, `receipts/*`, `public/*`. The `admin/*`, `customer/*` and `Bot` endpoints are for other clients.
- **Almost no response has a documented shape** (only `200 OK`). Never guess response fields: ask the user for a real response sample before parsing one.
  - **Exception decided by the user (2026-11-26): no mock data on screens that have an endpoint.** Until samples arrive, the lists (branches, services, team, bookings) are read with `JsonRead` (`lib/core/data/response/json_read.dart`): each model's `fromJson` tries candidate keys in order (mostly the request's own field names) and never throws. These keys are **unconfirmed**: replace them with the real ones as soon as a sample is in the debug log, then drop the extra candidates. Lists load through `ListCubit` (`lib/managment/shared/list_cubit.dart`) and show with `DashListBody` (loader, error + retry, empty, pull to refresh). Old mock lists were deleted; `DashboardMockData` now holds only the support contacts (no source yet).
- Auth as the backend defines it (guide section 4):
  - Login is **phone number + password only** (`auth/login {phoneNumber, password}`). There is no email login and no OTP login. Its `data` (real sample) is `{accessToken, accessTokenExpiresAt, refreshToken, fullName, roles: ["BusinessMember"], mustChangePassword}` (`AuthResponse`).
  - Send `Authorization: Bearer {accessToken}` on every request (`ApiHeaders`). The access token lasts **30 minutes**, the refresh token **30 days**.
  - **Every `auth/refresh` returns a new refresh token, and the old one stops working.** Reusing an old one counts as theft: the backend signs the user out of every device. Store the new one immediately (`HelperAuth.updateTokens`).
  - Refresh (`DioClient`): on the first 401 refresh **once**, and any other 401 meanwhile **waits for the same refresh** (never two in parallel). Then replay the original request.
    - **Refused** (401): clear the tokens → login page (`onSessionExpired`).
    - **Unreachable** (network, 5xx): keep the session and fail only the request.
    - Still 401 after a fresh token: the session is over.
    - Suspending the account or changing permissions or the password invalidates the token at once (401 "session ended"). It's handled the same way.
  - **`mustChangePassword`**: employees and drivers must change their password on their first login (`auth/change-password {currentPassword, newPassword}`). Until they do, every request returns **403** except `change-password`, `me`, `refresh` and `logout`.
    - `SessionRouter` sends them to `ChangePasswordPage(forced: true)`. It can't be left except by signing out, and it reuses the password just typed.
    - The flag is persisted, so the screen also comes back after an app restart.
    - The same page (not forced) is the "Password" item in the settings menu.
    - After any password change, `AuthRepo.changePassword` requests `refresh` at once (`DioClient.renewSession`), and later `me`, because a change invalidates the token.
  - **Tokens live in secure storage** (`flutter_secure_storage` through `TokenStorage`, loaded into memory by `TokenStorage.init()` in `main`), never in GetStorage/SharedPreferences. `HelperAuth` keeps only non-secret session data in GetStorage. Android backup is disabled (`allowBackup="false"`), because restored secure data can't be decrypted on another device. On iOS a fresh install clears Keychain tokens left by a previous install.
  - Codes are sent by **WhatsApp** (`auth/otp/send {phoneNumber, otpType: Register|ResetPassword}`; in test mode the response carries `devCode`).
  - There is no verify call. A password reset is `auth/reset-password {phoneNumber, code, newPassword}`, so the flow is forgot → `OtpPage` (collects the code) → `ResetPasswordPage`.
  - Logout is `auth/logout {refreshToken}` (best effort, via `AuthUseCase.logout`).
  - `auth/me` returns the user's data, **roles**, business status and permissions (`MeResponse`, shape below). It's loaded on app open (`SessionLoadingPage`), after login (awaited in `AuthRepo.login`) and after every token refresh (`DioClient.onSessionRenewed`, set in `main`).
    - **`me` is required (user's decision, 2026-11-30).** On app open and after login, any failure (no internet, timeout, 5xx…) clears the session (`HelperAuth.logout`) and returns the user to the login page with the message. Only the background reload after a refresh doesn't sign out.
- **Drivers do not sign up themselves.** Their delivery company creates them (`business/drivers` with a temporary password) from the web. Business sign-up is `public/business-registration` (multipart, after an OTP of type `Register`, returns a token). `business/registration` shows and resubmits the request status.
- **Status codes → what the app does:**

  | Code | Meaning | App behavior |
  |---|---|---|
  | 200 | success | show the data or the success message |
  | 400 | invalid data | show `errorsXx` or `messageXx` (the lists aren't keyed by field, so they're shown together) |
  | 401 | not signed in / session ended | `DioClient` refreshes the token once; if the backend refuses → login page (network failure keeps the session) |
  | 403 | no permission, must change password, or business inactive | show the message, **don't repeat the request** |
  | 404 | not found (or not yours) | show the "not found" message and **go back to the list** |
  | 409 | conflict: status changed, limit reached, price changed | show the message and **reload the data** |
  | 410 | link expired or used | show the message as is |
  | 429 | too many requests | wait a little, then retry (`general.too_many_requests` if there's no message) |

  404 and 409 handling is per screen: every cubit that acts on an item must handle them.
- **Data rules:**
  - Dates from and to the backend are **UTC**. Show them in **Kuwait time (UTC+3, no DST)** with `ApiFormat.parseKuwait` / `toKuwait`, and send with `ApiFormat.fromKuwait`. Exception: **branch working hours are `HH:mm` in Kuwait time**.
  - Amounts are KWD with **3 decimals** (`DashFormat.money` → `8.850 د.ك`). Final prices are computed **by the backend only**; never recompute totals in the app.
  - Phone numbers are sent as `965XXXXXXXX` (digits only, no `+` or spaces). Wrap every phone input with `ApiFormat.phone`. Phone fields use `PhoneValidation` (`lib/util/phone_validation.dart`): `formatters` (digits only, max 8) and `validate` (required, 8 digits, no leading 0). The user types the local number beside `+965`. Open question: the guide says 12 digits, but its example has 11.
  - Lists take `pageNumber`, `pageSize` (max 100) and `search`, and return `{items, totalCount, pageNumber, pageSize, totalPages}`. Use `PageQuery` / `PagedResponse` (`lib/core/data/response/paged_response.dart`).
  - Requests with files are `multipart/form-data` (marked "Form" in Swagger): `DioClient.request(isMultipart: true)`. Form field names are PascalCase as in Swagger (e.g. `OwnerFullName`). `File` values become parts, and a `List` becomes the same key repeated (dio `ListFormat.multi`), which is what ASP.NET binds. Image URLs come back ready to display. For photos, use `pickImageFromCameraOrGallery` (`dash_form.dart`).
  - **Protected files** (complaint attachments) can't be opened by URL. Download them with the `Authorization` header through `DioClient`, then show or save them.

## Feature decisions (summary)

The per-endpoint details (request shapes, permissions, which screen calls what, confirmed vs. unconfirmed keys, sample responses) are in **`docs/api/endpoints.md`**: read the relevant section before touching a feature. The decisions that shape every screen:

- **Driver (built 2026-11-30):** sign-in only (the delivery company creates drivers on the web). `DriverShell` (`lib/view/delivery/`) has 3 tabs: home (status switch + active deliveries), notifications, account. Offers open as a sheet over the home (`showOfferSheet`), deliveries as pushed pages (`DeliveryPage`). Details in `docs/api/endpoints.md` → "Driver".
- **No orders**: the service provider has bookings only (Eng. Ola). Tabs: home, bookings, reports, profile; everything else is in the profile menu or a page's "+" sheet.
- **Permissions decide everything** (`HelperAuth.can(BusinessPermission.x)` from `auth/me`), never `staffRole` or the account type. Every new page, button or section that acts on business data must be gated by its permission.
- **Plan required after approval**: without an active subscription nothing can be added; add buttons hide by `limits.canAdd` (`SubscriptionStatus.canAdd(LimitType.x)`) with "upgrade your plan" in their place.
- **Edits never erase**: an edit form loads `GET {id}` first and refuses to open when the names can't be read, because PUT replaces the whole record.
- **Prices are the backend's**: never compute a total, a quote or a discount in the app.
- **No finance screen** (bookings are paid at the shop). Ratings are postponed.
- Anything in Swagger with no Figma design is built in the app's style (user's rule, 2026-11-26).

## Open questions for Eng. Ola (raised, not answered yet)

Don't build these on a guess. Remove an item once it's answered.

2. Real response samples: `GET business/registration`, `public/business-registration` (to confirm `data.auth` has the login keys), and each endpoint before it's wired (now also `GET business/reports/bookings` and `GET business/limits`).
3. Phone length: "12 digits" vs. the example `965XXXXXXXX` (11).
4. The production server address.
8. The terms & conditions text (the current one is the design's and talks about advertisers).
9. 400 `errorsXx` aren't keyed by field, so they can't be shown beside each field.
11. A fixed error code for the 409 "no active subscription" response (the app matches its message text today).
13. Which list do an ad's `categoryIds` take? Swagger doesn't say; the app uses `public/platform-categories?businessType=ServiceProvider` for now.
14. Response samples for the new screens: `business/reports/bookings`, `business/limits`, `business/offers`, `business/service-staff` (+ `{id}`, `time-offs`), `business/closures`, `business/profile`, `business/complaints` (+ `{id}`), `business/ads` (+ `{id}`, `packages`, `stats`).
15. The driver: a sample of an offer (`driver/offers/current` with data) and of an active delivery (`driver/deliveries` with items). The test driver (`96566666686`) had none; one needs a restaurant delivery order on the test server. (`driver/me` is confirmed.)
16. Push: does the backend send to the FCM **registration token** (what the app registers today) or to a Firebase Installation ID (firebase_messaging 17's new `register()` / `onRegistered`)? Also a real push `data` sample, and whether it can carry the notification `id` (to mark a tapped push as read).

## Environment (`.env`)

- Keys and server addresses live in **`.env`** at the root (git-ignored; template `.env.example`, committed). Keys: `APP_ENV` (test|production), `API_BASE_URL` (required), `MAPS_API_KEY`. Production builds use `.env.production`.
- Read only through `Env`, after `await Env.load()` at the top of `main`. Two sources: `--dart-define-from-file=<file>` wins when given (store builds: `.env.production`); otherwise **`.env` is bundled as an asset** (`pubspec.yaml`) and parsed at startup, so a plain `flutter run` (terminal or any IDE) works with no flag. After editing `.env`, stop and run again. A clone without `.env` fails the build (missing asset) until `.env.example` is copied. Release builds also bundle the local `.env`; the dart-defines override its values.
- A run without the file (missing `API_BASE_URL`) shows `MissingEnvApp` with instructions instead of the app.
- Android Gradle reads `MAPS_API_KEY` from the file passed to Flutter (the `dart-defines` property), then `.env`, then `android/local.properties`, then the OS environment. iOS gets it at runtime: `MapsAvailability` sends `Env.mapsApiKey` to `AppDelegate` (`rafeg/maps` → `provideKey`).
- Anything compiled in can be extracted from the binary: `.env` keeps keys out of git, and the keys must still be restricted at their provider. Firebase keys (`firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`) are public identifiers by design and stay as generated.
- Add a new key to `.env`, `.env.example` and `Env` together.

## Commands

```bash
flutter pub get
flutter pub get --offline         # when `pub get` / `pub add` hangs on the network: resolves from the local pub cache
flutter run                       # debug runs inside DevicePreview (disabled in release); after adding a native plugin (flutter_secure_storage, google_maps_flutter, firebase_messaging…) do a full rebuild, not a hot restart
flutter build appbundle --release --dart-define-from-file=.env.production # Play upload, signed by android/keystore/rafeg-upload.jks via android/key.properties (both git-ignored); full checklist in docs/release.md
flutter build apk --debug         # checks the Android native setup (Gradle, google-services, resources); iOS builds need a Mac (`pod install` first)
flutterfire configure --project=rfeejproject --platforms=android,ios --android-package-name=com.onpoint.rafeg --ios-bundle-id=com.onpoint.rafeg --out=lib/firebase_options.dart --yes
                                  # on Windows it can't edit the Xcode project: fetch the plist with `firebase apps:sdkconfig IOS <appId> -o ios/Runner/GoogleService-Info.plist` (already referenced in project.pbxproj)
flutter analyze                   # lints: package:flutter_lints (analysis_options.yaml); keep it at "No issues found"
dart format lib
flutter test                      # test/ exists but is empty: there are no tests yet (tests touching `Env` must call `Env.load()` or pass `--dart-define-from-file=.env`)
flutter test test/path_test.dart --plain-name "name"   # single test
dart run flutter_launcher_icons   # regenerate launcher icons
```

## Architecture

### Roles → screens

- `UserRole` (`lib/view/auth/user_role.dart`): `UserRole.current` reads `auth/me` (`driverId` → `delivery`, `business.businessType == ServiceProvider` → `provider`, anything else → null = "web only"); only offline does it fall back to the saved `BusinessMember` role. `provider.home` is `ProfessionalServicesShell`; `delivery.home` is `DriverShell`.
- `SessionRouter` (`lib/view/auth/session_router.dart`) decides every session destination. Route through it rather than navigating to a shell directly.
  - `start()` (app open): login, or `SessionLoadingPage`, which loads `me` and then calls `resume()`.
  - `resume()`: forced password change or `home()`.
  - `afterLogin()`.
  - `home()`: suspended business → `BusinessSuspendedPage`; pending or rejected → `RegistrationSubmittedPage`; no role → `AccountUnavailablePage(webOnly: true)`; else `role.home ?? AccountUnavailablePage`.
- `ProfessionalServicesShell` (4 tabs: home, bookings, reports, profile; each tab gated by `ProfessionalServicesTab.permission`) loads `business/limits` on open and pushes `PlansPage(required: true)` to an owner without an active subscription. Every other service-provider screen is reached from the profile menu (`profile_page.dart`, `_MenuItem` with a permission) or from a page's "+" sheet.
  - `main.dart` picks `start()` once (`_MyAppState._home`).
- `lib/view/` has **one folder per interface**: `professional_services/` (the service provider — home, bookings, reports, profile, services, branches, employees (team + service providers), offers, ads, complaints, subscription, notifications, settings, plus `professional_services_shell.dart` with its tab enum) and `delivery/` (the driver: `driver_shell.dart`, home, offer, delivery, account). Code and keys still named `provider` (`managment/provider/services_cubit.dart`, `core/data/*/provider/`, i18n `provider.services*`) belong to this service provider.
- `lib/view/shared/widgets/` holds only design-system pieces (DashCard, DashPage/header, dash_form fields, StatusBadge, IconTile, charts, DashFormat, AppToast, BusinessLogo: the business logo + `BusinessLogo.name(context)` from `auth/me`). `lib/view/auth/` holds login, forgot password, OTP, reset password, change password, the account-unavailable page and `register/` (service-provider sign-up). These screens are shared by both interfaces.

### Data flow (clean-architecture layers)

`view` → cubit (`lib/managment/<area>/`) → use case (`lib/core/domain/usecase/`) → repo (`lib/core/data/repo/`) → data source (`lib/core/data/datasource/`) → `DioClient`.

- `UserCaseState` (`lib/core/user_case_state/user_case_state.dart`) is the singleton that wires use case + repo + data source; cubits read use cases from it.
- `useMockData` in `lib/core/server/servise.dart` is now **`false`**, so auth and registration use their real data sources against the test server. The flag only chooses between those and their mocks (`AuthMockDataSource`, `RegistrationMockDataSource`); notifications have no mock.
- Every service-provider screen now calls the backend; no screen shows mock data (`DashboardMockData` only keeps the support contacts). Only auth, registration, notifications, `business/staff`, `public/plans` and the subscription history have **confirmed** response shapes; everything else is read with `JsonRead` candidate keys (see the API section).
- Most newer data sources use `RawApi` (`lib/core/data/datasource/raw_api.dart`): it sends the request and returns the envelope's raw `data`, which the screen's model parses. Ads skip the repo layer (`AdsUseCase` → `AdsDataSource`).
- Shared state pieces (`lib/managment/shared/`), used by almost every screen instead of a custom cubit:
  - `ListCubit<T>`: one GET → a list (`JsonRead.items` handles a bare list or a paged `{items}`); `act(...)` runs an item action and reloads on success / 404 / 409. A list with a filter keeps it in a small mutable holder passed to the constructor, which the `fetch` closure reads (see `_OffersCubit`, `_TimeOffsCubit`).
  - `DataCubit<T>`: one GET → one object, shown with `DataBody` (`subscription_widgets.dart`: loader, error + retry, pull to refresh).
  - `SubmitCubit` + `SubmitListener`: a form submit (loading overlay, backend message, optional `then` follow-up such as an image upload, pop on success).
- Shared list UI: `DashListBody` (lists), `DashItemCard` / `confirmAction` / `runListAction` (`lib/view/shared/widgets/dash_item.dart`), and for plan limits `LimitsBuilder` + `PlanLimitNotice` (`subscription/widgets/plan_limit_notice.dart`) with `SubscriptionStatus.canAdd(LimitType.x)`.
- Dates: backend values are UTC; `ApiFormat.parseKuwait` returns Kuwait wall-clock time **flagged UTC**, so compare with `ApiFormat.nowKuwait()` and build day boundaries with `DateTime.utc(...)`, never `DateTime.now()`.
- **Push** (`PushNotifications`, `lib/managment/notifications/push_notifications.dart`; Firebase project `rfeejproject`, regenerate with `flutterfire configure --project=rfeejproject`): `init` in `main`; shells call `attachHome` / `detachHome` (registers the device and opens a push tapped at launch); `AuthRepo.logout` unregisters first, `HelperAuth.logout` calls `forget`. Screens react to a push received while open by listening to `PushNotifications.events` (never trust it as data: reload from the endpoint). Android icon: `res/drawable-*dpi/ic_notification.png` (white silhouette of `assets/images/logo.png`, tinted `#0E6937`; also passed to the driver's location foreground notification in `driver_location.dart`, whose default is the launcher icon), channel `rafeg_alerts`. iOS shows the app icon; the Push capability is in `Runner.entitlements`, and the APNs key (.p8) must be uploaded to the Firebase console.
- **Update dialog** (`AppUpdate`, `lib/managment/app_update/app_update.dart`; dialog `lib/view/shared/app_update_dialog.dart`): driven by Firebase Remote Config, one JSON parameter per platform (`app_update_android`, `app_update_ios`: `enabled`, `latestVersion`, `minVersion`, `storeUrl` (required on iOS), `titleAr/En`, `messageAr/En`, `remindAfterHours`), compared with `pubspec.yaml` `version` (without `+build`). Below `minVersion` = forced (can't be closed); below `latestVersion` = optional with "later". Real-time config updates reach open apps; any failure shows nothing. `init` in `main` after Firebase.
- **Google Maps** (branch location picker, driver delivery map): the key (`MAPS_API_KEY`, issued by Eng. Ola's team; restrict it in Google Cloud to `com.onpoint.rafeg`) lives in `.env` (see "Environment"); copy `.env` to the Mac that builds iOS. On iOS a map created without a key **crashes the app**, so every `GoogleMap` goes inside `MapGate` (`lib/util/maps_availability.dart`), which hands the key to `AppDelegate` (`rafeg/maps` → `provideKey`) and shows its fallback when it isn't registered. Android without a key only shows blank tiles.
- In debug, `DioClient` logs every request and its full response. The user copies real response samples from that log.
- `ApiService` (`servise.dart`) holds the base URL and the endpoint paths, taken from Swagger. Build paths with `{param}` via `ApiService.path(...)`.
- `DioClient` (`lib/core/server/dio_helper.dart`) returns `ApiResult<T>` (`result.dart`: success / failed / noInternet, consumed via `.handle(...)`). `converter` receives the whole body. It picks the envelope's message by app language and refreshes the token once on 401 (`auth/refresh`, shared in-flight). A **refused** refresh logs out and calls `DioClient.onSessionExpired`; an unreachable backend keeps the session. A successful refresh calls `DioClient.onSessionRenewed`, which reloads `me` (set in `main`).
- Session storage: `HelperAuth` (`lib/managment/auth/helper_auth.dart`). Tokens are in `TokenStorage` (secure); the login flag and non-secret login data are in GetStorage (`AppStorage`, `lib/util/storge/`).

### UI conventions

- Strings via easy_localization: `assets/language/ar.json` and `en.json`, keys like `dashboard.*`, `auth.*`, `provider.*`; use `'key'.tr()`. Add every new key to both files. Switching language with `context.setLocale` is enough: `_LocaleRefresher` (`main.dart`) rebuilds the whole tree on a locale change, so `const` screens refresh their `.tr()` text too.
- Navigation helpers in `lib/util/route.dart` (`To`, `ToWithSlide`, `ToRemove`, `toRemoveAll`) using the global `NavigationService.navigatorKey`.
- Colors/text styles/assets: `lib/util/constants/` (`AppColors` — brand green `#0E6937`, gold `#C98D3A`). Font: Cairo via google_fonts. Icons: `lucide_icons_flutter` (stand-ins for Figma SVGs). Text scale is fixed (the device setting is ignored) by `AppTextScaler` (`lib/util/app_text_scaler.dart`, applied in `main.dart`): it lifts tiny sizes toward a readable floor (8 → 11, 10 → 12) and adds +2px at 10px easing to +1.2px from 20px. Keep writing the Figma sizes in code and adjust the overall size there. Messages (backend and app): `showMessage(msg, value:)` in `lib/util/message_flash.dart`, which shows `AppToast` (`lib/view/shared/widgets/app_toast.dart`, glass card from the top; also `AppToast.warning/info`). Never use `SnackBar`. bot_toast is only for the loading overlay.
- **Motion** (`lib/util/animation/`): every new screen uses the shared toolkit, never ad-hoc controllers. Page transitions are set in the theme (`AppPageTransitionsBuilder`; `AppFadeRoute` to replace the screen), dialogs go through `showAppDialog`, and timings and curves come from `AppMotion`. Screen content enters with `StaggeredColumn` / `FadeSlideIn.staggered`, taps use `Pressable`, and state changes (loading / error / data) use `AppStateSwitcher`. Numbers use `CountUpText`; `FloatingMotion`, `Wiggle` and `Pulse` draw attention. `DashListBody`, `DataBody`, `DashCard`, `DashItemCard` and the `dash_form` fields are already animated. Everything honors the system "reduce motion" setting (`AppMotion.reduced`).
- Note the existing (misspelled) folder names: `managment/`, `storge/`, `servise.dart` — keep using them.
