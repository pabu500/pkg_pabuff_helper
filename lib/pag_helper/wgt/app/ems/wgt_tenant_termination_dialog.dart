import 'deposit_table.dart' show depositMoney;
import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pagrid_helper/batch_op_helper/wgt_confirm_box.dart';

class WgtTenantTerminationDialog extends StatefulWidget {
  const WgtTenantTerminationDialog({
    super.key,
    required this.tenantName,
    required this.info,
  });
  final String tenantName;
  final Map<String, dynamic> info;
  @override
  State<WgtTenantTerminationDialog> createState() => _TerminationDialogState();
}

class _TerminationDialogState extends State<WgtTenantTerminationDialog> {
  bool _returned = false;
  String _remark = '';
  @override
  Widget build(BuildContext context) {
    final manual = widget.info['requires_deposit_confirmation'] != false;
    final bill = widget.info['final_bill'] as Map? ?? {};
    final phrase = 'terminate ${widget.tenantName}';
    return WgtConfirmBox(
      title: 'Termination Confirmation',
      opName: 'terminate_tenant',
      itemCount: 1,
      keyInConfirmStrList: [phrase],
      confirmEnabled: manual ? _returned : widget.info['deposit_settled'] == true,
      confirmResult: {
        if (manual) 'deposit_return_confirmed': 'true',
        'deposit_return_remark': _remark,
      },
      onConfirm: () {},
      footerWidget: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Final bill: ${bill['label'] ?? ''}'),
            Text('Released: ${bill['released_timestamp'] ?? ''}'),
            Text(
              'Unpaid bills: ${(widget.info['unpaid_bills'] as List? ?? []).length}',
            ),
            Text('SOA balance: ${manual ? widget.info['soa_balance'] ?? '' : depositMoney(widget.info['soa_balance'])}'),
            Text(
              manual ? 'Deposit amount: ${widget.info['deposit_amount'] ?? 'not recorded'}' : 'Deposit requirement: ${depositMoney(widget.info['deposit_amount'])}',
            ),
            if (!manual)
              Text("Deposit settled   Balance ${depositMoney(widget.info['deposit_balance'])}")
            else
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _returned,
              onChanged: (v) => setState(() => _returned = v ?? false),
              title: const Text(
                'Deposit returned to tenant (checked manually)',
              ),
            ),
            TextField(
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Remark (optional)'),
              onChanged: (v) => setState(() => _remark = v),
            ),
          ],
        ),
      ),
    );
  }
}
