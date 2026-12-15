import 'package:material_ui/material_ui.dart';

const depositMethods = {'giro': 'GIRO', 'non_giro': 'Non-GIRO'};
const depositOldestFirst = true;
const depositActions = {
  'topup': 'Top-up',
  'requirement': 'Set Requirement',
  'contra': 'Contra',
  'refund': 'Refund',
  'reversal': 'Reverse',
  'cancel_contra': 'Cancel contra',
};
typedef DepositMap = Map<String, dynamic>;

String? validateDepositAmount(String? input, {required bool requirement}) {
  final value = input?.trim() ?? '';
  if (!RegExp(r'^\d{1,16}(\.\d{1,2})?$').hasMatch(value)) {
    return 'Enter an amount with up to two decimal places';
  }
  if (!requirement && num.parse(value) == 0) return 'Enter a positive amount';
  return null;
}

class DepositTable extends StatelessWidget {
  const DepositTable({super.key, required this.view, required this.onUndo});
  final DepositMap view;
  final void Function(String, Map) onUndo;
  @override
  Widget build(BuildContext context) {
    final rows = (view['rows'] as List).cast<Map>();
    return DataTable(
      columns: [
        for (final label in [
          'Entry Time',
          'Total Requirement',
          'Balance',
          'Shortfall',
          'Credit/Debit',
          'Remarks',
        ])
          DataColumn(
            label: Text(label),
            numeric: label != 'Entry Time' && label != 'Remarks',
          ),
      ],
      rows: [
        for (final row in depositOldestFirst ? rows : rows.reversed)
          DataRow(
            cells: [
              for (final key in [
                'entry_timestamp',
                'requirement_amount',
                'balance',
                'shortfall',
                'amount',
              ])
                DataCell(
                  Text(
                    key == 'amount' && (num.tryParse('${row[key]}') ?? 0) > 0
                        ? '+${row[key]}'
                        : (row[key] ?? '').toString(),
                  ),
                ),
              DataCell(
                Row(
                  children: [
                    Text(
                      [
                        depositActions[row['entry_type']] ?? '',
                        row['remark'],
                        depositMethods[row['payment_method']],
                        row['reference_no'],
                        if (row['reversed'] == true) 'Reversed',
                      ].where((v) => v != null && v != '').join('  '),
                    ),
                    for (final undo in const {
                      'reverse_id': 'reversal',
                      'cancel_id': 'cancel_contra',
                    }.entries)
                      if (view['can_write'] == true &&
                          view[undo.key]?.toString() == row['id'].toString())
                        IconButton(
                          tooltip: depositActions[undo.value],
                          icon: const Icon(Icons.undo),
                          onPressed: () => onUndo(undo.value, row),
                        ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
