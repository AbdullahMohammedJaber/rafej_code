/// The new record's id from a create response's `data`.
///
/// UNCONFIRMED: Swagger documents no create response. This accepts the two
/// usual ASP.NET shapes, a bare number or an object with `id`, and returns
/// null for anything else, so the caller can tell the user that the
/// follow-up step (images, working hours) didn't run. Replace with the real
/// shape once a sample arrives.
int? createdId(dynamic data) {
  if (data is int) return data;
  if (data is num) return data.toInt();
  if (data is String) return int.tryParse(data);
  if (data is Map) {
    final id = data['id'];
    if (id is num) return id.toInt();
    if (id is String) return int.tryParse(id);
  }
  return null;
}
