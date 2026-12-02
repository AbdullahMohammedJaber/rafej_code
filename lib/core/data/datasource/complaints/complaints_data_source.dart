import 'dart:io';

import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/request/complaints/complaint_request.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/server/servise.dart';

/// `business/complaints/*` (guide section 13, `BusinessMember`). No response
/// shape is documented: reads return the raw `data` (`ComplaintModel`, keys
/// unconfirmed). Attachments are protected files, downloaded with the token.
abstract class ComplaintsDataSource {
  Future<ApiResult<dynamic>> complaints(ComplaintsQuery query);

  Future<ApiResult<dynamic>> complaint(int id);

  Future<ApiResult<dynamic>> create(ComplaintRequest request);

  Future<ApiResult<dynamic>> reply(int id, ComplaintReplyRequest request);

  Future<ApiResult<File>> attachment(
    int complaintId,
    int attachmentId,
    String fileName,
  );
}

class ComplaintsDataSourceImpl implements ComplaintsDataSource {
  final RawApi _api;

  const ComplaintsDataSourceImpl(this._api);

  @override
  Future<ApiResult<dynamic>> complaints(ComplaintsQuery query) =>
      _api.send('GET', ApiService.complaints, query: query.toQuery());

  @override
  Future<ApiResult<dynamic>> complaint(int id) =>
      _api.send('GET', ApiService.complaintDetails, params: {'id': id});

  @override
  Future<ApiResult<dynamic>> create(ComplaintRequest request) => _api.send(
    'POST',
    ApiService.complaints,
    data: request.toForm(),
    isMultipart: true,
  );

  @override
  Future<ApiResult<dynamic>> reply(int id, ComplaintReplyRequest request) =>
      _api.send(
        'POST',
        ApiService.complaintMessages,
        params: {'id': id},
        data: request.toForm(),
        isMultipart: true,
      );

  @override
  Future<ApiResult<File>> attachment(
    int complaintId,
    int attachmentId,
    String fileName,
  ) => _api.client.download(
    ApiService.path(ApiService.complaintAttachment, {
      'id': complaintId,
      'attachmentId': attachmentId,
    }),
    fileName: fileName,
  );
}
