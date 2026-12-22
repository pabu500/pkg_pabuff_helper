// Run with HistoricalAmrBrowserTest against an isolated, disposable PostgreSQL schema.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:buff_helper/pagrid_helper/comm_helper/local_storage.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/cw_bill/meter_reading_table.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/wgt_pag_composite_bill_view2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/browser_client.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

import '../gen3_manual_meter_usage_test.dart' as form;

void main() {
  testWidgets('June AMR and July replacement, fallback and retry', (t) async {
    SharedPreferences.setMockInitialValues({});
    await iniSharedPref();
    final base = Uri.parse(const String.fromEnvironment('AMR_SERVER'));
    expect(base.host, '127.0.0.1');
    expect(base.scheme, 'http');
    final local = BrowserClient();
    addTearDown(local.close);
    Future<void> wait(String label) async {
      final target = find.textContaining(label);
      for (int i = 0; i < 250 && target.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      expect(
        target,
        findsWidgets,
        reason: t
            .widgetList<Text>(find.byType(Text))
            .map((e) => e.data)
            .join(' | '),
      );
      await t.pumpAndSettle();
    }

    Future<void> press(String label) async {
      await wait(label);
      final button = find.text(label).first;
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pump();
    }

    Future<void> review(int count, String amount, [String? incoming]) async {
      final response = await t.runAsync(
        () => local.post(base.resolve('review')),
      );
      final bill = jsonDecode(response!.body) as Map<String, dynamic>;
      final lines = cwAmrIntervals(bill);
      expect(lines, hasLength(count));
      expect(double.parse(bill['billed_auto_usage']), double.parse(amount));
      expect(
        double.parse(bill['invoice_usage_cost']),
        double.parse(amount) * 0.5,
      );
      expect(lines.first, contains('SN-original'));
      expect(lines.first, contains('40%'));
      if (count == 2) {
        expect(lines.last, contains('SN-new'));
        expect(lines.last, contains('2026-07-15'));
        expect(lines.last, contains('$incoming kWh'));
      }
      await t.pumpWidget(
        MaterialApp(
          theme: count == 2 ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(body: AmrMeterBreakdown(bill)),
        ),
      );
      await t.pumpAndSettle();
      for (final line in lines) {
        expect(find.text(line), findsOneWidget);
      }
      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          build: (_) => cwFrozenMeterSection(
            bill,
            'E',
            icon: const pw.IconData(65),
            normal: const pw.TextStyle(fontSize: 10),
            tiny: const pw.TextStyle(fontSize: 8),
          )!,
        ),
      );
      final bytes = await t.runAsync(() => pdf.save());
      expect(bytes!.length, greaterThan(500));
    }

    await http.runWithClient(
      () async {
        await form.selectAmrPeriod(t, 6);
        await press('Generate Bill');
        await wait('AMR-100');
        await review(1, '40');
        await form.selectAmrPeriod(t, 7, dark: true);
        await press('Generate Bill');
        await wait('AMR unavailable for meter SN-new');
        await press('Open manual meter billing');
        await press('Get tenant meters');
        await wait('Permission denied');
        expect(find.text('AMR-101'), findsNothing);
        await form.selectAmrPeriod(t, 7, dark: true);
        await press('Generate Bill');
        await wait('Retry automatic billing');
        await t.runAsync(() => local.post(base.resolve('correct')));
        await press('Retry automatic billing');
        await wait('AMR-101');
        await review(2, '68', '20');
        final discard = await t.runAsync(
          () => local.post(base.resolve('regenerate')),
        );
        expect(discard!.statusCode, 200);
        await form.selectAmrPeriod(t, 7);
        await press('Generate Bill');
        await wait('AMR-102');
        await review(2, '72', '24');
        final add = await t.runAsync(
          () => local.post(base.resolve('addition')),
        );
        expect(add!.statusCode, 200);
        await form.selectAmrPeriod(t, 7);
        await press('Generate Bill');
        await wait('AMR-103');
        await review(2, '116', '36');
      },
      () => MockClient((req) async {
        final op = req.url.pathSegments.last;
        if (op == 'gen_bill') {
          return local.post(base.resolve(op), body: req.body);
        }
        if (op == 'get_manual_meter_intervals') {
          return http.Response(
            jsonEncode({
              'error': {'message': 'm:Permission denied'},
            }),
            403,
          );
        }
        final coverage = op == 'get_tariff_package_tariff_rate_info';
        if (!coverage && op != 'get_payment_hold_access') {
          fail('Unexpected request $op');
        }
        final key = coverage
            ? 'tariff_package_tariff_rate_info'
            : 'payment_hold_access';
        return http.Response(
          jsonEncode({
            'data': {
              'result_key': key,
              'result': {
                key: coverage ? {'covered': true} : {'is_authorized': false},
              },
            },
          }),
          200,
        );
      }),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));
}
