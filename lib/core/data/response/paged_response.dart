/// `data` of every paged list (backend guide): `{items, totalCount,
/// pageNumber, pageSize, totalPages}`.
class PagedResponse<T> {
  final List<T> items;
  final int totalCount;
  final int pageNumber;
  final int pageSize;
  final int totalPages;

  const PagedResponse({
    required this.items,
    required this.totalCount,
    required this.pageNumber,
    required this.pageSize,
    required this.totalPages,
  });

  bool get hasMore => pageNumber < totalPages;

  /// [json] is either the whole envelope or its `data`.
  factory PagedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) item,
  ) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
    int integer(dynamic value) =>
        value is int ? value : int.tryParse('${value ?? ''}') ?? 0;

    return PagedResponse(
      items: [
        for (final entry in (data['items'] as List? ?? const []))
          if (entry is Map<String, dynamic>) item(entry),
      ],
      totalCount: integer(data['totalCount']),
      pageNumber: integer(data['pageNumber']),
      pageSize: integer(data['pageSize']),
      totalPages: integer(data['totalPages']),
    );
  }
}

/// Query of every paged list: `pageNumber`, `pageSize` (at most 100) and an
/// optional `search`.
class PageQuery {
  static const int maxPageSize = 100;

  final int pageNumber;
  final int pageSize;
  final String? search;

  const PageQuery({this.pageNumber = 1, this.pageSize = 20, this.search});

  PageQuery next() =>
      PageQuery(pageNumber: pageNumber + 1, pageSize: pageSize, search: search);

  Map<String, dynamic> toQuery() => {
    'pageNumber': pageNumber,
    'pageSize': pageSize.clamp(1, maxPageSize),
    if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
  };
}
