import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_pag_bill.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_finance.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/bill_credit_adjustments.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/billing_helper2.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/usage/pag_usage_stat_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseBill = <String, dynamic>{
    'from_timestamp': '2026-09-01T00:00:00',
    'to_timestamp': '2026-10-01T00:00:00',
    'billed_cycle_total_amount': 1000,
    'billed_principal_amount': '995.00',
    'billed_gst_amount': 9,
    'interest_info': {'total_interest_amount': 5},
    'mini_soa_info': {'opening_balance': 0, 'closing_balance': 0},
  };

  test(
    'uses frozen lines and a net displayed TCC without changing gross or GST',
    () {
      for (final credit in [100, 1200]) {
        final row = {
          'payment_id': 7,
          'amount': '$credit.00',
          'remark': 'Interest waiver',
        };
        final bill = {
          ...baseBill,
          'billed_credit_adj_amount': credit,
          'billed_credit_adj_info': jsonEncode([row]),
          'billed_payable_amount': 1000 - credit,
        };
        final prepared = prepCalcedBillInfoRl2(bill);
        final credits = prepared['creditAdjustments'] as BillCreditAdjustments;
        expect(
          credits.lines.single.label,
          'Credit Adjustment - Interest waiver',
        );
        expect(credits.lines.single.amount, credit);
        expect(credits.netOfCredits(5), 5 - credit);
        expect(prepared['cycleTotalAmount'], 1000 - credit);
        expect(prepared['payableAmount'], 1000 - credit);
        expect(prepared['gstAmount'], 9);
        expect(bill['billed_cycle_total_amount'], 1000);
        expect(
          BillCreditAdjustments.amountToPay(prepared['payableAmount']),
          credit == 100 ? 900 : 0,
        );
        expect(
          BillCreditAdjustments.creditCarriedForward(prepared['payableAmount']),
          credit == 100 ? 0 : 200,
        );
      }
    },
  );

  test(
    'missing credit fields leave older bills and next-bill carry untouched',
    () {
      final oldBill = prepCalcedBillInfoRl2({
        ...baseBill,
        'billed_payable_amount': '1000',
      });
      expect(oldBill['cycleTotalAmount'], 1000);
      final nextBill = prepCalcedBillInfoRl2({
        ...baseBill,
        'billed_cycle_total_amount': 350,
        'billed_payable_amount': 150,
        'mini_soa_info': {'opening_balance': 200, 'closing_balance': 200},
      });
      expect(nextBill['cycleTotalAmount'], 350);
      expect(nextBill['payableAmount'], 150);
    },
  );

  test('recognizes payment subtype without changing the SOA record type', () {
    final row = {
      'entry_type': 'payment',
      'payment_soa_type': 'credit_adjustment',
    };
    expect(paymentSoaTypeFor(row), PaymentSoaType.creditAdjustment);
    expect(paymentSoaTypeFor(row).tag, 'cadj');
    expect(row['entry_type'], 'payment');
  });

  testWidgets(
    'Gen3 console includes zero non-taxable subtotal and separates carry credit',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final bill = {
        ...baseBill,
        'billed_credit_adj_amount': '5',
        'billed_credit_adj_info': [
          {'payment_id': 7, 'amount': 5, 'remark': 'Interest waiver'},
        ],
        'billed_payable_amount': '-200',
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => getPagTotal(
                context,
                null,
                null,
                null,
                'released',
                PagBillingLcStatus.released,
                986,
                9,
                986,
                9,
                995,
                1000,
                1000,
                '',
                const [],
                const [],
                {
                  'opening_balance': 1195,
                  'closing_balance': 1195,
                  'payment_list': [
                    {
                      'entry_type': 'payment',
                      'payment_soa_type': 'credit_adjustment',
                      'credit_amount': 5,
                      'entry_timestamp': '2026-09-15T00:00:00',
                    },
                  ],
                },
                '2026-09-01',
                '2026-09-30',
                {'total_interest_amount': 5},
                gen3Bill: bill,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Credit Adjustment - Interest waiver'), findsOneWidget);
      expect(find.text('Sub-Total (Non-Taxable)'), findsOneWidget);
      expect(find.text('Total Current Charge'), findsOneWidget);
      expect(find.text('Total Payable'), findsOneWidget);
      expect(find.text('Credit Carried Forward'), findsOneWidget);
      expect(find.text('995.00'), findsNWidgets(2)); // Principal and net TCC.
      expect(
        find.text('0.00'),
        findsNWidgets(2),
      ); // Non-taxable subtotal and payable.
      expect(find.text('200.00'), findsOneWidget);
      expect(find.text('Payment (2026-09-15)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
