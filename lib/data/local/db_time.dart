int? msOf(DateTime? d) => d?.toUtc().millisecondsSinceEpoch;

DateTime? utcOf(Object? ms) => ms == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true);
