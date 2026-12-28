import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'invoice_label_cw.dart';
import 'payment_cw.dart';

// Keep the table, disclosure and bill date on one shared left edge.
const cwAccountWidth = 210.0;

pw.Widget cwHeaderRow({required pw.Widget left, required pw.Widget right}) =>
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: left),
        pw.SizedBox(width: 22),
        pw.SizedBox(width: cwAccountWidth, child: right),
      ],
    );

pw.Widget cwInvoiceHeader({
  required pw.Widget logo,
  required pw.Widget biller,
  required pw.Widget payment,
  required pw.Widget payer,
  required String? tradingName,
  required bool showBillingGen2Hint,
  required pw.TextStyle smallStyle,
  required pw.TextStyle normalStyle,
}) => pw.Column(
  children: [
    cwHeaderRow(
      left: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [logo, biller],
      ),
      right: payment,
    ),
    cwHeaderRow(
      left: payer,
      right: cwBillerDisclosure(
        tradingName: tradingName,
        showBillingGen2Hint: showBillingGen2Hint,
        smallStyle: smallStyle,
        normalStyle: normalStyle,
      ),
    ),
  ],
);

pw.Widget cwBillTime({
  required String period,
  required String date,
  required pw.TextStyle style,
}) {
  final bold = style.copyWith(fontWeight: pw.FontWeight.bold);
  pw.Widget field(String label, String value) => pw.Row(
    children: [
      pw.Text(label, style: bold),
      pw.Text(value, style: style),
    ],
  );

  return cwHeaderRow(
    left: field('Billing Period: ', period),
    right: field('Bill Date: ', date),
  );
}

pw.Widget cwTradingName(String name, pw.TextStyle normalStyle) =>
    pw.Text(name, style: normalStyle.copyWith(fontWeight: pw.FontWeight.bold));

pw.Widget cwPayerInfo({
  required String tradingName,
  required List<String> addressLines,
  required String billingContactName,
  required pw.TextStyle normalStyle,
}) {
  final contact = billingContactName.trim();
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      cwTradingName(tradingName, normalStyle),
      for (final line in addressLines)
        if (line.trim().isNotEmpty) pw.Text(line, style: normalStyle),
      if (contact.isNotEmpty) pw.Text('Attn: $contact', style: normalStyle),
    ],
  );
}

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
      style: smallStyle.copyWith(fontWeight: pw.FontWeight.bold),
    ),
    if (tradingName != null && tradingName.trim().isNotEmpty)
      pw.Text(
        tradingName,
        style: normalStyle,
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
