import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// Sends a request whose response shape isn't documented yet and returns the
/// envelope's raw `data` (nothing parses it until a real sample arrives).
/// The debug log prints the full response under [endpoint].
class RawApi {
  final DioClient client;

  const RawApi(this.client);

  static dynamic _data(dynamic json) => json is Map ? json['data'] : json;

  Future<ApiResult<dynamic>> send(
    String method,
    String endpoint, {
    Map<String, Object> params = const {},
    dynamic data,
    Map<String, dynamic>? query,
    bool isMultipart = false,
  }) {
    return client.request<dynamic>(
      path: params.isEmpty ? endpoint : ApiService.path(endpoint, params),
      method: method,
      data: data,
      queryParameters: query,
      isMultipart: isMultipart,
      converter: _data,
      debugLogLabel: endpoint,
    );
  }
}
