import 'package:intl/intl.dart';

String cwBillingPeriod(String from, String to, {String effectiveEnd = ''}) {
  final start = DateTime.parse(from);
  var end = DateTime.parse(to);
  if (effectiveEnd.isNotEmpty) {
    final cutoff = DateTime.parse(effectiveEnd);
    // Only shorten the tariff slot that contains the final read.
    if (cutoff.isAfter(start) && cutoff.isBefore(end)) {
      end = cutoff;
    }
  }
  final format = DateFormat('dd MMM yyyy');
  final inclusiveEnd = end.subtract(const Duration(seconds: 1));
  return '${format.format(start)} - ${format.format(inclusiveEnd)}';
}
