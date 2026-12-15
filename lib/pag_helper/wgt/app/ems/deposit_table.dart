import 'dart:convert';

import 'package:material_ui/material_ui.dart';

const depositMethods = {'giro': 'GIRO', 'non_giro': 'Non-GIRO'};
const depositActions = {
  'topup': 'Top-up',
  'requirement': 'Set Requirement',
  'contra': 'Contra',
  'refund': 'Refund',
  'reversal': 'Reverse',
  'cancel_contra': 'Cancel contra',
};
const depositFigures = {
  'requirement': 'Requirement',
  'balance': 'Balance',
  'shortfall': 'Shortfall',
};
typedef DepositMap = Map<String, dynamic>;

// The API supplies decimal strings. Keep the cents exact even on web.
final _decimal = RegExp(r'^(-?)(\d+|\d{1,3}(?:,\d{3})+)(?:\.(\d{1,2}))?$');
String depositMoney(Object? raw, {bool movement = false}) {
  final match = _decimal.firstMatch(raw?.toString().trim() ?? '');
  if (match == null) return raw == null ? '' : raw.toString();
  final digits = match[2]!
      .replaceAll(',', '')
      .replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final cents = (match[3] ?? '').padRight(2, '0');
  final grouped = digits.replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'),
    (m) => '${m[0]},',
  );
  final zero = digits == '0' && cents == '00';
  final sign = zero
      ? ''
      : match[1] == '-'
      ? '-'
      : movement
      ? '+'
      : '';
  return '$sign$grouped.$cents';
}

// Lifecycle refusals can include an account or bill balance. Preserve the
// reason and identifiers, formatting only the balance stated by the server.
String depositReason(String reason) => reason.replaceAllMapped(
  RegExp(r'(balance of )(-?\d+(?:\.\d{1,2})?)(?=[; ]|$)'),
  (m) => '${m[1]}${depositMoney(m[2])}',
);

// ORE returns a plain explanation or a JSON-encoded list of reversal checks.
String depositCancellationMessage(Object? value) {
  const fallback = 'This contra cannot be cancelled.';
  if (value is String && value.trimLeft().startsWith('[')) {
    try {
      value = jsonDecode(value);
    } on FormatException {
      return fallback;
    }
  }
  final reasons = (value is List ? value : [value])
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .map(depositReason);
  if (reasons.isEmpty) return fallback;
  return [fallback, ...reasons.map((s) => '• $s')].join('\n');
}

Future<void> populateDepositFigures(
  List<DepositMap> rows,
  Future<DepositMap> Function(List<String>) fetch,
) async {
  for (var start = 0; start < rows.length; start += 500) {
    final batch = rows.skip(start).take(500);
    final page = await fetch([for (final row in batch) row['id'].toString()]);
    for (final row in batch) {
      final amounts = page[row['id'].toString()];
      for (final key in depositFigures.keys) {
        final amount = amounts?[key];
        if (amount == null) throw StateError('Refresh the deposit list.');
        row['deposit_view_$key'] = amount;
      }
    }
  }
}

String? validateDepositAmount(String? input, {required bool requirement}) {
  final value = input?.trim() ?? '';
  final match = _decimal.firstMatch(value);
  if (match == null ||
      match[1] == '-' ||
      match[2]!.replaceAll(',', '').length > 16) {
    return 'Enter an amount with up to two decimal places';
  }
  if (!requirement && !value.contains(RegExp('[1-9]'))) {
    return 'Enter a positive amount';
  }
  return null;
}

class DepositTag extends StatelessWidget {
  const DepositTag(this.label, {super.key, this.color});
  final String label;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color ?? Colors.green.shade900.withAlpha(210),
      borderRadius: BorderRadius.circular(5),
    ),
    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 5),
    child: Text(
      label,
      style: TextStyle(
        color: color == null
            ? Theme.of(context).colorScheme.onSecondary
            : Theme.of(context).colorScheme.onSurface,
        fontSize: 13.5,
      ),
    ),
  );
}

class DepositSummary extends StatelessWidget {
  const DepositSummary(this.view, {super.key, this.action});
  final DepositMap view;
  final String? action;

  @override
  Widget build(BuildContext context) {
    if (action == null) {
      return Wrap(
        spacing: 24,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final e in depositFigures.entries)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DepositTag(e.value.toLowerCase()),
                const SizedBox(width: 8),
                Text(
                  depositMoney(view[e.key]),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
        ],
      );
    }
    final labels = {
      ...depositFigures,
      'requirement': 'Total requirement',
      if (action == 'contra' && view['debt'] != null) 'debt': 'Tenant owes',
      if (view['${action}_limit'] != null)
        '${action}_limit': 'Most you can $action',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final e in labels.entries)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: Text(e.value)),
                  Text(
                    depositMoney(view[e.key]),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class DepositConfirmation extends StatelessWidget {
  const DepositConfirmation({
    super.key,
    required this.tenant,
    required this.action,
    required this.fields,
    required this.preview,
    this.original,
  });
  final String tenant;
  final String action;
  final DepositMap fields;
  final DepositMap preview;
  final Map? original;

  @override
  Widget build(BuildContext context) {
    final amount =
        fields['amount'] ??
        original?['amount'] ??
        original?['requirement_amount'];
    return Text(
      [
        tenant,
        if (amount != null)
          "${depositActions[action]}   ${depositMoney(amount)}",
        if (fields['payment_method'] != null)
          "${depositMethods[fields['payment_method']]}   ${fields['reference_no']}",
        if (fields['entry_timestamp'] != null)
          "Date   ${fields['entry_timestamp']}",
        "Balance   ${depositMoney(preview['before'])} → ${depositMoney(preview['after'])}",
        "Requirement   ${depositMoney(preview['requirement'])}     Shortfall   ${depositMoney(preview['shortfall'])}",
        if (preview['debt_after'] != null)
          "Debt after   ${depositMoney(preview['debt_after'])}",
        if (fields['remark'] != '') fields['remark'],
        if (action == 'contra')
          'Match the credit to invoices in Match Payment after posting.',
      ].join('\n'),
    );
  }
}

class DepositTable extends StatelessWidget {
  const DepositTable({super.key, required this.view, required this.onUndo});
  final DepositMap view;
  final void Function(String, Map) onUndo;

  @override
  Widget build(BuildContext context) {
    // Server rows already carry their balances in ascending (date, id) order.
    final rows = (view['rows'] as List).cast<Map>().reversed;
    return DataTable(
      columns: [
        for (final label in [
          '#',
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
        for (final (index, row) in rows.indexed)
          DataRow(
            cells: [
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (final undo in const {
                            'reverse_id': 'reversal',
                            'cancel_id': 'cancel_contra',
                          }.entries)
                            if (view['can_write'] == true &&
                                view[undo.key]?.toString() ==
                                    row['id'].toString())
                              IconButton(
                                tooltip: depositActions[undo.value],
                                color: Theme.of(context).colorScheme.error,
                                icon: const Icon(Icons.undo),
                                onPressed: () => onUndo(undo.value, row),
                              ),
                        ],
                      ),
                    ),
                    Text('${index + 1}'),
                  ],
                ),
              ),
              DataCell(Text(row['entry_timestamp']?.toString() ?? '')),
              for (final key in [
                'requirement_amount',
                'balance',
                'shortfall',
                'amount',
              ])
                DataCell(
                  Text(depositMoney(row[key], movement: key == 'amount')),
                ),
              DataCell(
                Text(
                  [
                    if (row['entry_type'] == 'reversal') 'Reversal',
                    if ((row['remark'] ?? '').isEmpty)
                      depositActions[row['entry_type']] ?? '',
                    row['remark'],
                    depositMethods[row['payment_method']],
                    row['reference_no'],
                    if (row['reversed'] == true) 'Reversed',
                  ].where((v) => v != null && v != '').join('  '),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
