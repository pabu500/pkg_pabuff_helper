import 'dart:convert';
import 'dart:math' as math;

class BillCreditAdjustment {
  const BillCreditAdjustment({required this.amount, required this.remark});

  final double amount;
  final String remark;

  String get label => 'Credit Adjustment - $remark';
}

/// The bill's frozen non-cash credits, independent of SOA matching.
class BillCreditAdjustments {
  const BillCreditAdjustments({this.amount = 0, this.lines = const []});

  factory BillCreditAdjustments.fromBill(Map<String, dynamic> bill) {
    final amount = _amount(bill['billed_credit_adj_amount']);
    dynamic snapshot = bill['billed_credit_adj_info'];
    if (snapshot is String) {
      try {
        snapshot = jsonDecode(snapshot);
      } on FormatException {
        snapshot = null;
      }
    }
    final lines = <BillCreditAdjustment>[];
    if (snapshot is List) {
      for (final row in snapshot.whereType<Map>()) {
        final amount = _amount(row['amount']);
        if (amount != null && amount > 0) {
          lines.add(
            BillCreditAdjustment(
              amount: amount,
              remark: row['remark']?.toString() ?? '',
            ),
          );
        }
      }
    }
    return BillCreditAdjustments(
      amount: amount != null && amount > 0 ? amount : 0,
      lines: List.unmodifiable(lines),
    );
  }

  final double amount;
  final List<BillCreditAdjustment> lines;

  bool get hasAdjustments => amount > 0 || lines.isNotEmpty;

  double netOfCredits(double grossAmount) => grossAmount - amount;

  static double? amountToPay(double? signedPayable) =>
      signedPayable == null ? null : math.max(0.0, signedPayable);

  static double creditCarriedForward(double? signedPayable) =>
      math.max(0.0, -(signedPayable ?? 0.0));

  static double? _amount(Object? value) {
    final result = double.tryParse(value?.toString() ?? '');
    return result != null && result.isFinite ? result : null;
  }
}
