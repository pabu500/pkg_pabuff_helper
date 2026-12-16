import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'invoice_label_cw.dart';
import 'payment_cw.dart';

pw.Widget cwBillerDisclosure({
  required String? tradingName,
  required bool showBillingGen2Hint,
  required pw.TextStyle smallStyle,
  required pw.TextStyle normalStyle,
}) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Text(
      showBillingGen2Hint ? '$cwBillingOnBehalfOf:' : cwBillingOnBehalfOf,
      style: smallStyle,
    ),
    if (tradingName != null && tradingName.trim().isNotEmpty)
      pw.Text(
        tradingName,
        style: normalStyle.copyWith(fontWeight: pw.FontWeight.bold),
      ),
  ],
);

pw.Widget cwFooterTotals({
  required String accountNumber,
  required String invoiceNumber,
  required String total,
  required bool showGiroNote,
  required pw.TextStyle smallStyle,
  required pw.TextStyle normalStyle,
}) {
  final labelStyle = smallStyle.copyWith(fontWeight: pw.FontWeight.bold);
  final valueStyle = normalStyle.copyWith(fontWeight: pw.FontWeight.bold);
  return pw.SizedBox(
    width: 185,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Table(
          columnWidths: const {
            0: pw.FixedColumnWidth(55),
            1: pw.FixedColumnWidth(130),
          },
          border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
          children: [
            for (final (label, value) in [
              ('Account No', accountNumber),
              ('Invoice No', invoiceNumber),
              ('Total Amt.', total),
            ])
              pw.TableRow(
                children: [
                  pw.Text(' $label', style: labelStyle),
                  pw.Text(' $value', style: valueStyle),
                ],
              ),
          ],
        ),
        if (showGiroNote) ...[
          pw.SizedBox(height: 5),
          pw.Text(cwGiroNoteTitle, style: labelStyle),
          pw.Text(cwGiroNoteText, style: smallStyle),
        ],
      ],
    ),
  );
}
