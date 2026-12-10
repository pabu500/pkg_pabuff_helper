import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/cw_bill/billing_period_cw.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const start = '2026-05-05T00:00:00';
  const batchEnd = '2026-06-05T00:00:00';
  const finalRead = '2026-06-02T00:00:00';

  test('electricity slot and invoice header show the same final day', () {
    final header = cwBillingPeriod(start, finalRead);
    expect(header, '05 May 2026 - 01 Jun 2026');
    expect(cwBillingPeriod(start, batchEnd, effectiveEnd: finalRead), header);
  });

  test('ordinary bills and earlier tariff slots keep their own end', () {
    expect(cwBillingPeriod(start, batchEnd), '05 May 2026 - 04 Jun 2026');
    expect(
      cwBillingPeriod(start, '2026-05-15T00:00:00', effectiveEnd: finalRead),
      '05 May 2026 - 14 May 2026',
    );
  });
}
