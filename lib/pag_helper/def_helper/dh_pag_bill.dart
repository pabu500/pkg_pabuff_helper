import 'package:buff_helper/pag_helper/def_helper/enum_helper.dart';
import 'package:material_ui/material_ui.dart';

enum PagBillGenType {
  manual('Manual', 'manual', 'm', Colors.orangeAccent),
  auto('Auto', 'auto', 'a', Colors.teal),
  initialBalance(
      'Initial Balance', 'initial_balance', 'ini', Colors.lightGreen);

  const PagBillGenType([this.label, this.value, this.tag, this.color]);

  final String? label;
  final String? tag;
  final String? value;
  final Color? color;

  static PagBillGenType byLabel(String label) {
    for (var type in values) {
      if (type.label == label) {
        return type;
      }
    }
    throw Exception('Invalid label: $label');
  }

  static PagBillGenType byValue(String value) {
    for (var type in values) {
      if (type.value == value) {
        return type;
      }
    }
    throw Exception('Invalid value: $value');
  }

  static PagBillGenType byTag(String tag) {
    for (var type in values) {
      if (type.tag == tag) {
        return type;
      }
    }
    throw Exception('Invalid tag: $tag');
  }
}

enum PagBillingLcStatus {
  generated('Generated', 'Gn', 'generated', Colors.teal),
  released('Released', 'Rl', 'released', Colors.orangeAccent),
  mfd('Marked for Delete', 'MFD', 'mfd', Colors.redAccent),
  pv('Pending Verification', 'Pv', 'pv', Colors.blue);

  const PagBillingLcStatus([this.label, this.tag, this.value, this.color]);

  final String? label;
  final String? tag;
  final String? value;
  final Color? color;

  static PagBillingLcStatus byLabel(String label) {
    for (var status in values) {
      if (status.label == label) {
        return status;
      }
    }
    throw Exception('Invalid label: $label');
  }

  static PagBillingLcStatus byValue(String value) {
    for (var status in values) {
      if (status.value == value) {
        return status;
      }
    }
    throw Exception('Invalid value: $value');
  }

  static PagBillingLcStatus byTag(String tag) {
    for (var status in values) {
      if (status.tag?.replaceAll('.', '') == tag) {
        return status;
      }
    }
    throw Exception('Invalid tag: $tag');
  }
}

enum PagBillPaymentStatus {
  paid('Paid', 'paid', 'paid', Colors.teal),
  unPaid('Unpaid', 'unpaid', 'unpaid', Colors.orange),
  pp('Partial Payment', 'pp', 'pp', Colors.orangeAccent),
  unKnown('Unknown', 'unknown', 'unkn', Colors.grey),
  ;

  const PagBillPaymentStatus([this.label, this.value, this.tag, this.color]);

  final String? label;
  final String? tag;
  final String? value;
  final Color? color;

  static PagBillPaymentStatus byLabel(String label) {
    for (var type in values) {
      if (type.label == label) {
        return type;
      }
    }
    throw Exception('Invalid label: $label');
  }

  static PagBillPaymentStatus byValue(String value) {
    for (var type in values) {
      if (type.value == value) {
        return type;
      }
    }
    // throw Exception('Invalid value: $value');
    return PagBillPaymentStatus.unKnown;
  }

  static PagBillPaymentStatus byTag(String tag) {
    for (var type in values) {
      if (type.tag == tag) {
        return type;
      }
    }
    // throw Exception('Invalid tag: $tag');
    return PagBillPaymentStatus.unKnown;
  }
}

enum PagBillDueStatus {
  normal('Normal', 'normal', 'norm', Colors.green),
  overDue('Overdue', 'overdue', 'overdue', Colors.red),
  unKnown('Unknown', 'unknown', 'unkn', Colors.grey),
  ;

  const PagBillDueStatus([this.label, this.value, this.tag, this.color]);

  final String? label;
  final String? tag;
  final String? value;
  final Color? color;

  static PagBillDueStatus byLabel(String label) {
    for (var type in values) {
      if (type.label == label) {
        return type;
      }
    }
    throw Exception('Invalid label: $label');
  }

  static PagBillDueStatus byValue(String value) {
    for (var type in values) {
      if (type.value == value) {
        return type;
      }
    }
    // throw Exception('Invalid value: $value');
    return PagBillDueStatus.unKnown;
  }

  static PagBillDueStatus byTag(String tag) {
    // Accept the previous tag when reading older data.
    if (tag == 'od') return PagBillDueStatus.overDue;
    for (var type in values) {
      if (type.tag == tag) {
        return type;
      }
    }
    // throw Exception('Invalid tag: $tag');
    return PagBillDueStatus.unKnown;
  }
}

String? getGenTypeTagStr(String? statusStr) {
  if ((statusStr ?? '').isEmpty) {
    return null;
  }
  PagBillGenType? status = PagBillGenType.values.byName(statusStr!);
  return genTypeInfo[status]!['tag'];
}

String getGenTypeMessage(String? statusStr) {
  if (statusStr == null) {
    return 'N/A';
  }
  PagBillGenType? status = PagBillGenType.values.byName(statusStr);

  return genTypeInfo[status]!['tooltip'];
}

Color getGenTypeColor(String? statusStr) {
  if (statusStr == null || statusStr.isEmpty) {
    return Colors.transparent;
  }
  PagBillGenType? status = PagBillGenType.values.byName(statusStr);

  return genTypeInfo[status]!['color'];
}

final Map<PagBillGenType, dynamic> genTypeInfo = {
  PagBillGenType.auto: {
    'tag': 'A',
    'color': Colors.teal,
    'tooltip': 'Auto',
  },
  PagBillGenType.manual: {
    'tag': 'M',
    'color': Colors.orangeAccent.withAlpha(210),
    'tooltip': 'Manual',
  },
};

Map<String, dynamic> getGenTypeTag(row, fieldKey) {
  if ((row['gen_type'] ?? '').isEmpty) {
    return {};
  }
  if (row['gen_type'] == '-') {
    return {};
  }
  String valueStr = row['gen_type'].toString().toLowerCase();
  PagBillGenType? status = PagBillGenType.values.byName(valueStr);

  return {
    'tag': getGenTypeTagStr(valueStr),
    'color': getGenTypeColor(status.name),
    'tooltip': getGenTypeMessage(status.name),
  };
}

Map<String, dynamic> getBillingLcStatusTag(row, fieldKey) {
  if ((row['lc_status'] ?? '').isEmpty) {
    return {};
  }
  if (row['lc_status'] == '-') {
    return {};
  }
  String valueStr = row['lc_status'].toString().toLowerCase();
  PagBillingLcStatus? status = PagBillingLcStatus.values.byName(valueStr);

  return {
    'tag': getBillingLcStatusTagStr(valueStr),
    'color': getBillingLcStatusColor(status.name),
    'tooltip': getBillingLcStatusMessage(status.name),
  };
}

String? getBillingLcStatusTagStr(String? statusStr) {
  if ((statusStr ?? '').isEmpty) {
    return null;
  }
  PagBillingLcStatus? status = PagBillingLcStatus.values.byName(statusStr!);
  return status.tag;
}

String getBillingLcStatusMessage(String? statusStr) {
  if (statusStr == null) {
    return 'N/A';
  }
  PagBillingLcStatus? status = PagBillingLcStatus.values.byName(statusStr);

  return status.label!;
}

Color getBillingLcStatusColor(String? statusStr) {
  if (statusStr == null || statusStr.isEmpty) {
    return Colors.transparent;
  }
  PagBillingLcStatus? status = PagBillingLcStatus.values.byName(statusStr);

  return status.color!;
}

PagBillingLcStatus? getBillingLcStatusFromTagStr(String? tagStr) {
  if ((tagStr ?? '').isEmpty) {
    return PagBillingLcStatus.generated;
  }
  for (var status in PagBillingLcStatus.values) {
    if (status.tag == tagStr) {
      return status;
    }
  }
  return null;
}

Widget getBillLcStatusTagWidget(
  BuildContext ctx,
  PagBillingLcStatus status, {
  TextStyle? style,
}) {
  Color bgColor = status.color!;
  return Container(
    decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: Theme.of(ctx).hintColor,
        )),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    child: Text(
      status.tag!,
      style: style ??
          const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
          ),
    ),
  );
}

String? validateBillGenType(dynamic value) {
  if (value == null || value.toString().isEmpty) {
    return 'Gen Type is required';
  }
  final validTypes = ['manual', 'auto', 'initial_balance'];
  if (!validTypes.contains(value.toString().toLowerCase())) {
    return 'Invalid Gen Type';
  }
  return null;
}

String? validateBillGenTypeNotRequired(dynamic value) {
  if (value == null || value.toString().isEmpty) {
    return null;
  }
  final validTypes = ['manual', 'auto', 'initial_balance'];
  if (!validTypes.contains(value.toString().toLowerCase())) {
    return 'Invalid Gen Type';
  }
  return null;
}

enum BillingReminderType {
  firstAndSecond('First and Second', 'fs', 'fs', Colors.orangeAccent),
  firstOnly('First Only', 'fo', 'fo', Colors.teal),
  none('None', 'none', 'none', Colors.grey);

  const BillingReminderType(this.label, this.value, this.tag, this.color);

  final String label;
  final String value;
  final String tag;
  final Color color;

  static BillingReminderType byLabel(String? label) =>
      enumByLabel(label, values, (e) => (e).label) ?? firstAndSecond;

  static BillingReminderType byValue(String? value) =>
      enumByValue(value, values, (e) => (e).value) ?? firstAndSecond;

  static BillingReminderType byTag(String? tag) =>
      enumByTag(tag, values, (e) => (e).tag) ?? firstAndSecond;
}
