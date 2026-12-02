import 'package:rafeg/util/api_format.dart';

/// Query of the business reports: [from] / [to] are Kuwait days sent as
/// `yyyy-MM-dd` (not UTC). Empty = the last 30 days. A branch employee only
/// gets their own branch whatever [branchId] says.
class ReportQuery {
  final DateTime? from;
  final DateTime? to;
  final int? branchId;

  const ReportQuery({this.from, this.to, this.branchId});

  Map<String, dynamic> toQuery() => {
    if (from != null) 'From': ApiFormat.kuwaitDay(from!),
    if (to != null) 'To': ApiFormat.kuwaitDay(to!),
    if (branchId != null) 'BranchId': branchId,
  };
}
