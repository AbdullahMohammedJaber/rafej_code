import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:rafeg/core/data/response/auth/auth_response.dart';
import 'package:rafeg/core/server/network.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';
import 'package:rafeg/managment/auth/helper_auth.dart';

import 'header.dart';

/// HTTP client for the Rafeg backend.
///
/// Outcome of a token refresh.
enum _Refresh {
  renewed,

  /// The backend refused it: the session is over and was cleared.
  refused,

  /// The backend couldn't be reached: the session is kept.
  failed,
}

/// Responses use the backend's `ServiceResult` envelope
/// `{success, messageAr, messageEn, statusCode, errorsAr, errorsEn, data}`;
/// [converter] receives the whole decoded body. Model-binding errors may
/// still come back as ASP.NET `ProblemDetails` (`{title, errors: {..}}`).
class DioClient {
  late final Dio _dio;

  /// Called after the session can't be renewed and was cleared, e.g. to send
  /// the user back to the login page: `DioClient.onSessionExpired = () =>
  /// toRemoveAll(const LoginPage());` in `main`.
  static void Function()? onSessionExpired;

  /// Called after every successful token refresh, to reload `auth/me`
  /// (status and permissions may have changed). Set in `main`.
  static void Function()? onSessionRenewed;

  /// Called when any request is refused because the business has no active
  /// subscription (409 "please choose a plan first"), with the backend's
  /// message, to offer the plans. The backend decides when (Eng. Ola), so
  /// it can come from any screen. Set in `main`.
  static void Function(String message)? onSubscriptionRequired;

  DioClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiService.domain,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        // Only the fixed headers; the token/language are added per request
        // by the interceptor below, so a stale token never lingers here.
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        responseType: ResponseType.json,

        validateStatus: (status) => status != null && status < 500,
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers.remove('Authorization');
          options.headers.addAll(ApiHeaders.requestHeaders);
          handler.next(options);
        },
      ),
    );

    _dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestBody: true,
        responseBody: true,
        responseUrl: false,
        responseHeader: false,

        requestUrl: true,
        error: true,
        requestHeader: true,
      ),
    );
  }

  /// =======================
  /// Generic Request
  /// =======================
  Future<ApiResult<T>> request<T>({
    required String path,
    required String method,
    T Function(dynamic json)? converter,
    Map<String, dynamic>? queryParameters,
    dynamic data,
    Map<String, dynamic>? headers,
    bool isMultipart = false,
    List<File>? files,
    Map<String, File>? namedFiles,
    String fileFieldName = 'files',
    String? debugLogLabel,

    CancelToken? cancelToken,
    bool isRetryAfterRefresh = false,
  }) async {
    if (!await NetworkManager.hasInternetConnection()) {
      return ApiResult.noInternet(message: 'general.no_internet'.tr());
    }

    try {
      _debugLog(debugLogLabel, '''
==================== REQUEST START ====================
baseUrl: ${_dio.options.baseUrl}
path: $path
method: $method
queryParameters: $queryParameters
headers: ${headers ?? {..._dio.options.headers, ...ApiHeaders.requestHeaders}}
isMultipart: $isMultipart
fileFieldName: $fileFieldName
namedFilesKeys: ${namedFiles?.keys.toList()}
filesCount: ${files?.length ?? 0}
requestRawData: ${_valueToDebugString(data)}
=======================================================''');

      final body = await _buildBody(
        data: data,
        isMultipart: isMultipart,
        files: files,
        namedFiles: namedFiles,
        fileFieldName: fileFieldName,
      );

      _debugLog(debugLogLabel, '''
==================== BODY READY ====================
bodyType: ${body.runtimeType}
body: ${_bodyToDebugString(body)}
====================================================''');

      final response = await _dio.request(
        path,
        data: body,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: headers,
          contentType: isMultipart ? 'multipart/form-data' : null,
        ),
      );
      _debugLog(debugLogLabel, '''
==================== FULL RESPONSE ====================
responseStatusCode: ${response.statusCode}
responseStatusMessage: ${response.statusMessage}
responseRealUri: ${response.realUri}
responseHeaders: ${response.headers.map}
responseData: ${_valueToDebugString(response.data)}
=======================================================''');

      final json = response.data;
      final statusCode = response.statusCode;
      final isOk =
          statusCode != null &&
          statusCode >= 200 &&
          statusCode < 300 &&
          !(json is Map && json['success'] == false);

      if (isOk) {
        final result = converter != null ? converter(json) : json as T;

        return ApiResult.success(
          result,
          statusCode: json is Map ? json['statusCode'] : statusCode,
          message: _extractMessage(json),
        );
      }
      // Only an expired/invalid session matters here (also a suspended
      // account or changed permissions/password, which end the session at
      // once); a 401 from e.g. a wrong-password login is just a failed
      // request. Renew the access token once and replay the request; when
      // the backend refuses the refresh, the session is over.
      if (statusCode == 401 &&
          HelperAuth.isLoggedIn &&
          !isRetryAfterRefresh &&
          path != ApiService.refreshToken) {
        final refresh = await _refreshSession();
        if (refresh == _Refresh.renewed) {
          return request<T>(
            path: path,
            method: method,
            converter: converter,
            queryParameters: queryParameters,
            data: data,
            headers: headers,
            isMultipart: isMultipart,
            files: files,
            namedFiles: namedFiles,
            fileFieldName: fileFieldName,
            debugLogLabel: debugLogLabel,
            cancelToken: cancelToken,
            isRetryAfterRefresh: true,
          );
        }
        if (refresh == _Refresh.failed) {
          // Couldn't reach the backend: keep the session, report the error.
          return ApiResult.failed(message: 'general.error'.tr());
        }
      } else if (statusCode == 401 &&
          HelperAuth.isLoggedIn &&
          isRetryAfterRefresh) {
        // Still refused with a fresh token: the session is over.
        await _endSession();
      }
      final message = _extractMessage(json);
      if (_isNoSubscription(statusCode, json, path)) {
        onSubscriptionRequired?.call('${message ?? ''}');
      }
      // 400 errorsXx list / 403 / 404 / 409 / 410 come with the backend's own
      // message. A 429 from the rate limiter may have no envelope.
      return ApiResult.failed(
        message:
            message ??
            (statusCode == 429 ? 'general.too_many_requests'.tr() : null),
        statusCode:
            json is Map ? (json['statusCode'] ?? statusCode) : statusCode,
        data: json,
      );
    } on DioException catch (e) {
      _debugLog(debugLogLabel, '''
==================== DIO EXCEPTION ====================
type: ${e.type}
message: ${e.message}
responseStatusCode: ${e.response?.statusCode}
responseStatusMessage: ${e.response?.statusMessage}
responseRealUri: ${e.response?.realUri}
responseHeaders: ${e.response?.headers.map}
responseData: ${_valueToDebugString(e.response?.data)}
=======================================================''');
      if (CancelToken.isCancel(e)) {
        return ApiResult.failed(message: 'general.error'.tr());
      }

      return ApiResult.failed(
        message: _extractMessage(e.response?.data),
        statusCode: e.response?.statusCode,
      );
    } catch (e) {
      _debugLog(debugLogLabel, '''
==================== UNEXPECTED ERROR ====================
error: $e
==========================================================''');
      return ApiResult.failed(message: 'general.error'.tr(), statusCode: 501);
    }
  }

  /// Downloads a protected file (complaint attachments: guide section 3,
  /// "can't be opened by a direct link") with the `Authorization` header,
  /// into the app's temporary folder. A 401 renews the session once and
  /// retries. Returns the saved file, or a failure with the backend's
  /// message when it answered with an envelope.
  Future<ApiResult<File>> download(
    String path, {
    required String fileName,
    bool isRetryAfterRefresh = false,
  }) async {
    if (!await NetworkManager.hasInternetConnection()) {
      return ApiResult.noInternet(message: 'general.no_internet'.tr());
    }
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final status = response.statusCode ?? 0;
      if (status == 401 && HelperAuth.isLoggedIn && !isRetryAfterRefresh) {
        if (await _refreshSession() == _Refresh.renewed) {
          return download(path, fileName: fileName, isRetryAfterRefresh: true);
        }
      }
      if (status < 200 || status >= 300 || response.data == null) {
        dynamic json;
        try {
          json = jsonDecode(utf8.decode(response.data ?? const []));
        } catch (_) {}
        return ApiResult.failed(
          message: _extractMessage(json) ?? 'general.error'.tr(),
          statusCode: status,
        );
      }
      final dir = await getTemporaryDirectory();
      final safe = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final file = File('${dir.path}/$safe');
      await file.writeAsBytes(response.data!, flush: true);
      return ApiResult.success(file);
    } on DioException catch (e) {
      return ApiResult.failed(
        message: 'general.error'.tr(),
        statusCode: e.response?.statusCode,
      );
    } catch (_) {
      return ApiResult.failed(message: 'general.error'.tr());
    }
  }

  /// Renews the tokens now, e.g. right after a required password change so
  /// the new token no longer carries `mustChangePassword`. True when renewed.
  /// A refused refresh ends the session like a 401 does.
  Future<bool> renewSession() async =>
      await _refreshSession() == _Refresh.renewed;

  /// In-flight refresh shared by every client: the first 401 starts it and
  /// any other 401 meanwhile waits for the same call (never two refreshes in
  /// parallel, since a refresh token works only once).
  static Future<_Refresh>? _refreshing;

  Future<_Refresh> _refreshSession() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<_Refresh> _doRefresh() async {
    final refreshToken = HelperAuth.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await _endSession();
      return _Refresh.refused;
    }
    final Response response;
    try {
      response = await _dio.post(
        ApiService.refreshToken,
        data: {'refreshToken': refreshToken},
      );
    } catch (_) {
      // No connection, timeout or a 5xx: the refresh token may still be
      // valid, so the session is kept.
      return _Refresh.failed;
    }

    final json = response.data;
    final auth =
        json is Map<String, dynamic> && json['success'] != false
            ? AuthResponse.fromJson(json)
            : null;
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300 && auth?.accessToken != null) {
      await HelperAuth.updateTokens(auth!);
      onSessionRenewed?.call();
      return _Refresh.renewed;
    }
    // Refused (401: expired, revoked or reused token): clear the tokens and
    // go to the login page.
    await _endSession();
    return _Refresh.refused;
  }

  static Future<void> _endSession() async {
    await HelperAuth.logout();
    onSessionExpired?.call();
  }

  /// The 409 the backend sends while the business has no active
  /// subscription (real sample): `messageEn` "You don't have an active
  /// subscription, please choose a plan first". The envelope has no error
  /// code, so it's recognized by that message.
  // TODO: ask Eng. Ola for a fixed error code instead of matching the text.
  static bool _isNoSubscription(int? statusCode, dynamic json, String path) {
    if (statusCode != 409 || json is! Map) return false;
    // The subscription screens themselves answer it on screen.
    if (path.startsWith(ApiService.subscription) ||
        path.startsWith(ApiService.businessAddOns) ||
        path.startsWith('public/')) {
      return false;
    }
    final en = '${json['messageEn'] ?? ''}'.toLowerCase();
    final ar = '${json['messageAr'] ?? ''}';
    return en.contains('active subscription') ||
        ar.contains('اشتراك فعّال') ||
        ar.contains('اشتراك فعال');
  }

  /// Picks the text matching the app language from the backend envelope:
  /// the error list (`errorsAr`/`errorsEn`) when there is one, else the
  /// message. Falls back to the field errors / title of a ProblemDetails body.
  dynamic _extractMessage(dynamic json) {
    if (json is! Map) return null;

    final isEnglish = Intl.defaultLocale?.startsWith('en') ?? false;
    dynamic pick(String ar, String en) {
      bool has(dynamic v) =>
          v != null && (v is List ? v.isNotEmpty : '$v'.isNotEmpty);
      final first = isEnglish ? json[en] : json[ar];
      final second = isEnglish ? json[ar] : json[en];
      return has(first) ? first : (has(second) ? second : null);
    }

    final errors = pick('errorsAr', 'errorsEn');
    if (errors != null) return errors;
    final localized = pick('messageAr', 'messageEn');
    if (localized != null) return localized;

    if (json['errors'] is Map && (json['errors'] as Map).isNotEmpty) {
      return json['errors'];
    }
    return json['message'] ?? json['title'];
  }

  /// =======================
  /// Multipart Helper
  /// =======================
  Future<dynamic> _buildBody({
    dynamic data,
    required bool isMultipart,
    List<File>? files,
    Map<String, File>? namedFiles,
    required String fileFieldName,
  }) async {
    if (!isMultipart) return data;

    final map = <String, dynamic>{};

    if (data is Map<String, dynamic>) {
      map.addAll(data);
    }

    for (final entry in map.entries.toList()) {
      final value = entry.value;
      if (value is File) {
        map[entry.key] = await MultipartFile.fromFile(
          value.path,
          filename: value.path.split(RegExp(r'[\\/]')).last,
        );
      } else if (value is List<File>) {
        map[entry.key] = await Future.wait(
          value.map(
            (file) => MultipartFile.fromFile(
              file.path,
              filename: file.path.split(RegExp(r'[\\/]')).last,
            ),
          ),
        );
      }
    }

    if (files != null && files.isNotEmpty) {
      if (files.length == 1) {
        map[fileFieldName] = await MultipartFile.fromFile(
          files.first.path,
          filename: files.first.path.split(RegExp(r'[\\/]')).last,
        );
      } else {
        map[fileFieldName] = await Future.wait(
          files.map(
            (file) => MultipartFile.fromFile(
              file.path,
              filename: file.path.split(RegExp(r'[\\/]')).last,
            ),
          ),
        );
      }
    }

    if (namedFiles != null && namedFiles.isNotEmpty) {
      for (final entry in namedFiles.entries) {
        map[entry.key] = await MultipartFile.fromFile(
          entry.value.path,
          filename: entry.value.path.split(RegExp(r'[\\/]')).last,
        );
      }
    }

    return FormData.fromMap(map);
  }

  void _debugLog(String? label, String message) {
    final name = label == null || label.trim().isEmpty ? 'DioClient' : label;
    _printLong('[$name]\n$message');
  }

  String _bodyToDebugString(dynamic body) {
    if (body is! FormData) return _valueToDebugString(body);

    final fields =
        body.fields.map((entry) => '${entry.key}: ${entry.value}').toList();
    final files =
        body.files
            .map(
              (entry) =>
                  '${entry.key}: {fileName: ${entry.value.filename}, length: ${entry.value.length}, contentType: ${entry.value.contentType}}',
            )
            .toList();

    return '{fields: $fields, files: $files}';
  }

  String _valueToDebugString(dynamic value) {
    if (value is FormData) return _bodyToDebugString(value);
    if (value is MultipartFile) {
      return 'MultipartFile(filename: ${value.filename}, length: ${value.length}, contentType: ${value.contentType})';
    }
    if (value is File) {
      final fileName = value.path.split(RegExp(r'[\\/]')).last;
      final size = value.existsSync() ? value.lengthSync() : 0;
      return 'File(fileName: $fileName, path: ${value.path}, sizeBytes: $size)';
    }
    if (value is Map || value is List) {
      try {
        return const JsonEncoder.withIndent(
          '  ',
        ).convert(_jsonSafeValue(value));
      } catch (_) {
        return value.toString();
      }
    }
    return value.toString();
  }

  dynamic _jsonSafeValue(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, mapValue) => MapEntry(key.toString(), _jsonSafeValue(mapValue)),
      );
    }
    if (value is List) {
      return value.map(_jsonSafeValue).toList();
    }
    if (value is MultipartFile) {
      return {
        'type': 'MultipartFile',
        'filename': value.filename,
        'length': value.length,
        'contentType': value.contentType.toString(),
      };
    }
    if (value is File) {
      final fileName = value.path.split(RegExp(r'[\\/]')).last;
      final size = value.existsSync() ? value.lengthSync() : 0;
      return {
        'type': 'File',
        'fileName': fileName,
        'path': value.path,
        'sizeBytes': size,
      };
    }
    if (value == null || value is num || value is bool || value is String) {
      return value;
    }
    return value.toString();
  }

  void _printLong(String message) {
    const chunkSize = 800;
    if (message.length <= chunkSize) {
      // ignore: avoid_print
      print(message);
      return;
    }

    for (var i = 0; i < message.length; i += chunkSize) {
      final end =
          i + chunkSize < message.length ? i + chunkSize : message.length;
      // ignore: avoid_print
      print(message.substring(i, end));
    }
  }
}
