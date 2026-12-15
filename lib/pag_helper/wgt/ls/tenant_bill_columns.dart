import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../def_helper/dh_list.dart';
import '../../def_helper/dh_pag_acl.dart';
import '../../def_helper/dh_pag_item.dart';
import '../../model/list/mdl_list_col_controller.dart';

const tenantBillLinkWidth = 84.0;

Widget tenantBillLink(VoidCallback onTap) => InkWell(
  onTap: onTap,
  child: const Padding(
    padding: EdgeInsets.symmetric(vertical: 4),
    child: Text(
      'view bill',
      style: TextStyle(
        fontSize: 14,
        color: Colors.blue,
        decoration: TextDecoration.underline,
        decorationColor: Colors.blue,
      ),
    ),
  ),
);

bool isTenantBillList(
  PagPortalType? portal,
  PagItemKind kind,
  PagListContextType? context,
) =>
    portal == PagPortalType.pagEmsTp &&
    kind == PagItemKind.bill &&
    context == PagListContextType.infoTp;

// Project the display columns only. The finder and the bill viewer still need
// the full controller and original values (including id and lc_status).
List<MdlListColController> tenantBillColumns(
  List<MdlListColController> columns,
) {
  const order = [
    'detail',
    'audit_label',
    'payment_status',
    'due_status',
    'billed_due_date_timestamp',
    'tenant_account_number',
    'cycle_str',
    'from_timestamp',
    'to_timestamp',
    'billed_payable_amount',
  ];
  final visible = {
    for (final column in columns)
      if (column.showColumn && !column.hidden) column.colKey: column,
  };
  return [for (final key in order) ?visible[key]];
}

final _billDate = DateFormat('yyyy-MM-dd', 'en_US');

String tenantBillText(MdlListColController column, dynamic value) {
  switch (column.colKey) {
    case 'billed_due_date_timestamp':
    case 'from_timestamp':
    case 'to_timestamp':
      // Keep the billing calendar date even when a timestamp has a UTC offset.
      final text = value?.toString().trim() ?? '';
      final date = DateTime.tryParse(text.split(RegExp('[T ]')).first);
      return date == null ? text : _billDate.format(date);
    default:
      return column.formatDisplayValue(value);
  }
}
