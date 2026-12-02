import 'package:rafeg/managment/auth/helper_auth.dart';
import 'package:easy_localization/easy_localization.dart';

class ApiHeaders {
  static Map<String, String> get headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    ...requestHeaders,
  };

  /// Headers that can change while the app runs (language, session token).
  /// `DioClient` re-applies these on every request.
  static Map<String, String> get requestHeaders {
    final lang = (Intl.defaultLocale?.startsWith('en') ?? false) ? 'en' : 'ar';
    final token = HelperAuth.accessToken;
    return {
      'Accept-Language': lang,
      'lang': lang,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }
}
