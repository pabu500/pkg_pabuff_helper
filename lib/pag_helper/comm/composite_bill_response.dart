import 'dart:convert';

/// Older ORE releases pass through the JSON text from the database gateway.
/// Decode each slot once, before the preview, print and download paths diverge.
Map<String, dynamic> decodeCompositeBill(Map<String, dynamic> bill) {
  final slots = bill['singular_billing_rec_list'];
  if (slots == null) return bill;
  for (final slot in slots as List) {
    Object? details = slot['billed_meter_details'];
    if (details == null) continue; // Legacy bill without saved readings.
    if (details is String) {
      try {
        details = jsonDecode(details);
      } on FormatException {
        // Do not display the response body in the bill error dialog.
        throw const FormatException('Invalid meter snapshot');
      }
    }
    // A slot cannot select between multiple snapshots.
    if (details is List && details.length == 1) details = details.single;
    if (details is! Map || details['sections'] is! List) {
      throw const FormatException('Invalid meter snapshot');
    }
    if (details['version'] != 1) {
      throw const FormatException('Unknown meter snapshot version');
    }
    slot['billed_meter_details'] = details;
  }
  return bill;
}
