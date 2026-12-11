import 'package:buff_helper/pag_helper/wgt/app/ems/bill_collection_start.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final end = DateTime(2026, 9, 30);
  final bill = DateTime(2026, 10, 2);
  Map<String, String> period(String date, String end) => {
        'bill_date_timestamp': date,
        'collection_end_date_timestamp': end,
      };

  test('uses the prior collection end, skipping later and same-date bills', () {
    final periods = [
      period('2026-10-04', '2026-09-30'),
      period('2026-10-02', '2026-09-29'),
      period('2026-09-02', '2026-08-17 18:00:00'),
    ];
    expect(defaultBillCollectionStart(end, bill, periods), DateTime(2026, 8, 18));
  });

  test('handles unequal months, leap days and the first bill', () {
    expect(defaultBillCollectionStart(end, bill, [period('2026-09-02', '2026-08-31')]), DateTime(2026, 9));
    expect(defaultBillCollectionStart(end, bill, []), DateTime(2026, 9));
    expect(defaultBillCollectionStart(DateTime(2024, 3, 31), DateTime(2024, 4, 2),
        [period('2024-03-03', '2024-02-29')]), DateTime(2024, 3));
  });
}
