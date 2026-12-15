import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/deposit_table.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_tenant_termination_dialog.dart';

void main() {
  test('cancellation explanations preserve text and hide wire formatting', () {
    const heading = 'This contra cannot be cancelled.';
    expect(
      depositCancellationMessage('Only the latest payment can be undone.'),
      '$heading\n• Only the latest payment can be undone.',
    );
    expect(
      depositCancellationMessage(['Bill 8 has a balance of 1200']),
      '$heading\n• Bill 8 has a balance of 1,200.00',
    );
    expect(depositCancellationMessage('[]'), heading);
    expect(depositCancellationMessage('[invalid'), heading);
  });

  test('only requirement accepts zero, use cents and normal methods', () {
    for (final bad in ['0', '-1', '10.009', '1e4', '']) {
      expect(validateDepositAmount(bad, requirement: false), isNotNull);
    }
    expect(validateDepositAmount('0', requirement: true), isNull);
    expect(validateDepositAmount('400.00', requirement: false), isNull);
    expect(depositMethods.keys, ['giro', 'non_giro']);
  });
  test('currency formatting is exact and input grouping is validated', () {
    expect(depositMoney('1234567890123456.09'), '1,234,567,890,123,456.09');
    expect(depositMoney('0'), '0.00');
    expect(depositMoney('-1500.5', movement: true), '-1,500.50');
    expect(depositMoney('2150', movement: true), '+2,150.00');
    expect(depositMoney(null), '');
    expect(
      depositReason('Bill 1002 has an unpaid balance of 1300.0'),
      'Bill 1002 has an unpaid balance of 1,300.00',
    );
    expect(validateDepositAmount('1,350.50', requirement: false), isNull);
    expect(validateDepositAmount('1,35', requirement: false), isNotNull);
  });
  test(
    'deposit list matches mirrors by tenant across batches and refreshes',
    () async {
      final rows = List.generate(501, (id) => <String, dynamic>{'id': id + 1});
      final calls = <int>[];
      Future<DepositMap> fetch(List<String> ids) async {
        calls.add(ids.length);
        return {
          for (final id in ids.reversed)
            id: {
              'balance': id,
              'requirement': '1000',
              'shortfall': '${1000 - int.parse(id)}',
            },
        };
      }

      await populateDepositFigures(rows, fetch);
      expect(calls, [500, 1]);
      expect(rows.first['deposit_view_balance'], '1');
      expect(rows.last['deposit_view_shortfall'], '499');
      expect(depositMoney(rows.last['deposit_view_requirement']), '1,000.00');
      final next = [
        <String, dynamic>{'id': '600'},
      ];
      await populateDepositFigures(next, fetch);
      expect(next.single['deposit_view_balance'], '600');
      await expectLater(
        populateDepositFigures(next, (_) async => {}),
        throwsStateError,
      );
    },
  );
  testWidgets('statement and all four forms show current amounts', (
    tester,
  ) async {
    final view = {
      'requirement': '1350',
      'balance': '2150',
      'shortfall': '-800',
      'debt': '2000',
      'contra_limit': '2000',
      'refund_limit': '800',
    };
    for (final action in [null, 'topup', 'requirement', 'contra', 'refund']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DepositSummary(view, action: action)),
        ),
      );
      for (final amount in ['1,350.00', '2,150.00', '-800.00']) {
        expect(find.text(amount), findsOneWidget);
      }
      if (action == null) expect(find.byType(DepositTag), findsNWidgets(3));
      if (action == 'contra') expect(find.text('2,000.00'), findsNWidgets(2));
    }
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DepositConfirmation(
            tenant: 'Example',
            action: 'contra',
            fields: {'amount': '2000', 'remark': 'Final'},
            preview: {
              'before': '2150',
              'after': '150',
              'shortfall': '-150',
              'requirement': '0',
              'debt_after': '0',
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('2,150.00 → 150.00'), findsOneWidget);
    expect(find.textContaining('2,000.00'), findsOneWidget);
  });
  testWidgets(
    'newest first, tied dates keep balances and only eligible row has undo',
    (tester) async {
      final view = {
        'rows': [
          for (int i = 1; i <= 2; i++)
            {
              'id': i,
              'amount': '400.00',
              'entry_timestamp': '2026-09-10',
              'balance': i == 1 ? '1750' : '2150',
            },
          {
            'id': 3,
            'entry_timestamp': '2026-09-11',
            'balance': '2150',
            'remark': 'Review',
          },
        ],
        'can_write': true,
        'reverse_id': '3',
      };
      Widget build() => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DepositTable(view: view, onUndo: (_, row) {}),
          ),
        ),
      );
      await tester.pumpWidget(build());
      expect(
        tester.widget<DataTable>(find.byType(DataTable)).columns.length,
        7,
      );
      final table = tester.widget<DataTable>(find.byType(DataTable));
      expect(table.rows.map((r) => (r.cells[1].child as Text).data), [
        '2026-09-11',
        '2026-09-10',
        '2026-09-10',
      ]);
      expect(table.rows.map((r) => (r.cells[3].child as Text).data), [
        '2,150.00',
        '2,150.00',
        '1,750.00',
      ]);
      expect(find.text('#'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('+400.00'), findsNWidgets(2));
      expect(find.byTooltip('Reverse'), findsOneWidget);
      view['can_write'] = false;
      await tester.pumpWidget(build());
      expect(find.byIcon(Icons.undo), findsNothing);
    },
  );
  testWidgets('settlement replaces the manual checkbox only when flagged', (
    tester,
  ) async {
    for (final manual in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WgtTenantTerminationDialog(
              tenantName: 'test',
              info: {
                if (!manual) ...{
                  'requires_deposit_confirmation': false,
                  'deposit_settled': true,
                  'deposit_balance': '0.00',
                },
              },
            ),
          ),
        ),
      );
      expect(
        find.byType(CheckboxListTile),
        manual ? findsOneWidget : findsNothing,
      );
      expect(
        find.textContaining('Deposit settled'),
        manual ? findsNothing : findsOneWidget,
      );
    }
  });
}
