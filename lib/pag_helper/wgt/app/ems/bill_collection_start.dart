DateTime defaultBillCollectionStart(
  DateTime end,
  DateTime billDate,
  Iterable<dynamic> previousPeriods,
) {
  // The tenant lookup returns eligible composite bills in descending bill-date order.
  for (final period in previousPeriods) {
    final date = DateTime.parse(period['bill_date_timestamp'] as String);
    if (date.isBefore(billDate)) {
      final priorEnd = DateTime.parse(period['collection_end_date_timestamp'] as String);
      return DateTime(priorEnd.year, priorEnd.month, priorEnd.day + 1);
    }
  }
  return DateTime(end.year, end.month);
}
