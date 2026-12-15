import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/deposit_table.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_tenant_termination_dialog.dart';

void main() {
  test('only requirement accepts zero, use cents and normal methods', () {
    for (final bad in ['0', '-1', '10.009', '1e4', '']) {
      expect(validateDepositAmount(bad, requirement: false), isNotNull);
    }
    expect(validateDepositAmount('0', requirement: true), isNull);
    expect(validateDepositAmount('400.00', requirement: false), isNull);
    expect(depositMethods.keys, ['giro', 'non_giro']);
  });
  testWidgets('six columns, server-selected undo only, read-only hides it', (
    tester,
  ) async {
    final view = {
      'rows': [
        for (int i = 1; i <= 2; i++)
          {'id': i, 'amount': '400.00', 'entry_timestamp': 'Day $i'},
      ],
      'can_write': true,
      'reverse_id': '2',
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
    expect(tester.widget<DataTable>(find.byType(DataTable)).columns.length, 6);
    expect(
      tester.getTopLeft(find.text('Day 1')).dy,
      lessThan(tester.getTopLeft(find.text('Day 2')).dy),
    );
    expect(find.text('+400.00'), findsNWidgets(2));
    expect(find.byTooltip('Reverse'), findsOneWidget);
    view['can_write'] = false;
    await tester.pumpWidget(build());
    expect(find.byIcon(Icons.undo), findsNothing);
  });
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
