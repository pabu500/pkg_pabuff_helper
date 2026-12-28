import 'package:buff_helper/pag_helper/comm/composite_bill_response.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/bill_credit_adjustments.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/cw_bill/meter_reading_table.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/cw_bill/principal_address_cw.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/billing_helper.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/billing_helper2.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/meter_usage_cost_rounding.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/tenant/pag_ems_type_usage_calc_rl.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/tenant/pag_ems_type_usage_calc_rl2.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/tenant/pag_ems_type_usage_calc2.dart';

import 'dart:typed_data';

import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/pag_pdf_bill.dart'
    as gen2;
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/pag_pdf_bill2.dart'
    as gen3;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Keep PDF tests offline and deterministic; standard PDF fonts cover these labels.
class _OfflineCache extends PdfMemoryCache {
  @override
  Future<Uint8List> resolve({
    required String name,
    required Uri uri,
    bool cache = true,
    Map<String, String>? headers,
  }) async {
    final fontDir = Platform.environment['CWP2_PDF_FONT_DIR'];
    if (fontDir != null) {
      return File('$fontDir/$name.ttf').readAsBytes();
    }
    throw StateError('offline test');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalCache = PdfBaseCache.defaultCache;
  setUp(() => PdfBaseCache.defaultCache = _OfflineCache());
  tearDown(() => PdfBaseCache.defaultCache = originalCache);
  for (final gen in [2, 3]) {
    test('Gen$gen uses the same font and size for both trading names', () async {
      const manager = 'The Management Corporation Strata Title Plan No. 4622';
      const tenant = 'The Subsidiary Management Corporation No. 3 - '
          'Strata Title Plan No. 4622';
      final invoice = _invoice(
        gen,
        null,
        manager: manager,
        tenant: tenant,
        address: 'Singapore 189767',
        contact: 'Accounts Payable',
      );
      final doc = pw.Document(compress: false, verbose: true);
      doc.addPage(
        await invoice.getPage1(logo: pw.MemoryImage(await _testPng(32))),
      );
      final bytes = await doc.save();
      final text = _pdfText(bytes);
      expect(text, contains(manager));
      expect(text, contains(tenant));
      expect(text, contains('Singapore 189767 Attn: Accounts Payable'));

      // Compare the first two "The" runs, before the regular disclosure.
      final fonts = RegExp(
        r'setFont\((\d+ 0 R, size: [\d.]+),[^\n]*\n[^\n]*\n[^\n]*drawString\("The"\)',
      ).allMatches(latin1.decode(bytes)).map((m) => m[1]).toList();
      expect(fonts.length, greaterThanOrEqualTo(2));
      expect(fonts[1], fonts[0]);
      expect(fonts[0], endsWith('size: 9.5'));
      final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
      if (output != null) {
        await File('$output/gen$gen-trading-names.pdf').writeAsBytes(bytes);
      }
    });

    test('Gen$gen keeps long manager names intact in both columns', () async {
      const manager = 'The Management Corporation Strata Title Plan No. 4622 '
          'South Beach Commercial and Residential Development Management';
      final invoice = _invoice(
        gen,
        null,
        manager: manager,
        address: 'Singapore 688236',
        contact: 'Alicia Tan',
      );
      final doc = pw.Document(compress: false, verbose: true);
      doc.addPage(
        await invoice.getPage1(logo: pw.MemoryImage(await _testPng(32))),
      );
      final bytes = await doc.save();
      final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
      if (output != null) {
        await File('$output/gen$gen-header.pdf').writeAsBytes(bytes);
      }
      final text = _pdfText(bytes);
      expect(manager.allMatches(text), hasLength(2));
      expect(text, contains('Attn: Alicia Tan'));
      expect(text.indexOf('Bill Date:'), greaterThan(text.indexOf('Billing Period:')));
      expect(doc.document.pdfPageList.pages, hasLength(1));
    });

    test('Gen$gen prints Attn below the address only for a named contact', () async {
      final prepare = gen == 2 ? prepCalcedBillInfoRl : prepCalcedBillInfoRl2;
      for (final name in [
        '  Alicia Tan  ',
        'Alexandra Elizabeth Tan (Accounts Payable Department)',
        '   ',
        null,
      ]) {
        final data = prepare({
          'from_timestamp': '2026-09-01T00:00:00',
          'to_timestamp': '2026-10-01T00:00:00',
          'tenant_billing_contact_name': name,
          'tenant_billing_address_line_3': 'Singapore 688236',
          'mini_soa_info': <String, dynamic>{},
          'interest_info': <String, dynamic>{},
        });
        final invoice = _invoice(
          gen,
          null,
          address: data['tenantBillingAddressLine3'],
          contact: data['tenantBillingContactName'],
        );
        final doc = pw.Document(compress: false, verbose: true);
        doc.addPage(
          await invoice.getPage1(logo: pw.MemoryImage(await _testPng(32))),
        );
        final text = RegExp(r'drawString\("([^"\r\n]*)"\)')
            .allMatches(latin1.decode(await doc.save()))
            .map((match) => match[1])
            .join(' ');
        expect(text, contains('Singapore 688236'));
        if (name == null || name.trim().isEmpty) {
          expect(text, isNot(contains('Attn:')));
        } else {
          expect(text, contains('Singapore 688236 Attn: ${name.trim()}'));
        }
      }
    });
  }
  test(
    'Gen3 invoice prints a carried credit with a 255-character remark',
    () async {
      final remark = '${List.filled(50, 'abcd ').join()}FINAL';
      final bill = _invoice(
        3,
        null,
        creditAdjustments: BillCreditAdjustments(
          amount: 1200,
          lines: [BillCreditAdjustment(amount: 1200, remark: remark)],
        ),
        cycleTotal: -200,
        payable: -200,
      ) as gen3.PagPdfBillCwP2Gen3;
      final doc = pw.Document(compress: false, verbose: true);
      doc.addPage(
        await bill.getPage1(logo: pw.MemoryImage(await _testPng(32))),
      );
      final bytes = await doc.save();
      expect(bytes.length, greaterThan(1000));
      expect(bill.amountToPay, 0);
      expect(bill.creditCarriedForward, 200);
      expect(remark.length, 255);
      final text = RegExp(r'drawString\("([^"\r\n]*)"\)')
          .allMatches(latin1.decode(bytes))
          .map((match) => match[1])
          .join(' ');
      expect(text, contains('Credit Adjustment - abcd'));
      expect(text, contains('FINAL'));
      expect(text, contains('Credit Carried Forward'));
      expect(text, contains(r'$-1,200.00'));
      expect(text, contains(r'$-200.00'));
      expect(text, contains(r'$0.00'));
      expect(doc.document.pdfPageList.pages.length, 1);
    },
  );
  test('Gen3 invoice shows every credit when remarks span pages', () async {
    final bill = _invoice(
      3,
      null,
      creditAdjustments: BillCreditAdjustments(
        amount: 3000,
        lines: [
          for (var i = 1; i <= 30; i++)
            BillCreditAdjustment(
              amount: 100,
              remark: '${List.filled(24, 'test word ').join()}LINE$i-END',
            ),
        ],
      ),
      cycleTotal: -2000,
      payable: -2000,
    ) as gen3.PagPdfBillCwP2Gen3;
    final doc = pw.Document(compress: false, verbose: true);
    doc.addPage(await bill.getPage1(logo: pw.MemoryImage(await _testPng(32))));
    final text = latin1.decode(await doc.save());
    expect(doc.document.pdfPageList.pages.length, greaterThan(1));
    for (var i = 1; i <= 30; i++) {
      expect(
        text.contains('drawString("LINE$i-END")'),
        isTrue,
        reason: 'Missing credit $i',
      );
    }
  });
  test('Gen3 preview and issued bill use the stored manual meter cost', () {
    final preview = PagEmsTypeUsageCalc2(
      costDecimals: 2,
      meterType: 'E',
      rate: 253.87,
      frozenManualCost: 634.67,
      manualUsageList: [{'meter_type': 'E', 'usage': 2.5}],
    )..doSingularCalc();
    final issued = PagEmsTypeUsageCalcRl2(
      costDecimals: 2,
      meterType: 'E',
      billedRate: 253.87,
      billedManualUsage: 2.5,
      frozenManualCost: 634.67,
      lineItemList: const [],
    )..doSingularCalc();
    expect(preview.getTypeUsage('E')!.cost, 634.67);
    expect(issued.getTypeUsage('E')!.cost, 634.67);
  });

  test('meter cents reconcile to the billed total including half cents', () {
    final rounding = MeterUsageCostRounding();
    final costs = [for (var i = 0; i < 3; i++) rounding.add(1, 0.335)!];
    expect(costs, [0.34, 0.33, 0.34]);
    expect(costs.reduce((a, b) => a + b), closeTo(1.01, 1e-9));
    expect(MeterUsageCostRounding().add(2.5, 253.87), 634.68);
    expect(MeterUsageCostRounding().add(0, 1), 0);
    expect(MeterUsageCostRounding().add(null, 1), isNull);
    expect(MeterUsageCostRounding().add(1, null), isNull);
    expect(MeterUsageCostRounding().add(-10, 2), -20);
  });
  test(
    'principal address uses account premises and skips blank address parts',
    () {
      final bill = <String, dynamic>{
        'from_timestamp': '2026-09-01T00:00:00',
        'to_timestamp': '2026-10-01T00:00:00',
        'tenant_building_address_line_1': ' 1 Choa Chu Kang Grove ',
        'tenant_building_address_line_2': 'ITE College West',
        'tenant_location_label': 'Blk 5 Rooftop',
        'tenant_building_address_line_3': 'Singapore 688236',
        'tenant_billing_address_line_1': 'Different mailing address',
      'mini_soa_info': <String, dynamic>{},
      'interest_info': <String, dynamic>{},
      };
      for (final prepare in [prepCalcedBillInfoRl, prepCalcedBillInfoRl2]) {
        expect(
          prepare(bill)['principalAddress'],
          '1 Choa Chu Kang Grove, ITE College West, Blk 5 Rooftop, Singapore 688236',
        );
        for (final blank in [null, '', '   ']) {
          expect(
            prepare({
              ...bill,
              'tenant_building_address_line_2': blank,
            })['principalAddress'],
            '1 Choa Chu Kang Grove, Blk 5 Rooftop, Singapore 688236',
          );
        }
      }
      expect(
        cwPrincipalAddress({
          'tenant_billing_address_line_1': 'Mailing address',
        }),
        '',
      );
    },
  );
  test('released meter details survive JSON and single-item wrappers', () async {
    final snapshot = {
      'version': 1,
      'sections': [
        {
          'meter_type': 'E',
          'unit': 'kWh',
          'label': 'Electricity',
          'rows': [
            ['Tower', 'SN-001', '#01-02', '12', '13', '1', '1.000', '0.30'],
          ],
        },
      ],
    };
    for (final value in [snapshot, jsonEncode(snapshot), [snapshot]]) {
      final slot = <String, dynamic>{
        'from_timestamp': '2026-11-01T00:00:00',
        'to_timestamp': '2026-12-01T00:00:00',
        'billed_meter_details': value,
      };
      final bill = decodeCompositeBill({
        'singular_billing_rec_list': [slot],
      });
      final slots =
          bill['singular_billing_rec_list'] as List<Map<String, dynamic>>;
      for (final gen in [2, 3]) {
        final doc = pw.Document(compress: false, verbose: true);
        doc.addPage(await _invoice(gen, null, singularUsage: slots).getPage2());
        final text = _pdfText(await doc.save());
        expect(text, contains('SN-001'));
        expect(text, contains('1.000'));
        expect(text, contains('0.30'));
      }
      expect(cwMeterPremisesAddresses({}, [slot]), ['Tower #01-02']);
      expect(slot['billed_meter_details'], snapshot);
    }
  });

  test('invalid snapshots cannot silently replace billed readings', () {
    for (final value in [
      'not JSON',
      'null',
      [],
      [{}, {}],
      {'version': 2, 'sections': []},
      {'version': 1, 'sections': 'broken'},
    ]) {
      expect(
        () => decodeCompositeBill({
          'singular_billing_rec_list': [
            {'billed_meter_details': value},
          ],
        }),
        throwsFormatException,
      );
    }
  });

  test(
    'Gen3 manual meter details keep a zero and a timed tariff split',
    () async {
      Map<String, dynamic> slot(String reason, {int meterCount = 1}) => {
        'from_timestamp': '2026-09-01T00:00:00',
        'to_timestamp': '2026-10-01T00:00:00',
        'exclude_auto_usage': true,
        'billed_meter_details': {
          'version': 1,
          'capture_reason': reason,
          'sections': [
            {
              'meter_type': 'E',
              'label': 'Electricity',
              'unit': 'kWh',
              'manual_usage': '60',
              'display_usage': '60',
              'manual_meter_usage': [
                for (var i = 1; i <= meterCount; i++) ...[
                  {
                    'meter_sn': 'M-$i',
                    'meter_location': '#01-01',
                    'from_timestamp': '2026-09-01T00:00:00',
                    'to_timestamp': '2026-09-15T12:00:00',
                    'unit': 'kWh',
                    'quantity': '0',
                    'rate': '0.2',
                    'amount': '0.00',
                  },
                  {
                    'meter_sn': 'M-$i',
                    'meter_location': '#01-01',
                    'from_timestamp': '2026-09-15T12:00:00',
                    'to_timestamp': '2026-10-01T00:00:00',
                    'unit': 'kWh',
                    'quantity': '60',
                    'rate': '0.3',
                    'amount': '18.00',
                  },
                ],
              ],
            },
          ],
        },
      };
      final draft = slot('generation');
      final verified = slot('verification');
      expect(cwManualMeterRows(draft), [
        [
          'M-1',
          '#01-01',
          '2026-09-01 to\n2026-09-15 12:00:00',
          'Manual',
          '',
          '',
          '0 kWh',
          '0.2',
          '0.00',
        ],
        [
          'M-1',
          '#01-01',
          '2026-09-15 12:00:00 to\n2026-10-01',
          'Manual',
          '',
          '',
          '60 kWh',
          '0.3',
          '18.00',
        ],
      ]);
      expect(cwManualMeterRows(verified), cwManualMeterRows(draft));
      for (final bill in [draft, verified]) {
        final doc = pw.Document();
        doc.addPage(await _invoice(3, null, singularUsage: [bill]).getPage2());
        expect(await doc.save(), isNotEmpty);
        expect(doc.document.pdfPageList.pages, hasLength(1));
      }
      final manyMeters = pw.Document();
      manyMeters.addPage(
        await _invoice(
          3,
          null,
          singularUsage: [slot('generation', meterCount: 55)],
        ).getPage2(),
      );
      expect(await manyMeters.save(), isNotEmpty);
      expect(manyMeters.document.pdfPageList.pages.length, greaterThan(1));
    },
  );
  test('premises group frozen, live and manual locations without changing meter rows', () {
    final bill = {
      'tenant_building_address_line_1': ' 42 Example Road ',
      'tenant_building_address_line_2': ' Main Block ',
      'tenant_building_address_line_3': 'Example City 123456',
      'tenant_location_label': '#01-01',
    };
    final slots = <Map<String, dynamic>>[
      {
        'billed_meter_details': {
          'sections': [
            {
              'rows': [
                ['Main Block', 'M1', ' #01-01 '],
                ['Main Block', 'M2', '#02-01'],
                ['Annex', 'M3', '#01-01'],
                ['Annex', 'M4', '#01-02'],
              ],
              'manual_meter_usage': [
                {'meter_sn': 'M5', 'meter_location': '#03-01'},
              ],
            },
          ],
        },
      },
      {
        'tenant_usage_summary': {
          'meter_group_usage_list': [
            {
              'meter_group_usage_summary': {
                'meter_usage_list': [
                  for (final unit in ['#02-01', '', '#02-02'])
                    {
                      'meter_usage_summary': {
                        'building_label': 'Main Block',
                        'location_label': unit,
                      },
                    },
                ],
              },
            },
          ],
        },
      },
    ];
    expect(cwMeterPremisesAddresses(bill, slots), [
      '42 Example Road, Main Block #01-01 & #02-01 & #02-02, Example City 123456',
      'Annex #01-01 & #01-02',
      '#03-01',
    ]);
    expect(
      cwMeterPremisesAddresses({
        ...bill,
        'tenant_building_label': 'Main Block',
        'tenant_building_address_line_2': ' ',
        'tenant_building_address_line_3': '',
      }, slots).first,
      '42 Example Road, #01-01 & #02-01 & #02-02',
    );
  });
  for (final gen in [2, 3]) {
    test(
      'Gen$gen places the disclosure by the tenant and GIRO under totals',
      () async {
        for (final (method, payable, showGiroNote) in [
          ('giro', 123.0, true),
          ('tt', 123.0, false),
          ('giro', 0.0, gen == 2),
        ]) {
          final doc = pw.Document(compress: false, verbose: true);
          final invoice = _invoice(
            gen,
            null,
            paymentMethod: method,
            payable: payable,
          );
          doc.addPage(
            await invoice.getPage1(logo: pw.MemoryImage(await _testPng(32))),
          );
          final bytes = await doc.save();
          final text = _pdfText(bytes);
          expect(doc.document.pdfPageList.pages, hasLength(1));
          const disclosure = 'C&W Services (S) Pte. Ltd. is billing on behalf of';
          final match = disclosure.allMatches(text).single;
          expect(text, contains('Example Tenant'));
          expect(match.start, greaterThan(text.indexOf('Example Tenant')));
          expect(match.start, lessThan(text.indexOf('Billing Period:')));
          expect('Example Asset Manager'.allMatches(text), hasLength(2));
          final giroTitle = text.indexOf('Note for GIRO tenants:');
          if (showGiroNote) {
            expect(text, contains('Total Amt.'));
            expect(giroTitle, greaterThan(text.indexOf('Total Amt.')));
            expect(text, contains('processed on the next business day.'));
          } else {
            expect(giroTitle, -1);
          }
          final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
          if (output != null && showGiroNote && payable > 0) {
            await File('$output/gen$gen-giro-layout.pdf').writeAsBytes(bytes);
          }
        }
      },
    );
    test(
      'Gen$gen compiled invoices retain each invoice’s AMGR logo when saved',
      () async {
        final fallback = pw.MemoryImage(await _testPng(1));
        final prepare = gen == 2 ? prepCalcedBillInfoRl : prepCalcedBillInfoRl2;
        final invoices = [
          for (final width in [7, 9, 0])
            _invoice(gen, null, invoiceLogo: prepare({
              'from_timestamp': '2026-09-01T00:00:00',
              'to_timestamp': '2026-10-01T00:00:00',
              'mini_soa_info': <String, dynamic>{},
              'interest_info': <String, dynamic>{},
              if (width > 0) 'landlord_logo_png_base64': base64Encode(await _testPng(width)),
            })['landlordLogoPngBase64'] as String?),
        ];
        final doc = pw.Document();
        for (final invoice in invoices) {
          doc.addPage(await invoice.getPage1(logo: fallback));
          doc.addPage(await invoice.getPage2(logo: fallback));
        }
        await doc.save();

        final pages = doc.document.pdfPageList.pages;
        expect(pages.length, 6);
        for (final (index, width) in [7, 9, 1].indexed) {
          final images = pages[index * 2].xObjects.values.whereType<PdfImage>();
          expect(images.single.width, width);
          expect(
            pages[index * 2 + 1].xObjects.values.whereType<PdfImage>(),
            isEmpty,
          );
        }
      },
    );
    test(
      'Gen$gen meter costs render with allocation and billing rate',
      () async {
        final legacyCalc = PagEmsTypeUsageCalcRl(
          costDecimals: 2,
          billedAutoUsageE: 5000.5,
          billedUsageFactorE: 2,
          billedRateE: 0.335,
          lineItemList: const [],
        )..doSingularCalc();
        final calc = PagEmsTypeUsageCalcRl2(
          costDecimals: 2,
          meterType: 'E',
          billedAutoUsage: 10001,
          billedRate: 0.335,
          lineItemList: const [],
        )..doSingularCalc();
        final slot = <String, dynamic>{
          'from_timestamp': '2026-09-01T00:00:00',
          'to_timestamp': '2026-10-01T00:00:00',
          'exclude_auto_usage': 'false',
          'meter_type_rate_info': <String, dynamic>{},
          'usage_calc_rl': legacyCalc,
          'usage_calc_rl2': calc,
          'tenant_usage_summary': {
            'meter_group_usage_list': [
              {
                'meter_type': 'E',
                'meter_group_usage_summary': {
                  'meter_usage_list': [
                    for (final usage in ['10000', '1'])
                      {
                        'meter_usage_summary': {
                          'meter_sn': '20110310-000039',
                          'building_label': 'Tower One',
                          'location_label': '#12-123',
                          'first_reading_timestamp': '2026-09-01T00:00:00',
                          'last_reading_timestamp': '2026-10-01T00:00:00',
                          'first_reading_value': '123456.789',
                          'last_reading_value': '133456.789',
                          'usage': usage,
                          'percentage': '50',
                          'multiplier_factor': '2',
                        },
                      },
                  ],
                },
              },
            ],
          },
        };
        final doc = pw.Document();
        doc.addPage(
          await _invoice(gen, null, singularUsage: [slot]).getPage2(),
        );
        final bytes = await doc.save();
        expect(bytes.length, greaterThan(1000));
        expect(doc.document.pdfPageList.pages.length, 1);
        final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
        if (output != null) {
          await File('$output/gen$gen-meter-cost.pdf').writeAsBytes(bytes);
        }
        // The account address differs from the meters' building and unit.
        for (final (label, address) in <String, String>{
          'principal-address': '1 Choa Chu Kang Grove, ITE College West, Blk 5 Rooftop, Singapore 688236',
          'optional-address-line':
              '1 Choa Chu Kang Grove, Blk 5 Rooftop, Singapore 688236',
          'long-address': '1 Choa Chu Kang Grove, ITE College West Training and Administration Building, Blk 5 Rooftop Mechanical and Electrical Services Area, Singapore 688236',
        }.entries.map((entry) => (entry.key, entry.value))) {
          final addressed = pw.Document();
          final invoice = _invoice(
            gen,
            null,
            singularUsage: [slot],
            principalAddress: address,
            electricityTrending: [
              {'label': '2026-09', 'value': 10001.0},
            ],
          );
          addressed.addPage(await invoice.getPage2());
          final addressedBytes = await addressed.save();
          expect(addressed.document.pdfPageList.pages.length, 1);
          if (output != null) {
            await File('$output/gen$gen-$label.pdf')
                .writeAsBytes(addressedBytes);
          }
        }
        final multiSlot = pw.Document();
        multiSlot.addPage(
          await _invoice(
            gen,
            null,
            singularUsage: [
              slot,
              {
                ...slot,
                'from_timestamp': '2026-10-01T00:00:00',
                'to_timestamp': '2026-11-01T00:00:00',
              },
            ],
          ).getPage2(),
        );
        final multiSlotBytes = await multiSlot.save();
        expect(multiSlot.document.pdfPageList.pages.length, 1);
        if (output != null) {
          await File('$output/gen$gen-multi-slot.pdf')
              .writeAsBytes(multiSlotBytes);
        }
      },
    );
    test(
      'Gen$gen prints frozen meter rows without a live meter lookup',
      () async {
        final slot = <String, dynamic>{
          'from_timestamp': '2026-09-01T00:00:00',
          'to_timestamp': '2026-10-01T00:00:00',
          'billed_meter_details': {
            'version': 1,
            'sections': [
              {
                'meter_type': 'E',
                'label': 'Electricity',
                'unit': 'kWh',
                'rows': [
                  [
                    'Frozen Tower',
                    'SN-ARCHIVED',
                    '#01-01',
                    '12',
                    '13',
                    '2.0',
                    '2.000',
                    '0.67',
                  ],
                  [
                    'Frozen Tower',
                    'SN-ARCHIVED-2',
                    '#02-01',
                    '13',
                    '14',
                    '2.0',
                    '2.000',
                    '0.67',
                  ],
                ],
              },
              {
                'meter_type': 'W',
                'unit': 'CuM',
                'manual_usage': '1234',
                'display_usage': '1,234',
              },
            ],
          },
        };
        final prepare = gen == 2 ? prepCalcedBillInfoRl : prepCalcedBillInfoRl2;
        final addresses = prepare({
          'from_timestamp': '2026-09-01T00:00:00',
          'to_timestamp': '2026-10-01T00:00:00',
          'mini_soa_info': <String, dynamic>{},
          'interest_info': <String, dynamic>{},
          'tenant_building_address_line_1': '42 Example Road',
          'tenant_building_address_line_2': 'Main Block',
          'tenant_building_address_line_3': 'Example City 123456',
          'tenant_location_label': '#99-99',
          'meter_premises': [
            for (final unit in ['#01-01', ' #02-01 ', '#01-01', ''])
              {
                'building_id': '51',
                'building_label': 'Frozen Tower',
                'address_line_1': '42 Example Road',
                'address_line_2': 'Main Block',
                'address_line_3': 'Example City 123456',
                'unit': unit,
              },
            {
              'building_id': '52',
              'building_label': 'Frozen Tower',
              'address_line_1': '44 Example Road',
              'address_line_2': ' ',
              'address_line_3': 'Example City 654321',
              'unit': '#01-01',
            },
          ],
          'singular_billing_rec_list': [slot],
        })['premisesAddresses'] as List<String>;
        final doc = pw.Document(compress: false, verbose: true);
        doc.addPage(
          await _invoice(
            gen,
            null,
            singularUsage: [slot],
            premisesAddresses: addresses,
          ).getPage2(),
        );
        final bytes = await doc.save();
        final text = _pdfText(bytes);
        expect(addresses, [
          '42 Example Road, Main Block #01-01 & #02-01, Example City 123456',
          '44 Example Road, #01-01, Example City 654321',
        ]);
        for (final address in addresses) {
          expect(text, contains(address));
        }
        expect(text, isNot(contains('#99-99')));
        expect(text.split(' '), containsAll(['SN-ARCHIVED', 'SN-ARCHIVED-2']));
        expect(doc.document.pdfPageList.pages, hasLength(1));
        final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
        if (output != null) {
          await File('$output/gen$gen-frozen-meter.pdf').writeAsBytes(bytes);
        }
      },
    );
    test('Gen$gen charts paginate and leave billing data unchanged', () async {
      final trending = <Map<String, dynamic>>[
        for (var month = 9; month >= 2; month--)
          {'label': '2026-$month', 'value': month * 10.0},
      ];
      final before = trending
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final invoice = _invoice(gen, trending);
      final doc = pw.Document();
      doc.addPage(await invoice.getPage2());
      final bytes = await doc.save();
      expect(bytes.length, greaterThan(1000));
      expect(doc.document.pdfPageList.pages.length, 2);
      expect(trending, before);
      // Bill compilation and single download both use this same page builder.
      final repeated = pw.Document();
      repeated.addPage(await invoice.getPage2());
      expect(await repeated.save(), isNotEmpty);
      expect(trending, before);
      final output = Platform.environment['CWP2_PDF_PREVIEW_DIR'];
      if (output != null)
        await File('$output/gen$gen-trending.pdf').writeAsBytes(bytes);
    });
    test('Gen$gen first bill with zero usage renders a single month', () async {
      final doc = pw.Document();
      doc.addPage(
        await _invoice(gen, [
          {'label': '2026-09', 'value': 0.0},
        ]).getPage2(),
      );
      expect(await doc.save(), isNotEmpty);
      expect(doc.document.pdfPageList.pages.length, 2);
    });
    test('Gen$gen bills without consumption history still render', () async {
      final doc = pw.Document();
      doc.addPage(await _invoice(gen, null).getPage2());
      expect(await doc.save(), isNotEmpty);
      expect(doc.document.pdfPageList.pages.length, 1);
    });
  }
}

dynamic _invoice(
  int gen,
  List<Map<String, dynamic>>? trending, {
  List<Map<String, dynamic>> singularUsage = const [],
  String? invoiceLogo,
  String manager = 'Example Asset Manager',
  String tenant = 'Example Tenant',
  String contact = '',
  String address = '',
  String principalAddress = '',
  List<String> premisesAddresses = const [],
  String paymentMethod = '',
  List<Map<String, dynamic>>? electricityTrending,
  BillCreditAdjustments? creditAdjustments,
  double? cycleTotal,
  double payable = 0,
}) {
  final constructor = gen == 2
      ? gen2.PagPdfBillCwP2.new
      : gen3.PagPdfBillCwP2Gen3.new;
  return Function.apply(constructor, [], <Symbol, dynamic>{
    #customerName: '',
    #principalAddress: principalAddress,
    #premisesAddresses: premisesAddresses,
    #tenantAccountNumber: '',
    #customerCompanyTradingName: tenant,
    #tenantBillingAddressLine1: '',
    #tenantBillingAddressLine2: '',
    #tenantBillingAddressLine3: address,
    #tenantBillingContactName: contact,
    #customerType: '',
    #strDepositAmount: '',
    #paymentMethod: paymentMethod,
    #gst: null,
    #billingRecName: '',
    #billLabel: '',
    #invoiceNumber: 'CWP2-2026-09-001',
    #strFrom: '2026-09-01T00:00:00',
    #strTo: '2026-10-01T00:00:00',
    #strEffectiveTo: '',
    #strBillDate: '2026-10-05T00:00:00',
    #strBillTimeRange: '',
    #subTotalAmount: null,
    #gstAmount: null,
    #totalAmount: null,
    #cycleTotalAmount: cycleTotal,
    if (creditAdjustments != null) #creditAdjustments: creditAdjustments,
    #totalUsageCost: null,
    #typeRateE: null,
    #typeRateW: null,
    #typeRateB: null,
    #typeRateN: null,
    #typeRateG: null,
    #typeRateSE1: null,
    #typeUsageE: null,
    #typeUsageW: null,
    #typeUsageB: null,
    #typeUsageN: null,
    #typeUsageG: null,
    #typeUsageSE1: null,
    #typeCostE: null,
    #typeCostW: null,
    #typeCostB: null,
    #typeCostN: null,
    #typeCostG: null,
    #typeCostSE1: null,
    #trendingE: electricityTrending ?? trending,
    #trendingW: trending,
    #trendingB: trending,
    #trendingN: trending,
    #trendingG: trending,
    #trendingSE1: trending,
    #tax: 0.0,
    #paymentInfo: '',
    #interestInfo: null,
    #lineItemLabel1: null,
    #lineItemValue1: null,
    #lineItemLabel2: null,
    #lineItemValue2: null,
    #lineItemLabel3: null,
    #lineItemValue3: null,
    #billedBciInfoList: null,
    #payableAmount: payable,
    #strDueDate: '2026-10-21T00:00:00',
    #baseColor: PdfColors.blueGrey,
    #accentColor: PdfColors.blueGrey,
    #assetFolder: null,
    #landlordLogoPngBase64: invoiceLogo,
    #tenantSingularUsageInfoList: List<Map<String, dynamic>>.of(singularUsage),
    #miniSoaInfo: null,
    #billedAmgrCompanyTradingName: manager,
    #billedAmgrCompanyRegNumber: null,
    #billedAmgrGstRegNumber: null,
    #amgrAddressLine1: null,
    #amgrAddressLine2: null,
    #amgrAddressLine3: null,
    #amgrBankAccountName: null,
    #amgrBankAccountNumber: null,
    #amgrBankLabel: null,
    #amgrBankCode: null,
    #amgrBankBranchCode: null,
    #amgrBankSwiftCode: null,
    #amgrBankPayNow: null,
    #strCollectionStartDate: '2026-09-01T00:00:00',
    #strCollectionEndDate: '2026-09-30T00:00:00',
  });
}

String _pdfText(Uint8List bytes) => RegExp(r'drawString\("([^"\r\n]*)"\)')
    .allMatches(latin1.decode(bytes))
    .map((match) => match[1]!.trim())
    .join(' ');

Future<Uint8List> _testPng(int width) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xff008080), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, 3);
  final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  image.dispose();
  picture.dispose();
  return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
}
