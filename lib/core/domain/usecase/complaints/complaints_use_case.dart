import 'dart:io';

import 'package:rafeg/core/data/repo/complaints/complaints_repo.dart';
import 'package:rafeg/core/data/request/complaints/complaint_request.dart';
import 'package:rafeg/core/server/result.dart';

/// Complaints (guide section 13): every call `BusinessMember`.
class ComplaintsUseCase {
  final ComplaintsRepo _repo;

  ComplaintsUseCase(this._repo);

  Future<ApiResult<dynamic>> complaints(ComplaintsQuery query) =>
      _repo.complaints(query);

  Future<ApiResult<dynamic>> complaint(int id) => _repo.complaint(id);

  Future<ApiResult<dynamic>> create(ComplaintRequest request) =>
      _repo.create(request);

  Future<ApiResult<dynamic>> reply(int id, ComplaintReplyRequest request) =>
      _repo.reply(id, request);

  Future<ApiResult<File>> attachment(
    int complaintId,
    int attachmentId,
    String fileName,
  ) => _repo.attachment(complaintId, attachmentId, fileName);
}
