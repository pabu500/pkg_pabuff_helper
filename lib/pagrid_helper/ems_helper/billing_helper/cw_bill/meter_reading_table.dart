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
      cwMeterReadingTable(
        unit: unit,
        style: tiny,
        rows: [for (final row in section['rows'] as List) List<String>.from(row as List)],
      ),
    ]);
  }
  return pw.SizedBox();
}
