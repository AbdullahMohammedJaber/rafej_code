import 'dart:io';

import 'package:rafeg/core/data/datasource/complaints/complaints_data_source.dart';
import 'package:rafeg/core/data/request/complaints/complaint_request.dart';
import 'package:rafeg/core/server/result.dart';

abstract class ComplaintsRepo {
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

class ComplaintsRepoImpl implements ComplaintsRepo {
  final ComplaintsDataSource _source;

  ComplaintsRepoImpl(this._source);

  @override
  Future<ApiResult<dynamic>> complaints(ComplaintsQuery query) =>
      _source.complaints(query);

  @override
  Future<ApiResult<dynamic>> complaint(int id) => _source.complaint(id);

  @override
  Future<ApiResult<dynamic>> create(ComplaintRequest request) =>
      _source.create(request);

  @override
  Future<ApiResult<dynamic>> reply(int id, ComplaintReplyRequest request) =>
      _source.reply(id, request);

  @override
  Future<ApiResult<File>> attachment(
    int complaintId,
    int attachmentId,
    String fileName,
  ) => _source.attachment(complaintId, attachmentId, fileName);
}
