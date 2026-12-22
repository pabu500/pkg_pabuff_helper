import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const cwMeterReadingRemarks = 'M= Multiplier Factor\n'
    'Reading Time is taken as 00:00hrs, unless otherwise instructed by '
    'building management / landlord.';

pw.Table cwMeterReadingTable({
  required String? unit,
  required pw.TextStyle style,
  required List<List<String>> rows,
}) {
  final headings = [
    'Building',
    'Meter S/N',
    'Unit #',
    'Previous Read',
    'Current Read',
    'M',
    unit == null ? 'Usage' : 'Usage ($unit)',
    r'Amount ($)',
  ];
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
    columnWidths: const {
      0: pw.FixedColumnWidth(135),
      1: pw.FixedColumnWidth(95),
      2: pw.FixedColumnWidth(135),
      3: pw.FixedColumnWidth(85),
      4: pw.FixedColumnWidth(85),
      5: pw.FixedColumnWidth(30),
      6: pw.FixedColumnWidth(80),
      7: pw.FixedColumnWidth(80),
    },
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    children: [
      for (final values in [headings, ...rows])
        pw.TableRow(children: [
          for (final value in values)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: pw.Text(value, style: style, textAlign: pw.TextAlign.left),
            ),
        ]),
    ],
  );
}

/// Returns printable rows from the billed details only, for both drafts and issued bills.
List<List<String>> cwManualMeterRows(Map<String, dynamic> singular) {
  final snapshot = singular['billed_meter_details'];
  if (snapshot == null) return [];
  if (snapshot['version'] != 1) {
    throw const FormatException('Unknown meter snapshot version');
  }
  return [
    for (final section in snapshot['sections'] as List)
      for (final row in section['manual_meter_usage'] as List? ?? const [])
        [
          row['meter_sn']?.toString() ?? '',
          row['meter_location']?.toString() ?? '',
          '${_manualMeterTime(row['from_timestamp'])} to\n'
              '${_manualMeterTime(row['to_timestamp'])}',
          'Manual',
          '', // Previous reading does not apply to manual quantities.
          '', // Current reading does not apply to manual quantities.
          '${row['quantity']} ${row['unit'] ?? ''}'.trim(),
          row['rate']?.toString() ?? '',
          row['amount']?.toString() ?? '',
        ],
  ];
}

String _manualMeterTime(dynamic value) {
  final timestamp = value?.toString().replaceFirst('T', ' ') ?? '';
  return timestamp.replaceFirst(RegExp(r' 00:00(?::00(?:\.0+)?)?$'), '');
}

/// A spanning table: keep it directly in the MultiPage widget list.
pw.Table cwManualMeterTable({
  required pw.TextStyle style,
  required List<List<String>> rows,
}) {
  const headings = [
    'Meter S/N',
    'Location',
    'Usage interval',
    'Source',
    'Previous Read',
    'Current Read',
    'Quantity',
    r'Rate ($)',
    r'Amount ($)',
  ];
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
    columnWidths: const {
      0: pw.FlexColumnWidth(1.3),
      1: pw.FlexColumnWidth(1.5),
      2: pw.FlexColumnWidth(2),
      3: pw.FlexColumnWidth(0.7),
      4: pw.FlexColumnWidth(0.75),
      5: pw.FlexColumnWidth(0.75),
      6: pw.FlexColumnWidth(1),
      7: pw.FlexColumnWidth(0.8),
      8: pw.FlexColumnWidth(0.8),
    },
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    children: [
      for (final (index, values) in [headings, ...rows].indexed)
        pw.TableRow(
          repeat: index == 0,
          children: [
            for (final value in values)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 1,
                ),
                child: pw.Text(value, style: style),
              ),
          ],
        ),
    ],
  );
}

/// Shared between the operator review and the printed meter page.
List<String> cwAmrIntervals(Map singular) {
  final snapshot = singular['billed_meter_details'];
  if (snapshot is! Map || snapshot['historical_amr'] == null) return [];
  final plan = snapshot['historical_amr'];
  if (snapshot['version'] != 1 || plan['version'] != 1) {
    throw const FormatException('Unsupported historical AMR snapshot');
  }
  final unit = snapshot['sections'].first['unit'];
  return [
    for (final s in plan['segments'])
      "AMR  ${s['serial']}  /  ${_manualMeterTime(s['start'])} to "
      "${_manualMeterTime(s['end'])} (exclusive)  /  "
      "${s['share']}%  x  ${s['factor']}  /  ${s['allocated']} $unit"
      "${_actualTimes(s)}",
  ];
}

String _actualTimes(Map s) {
  if (s['start'] == s['first_actual'] && s['end'] == s['last_actual']) {
    return '';
  }
  return "  /  Read at ${_manualMeterTime(s['first_actual'])} and "
      "${_manualMeterTime(s['last_actual'])}";
}

/// A null result allows legacy bills and generated previews to use their live rows.
pw.Widget? cwFrozenMeterSection(
  Map<String, dynamic> singular,
  String type, {
  required pw.IconData icon,
  required pw.TextStyle normal,
  required pw.TextStyle tiny,
}) {
  final snapshot = singular['billed_meter_details'];
  if (snapshot == null) return null;
  if (snapshot['version'] != 1) throw FormatException('Unknown meter snapshot version');
  for (final section in snapshot['sections'] as List) {
    if (section['meter_type'] != type) continue;
    final unit = section['unit'] as String;
    if (section.containsKey('manual_usage')) {
      return pw.Row(children: [
        pw.SizedBox(width: 5),
        pw.Text('Manual Usage $type', style: normal),
        pw.SizedBox(width: 20),
        pw.Text('${section['display_usage']} ($unit)', style: normal),
      ]);
    }
    return pw.Column(children: [
      pw.Row(children: [
        pw.Icon(icon, color: PdfColors.grey, size: 13),
        pw.Text(' ${section['label']}', style: normal),
      ]),
      pw.SizedBox(height: 2),
      for (final line in cwAmrIntervals(singular))
        pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text(line, style: tiny)),
      cwMeterReadingTable(
        unit: unit,
        style: tiny,
        rows: [for (final row in section['rows'] as List) List<String>.from(row as List)],
      ),
    ]);
  }
  return pw.SizedBox();
}
