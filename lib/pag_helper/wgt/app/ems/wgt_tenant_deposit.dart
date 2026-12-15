import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pagrid_helper/batch_op_helper/wgt_confirm_box.dart';
import 'package:buff_helper/xt_ui/wdgt/datetime/wgt_date_picker.dart';

import '../../../comm/comm_ex.dart';
import '../../../model/acl/mdl_pag_svc_claim.dart';
import '../../../model/mdl_pag_app_config.dart';
import '../../../model/mdl_pag_user.dart';
import '../../wgt_comm_button.dart';

import 'package:buff_helper/xt_ui/wdgt/info/get_error_text_prompt.dart';

import '../../../def_helper/dh_pag_tenant.dart' show PagTenantLcStatus;
import 'deposit_table.dart';

Future<DepositMap> depositRequest(
  MdlPagAppConfig config,
  MdlPagUser user,
  String action,
  DepositMap data,
) async {
  final read = const {'status', 'get_soa', 'get_balances'}.contains(action);
  final result = await ex(
    endpoint: '/ems/fin/deposit/$action',
    crudType: read ? 'read' : 'update',
    opStr: 'Deposit $action',
    appConfig: config,
    authenticated: true,
    user: user,
    queryMap: {...data, 'scope': user.selectedScope.toScopeMap()},
    svcClaim: MdlPagSvcClaim(
      username: user.username,
      roleId: user.selectedRole?.id,
      roleName: user.selectedRole?.name,
      roleLabel: user.selectedRole?.label,
      userId: user.id,
      scope: '',
      target: '',
      operation: read ? 'read' : 'create',
    ),
  );
  return DepositMap.from(result);
}

Future<bool> depositsEnabled(MdlPagAppConfig config, MdlPagUser user) async {
  if (user.selectedScope.projectProfile?.name != 'cw_p2') return false;
  try {
    return (await depositRequest(config, user, 'status', {}))['enabled'] ==
        true;
  } catch (_) {
    return false;
  }
}

class WgtTenantDeposit extends StatefulWidget {
  const WgtTenantDeposit({
    super.key,
    required this.appConfig,
    required this.loggedInUser,
    required this.tenantInfo,
  });
  final MdlPagAppConfig appConfig;
  final MdlPagUser loggedInUser;
  final DepositMap tenantInfo;
  @override
  State<WgtTenantDeposit> createState() => _Statement();
}

class _Statement extends State<WgtTenantDeposit> {
  static const _entryShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(5)),
  );

  DepositMap? data;
  String? error;
  bool busy = false;

  Future<DepositMap> request(String action, DepositMap fields) =>
      depositRequest(widget.appConfig, widget.loggedInUser, action, {
        'tenant_id': widget.tenantInfo['id'],
        ...fields,
      });
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() {
      busy = true;
      error = null;
      data = null;
    });
    try {
      data = await request('get_soa', {});
    } catch (e) {
      error = e.toString();
    }
    if (mounted) {
      setState(() {
        busy = false;
      });
    }
  }

  Future<void> open(String action, [Map? row]) async {
    final form = _Entry(
      tenant: widget.tenantInfo['label']?.toString() ?? '',
      action: action,
      row: row,
      view: data!,
      request: request,
      user: widget.loggedInUser,
    );
    final saved = row == null
        ? await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (_) => Dialog(shape: _entryShape, child: form),
          )
        : await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            isDismissible: false,
            enableDrag: false,
            shape: _entryShape,
            clipBehavior: Clip.antiAlias,
            builder: (_) => form,
          );
    if (mounted && saved == true) await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final view = data;
    final account =
        widget.tenantInfo['account_number']?.toString().trim() ?? '';
    final name = widget.tenantInfo['name'] ?? '';
    final label = widget.tenantInfo['label'] ?? '';
    final status = PagTenantLcStatus.byValue(view?['lc_status']);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 96),
                child: Text(
                  'Deposit Statement of Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: busy ? null : refresh,
                    tooltip: 'Refresh',
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                account.isEmpty
                    ? 'Tenant: $name ($label)'
                    : 'Tenant: $account ($name, $label)',
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (view != null)
                Tooltip(
                  message: status.label,
                  child: DepositTag(
                    status.tag,
                    color: status.color.withAlpha(160),
                  ),
                ),
            ],
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            getErrorTextPrompt(
              context: context,
              errorText: depositReason(error!),
            ),
          if (view != null) ...[
            const SizedBox(height: 16),
            DepositSummary(view),
            const SizedBox(height: 16),
            if (view['can_write'] == true) ...[
              Wrap(
                spacing: 12,
                children: [
                  for (final a in ['topup', 'requirement', 'contra', 'refund'])
                    WgtCommButton(
                      label: depositActions[a]!,
                      enabled: (view['${a}_reason'] ?? '') == '',
                      onPressed: () => open(a),
                    ),
                ],
              ),
              for (final a in ['contra', 'refund'])
                if ((view['${a}_reason'] ?? '') != '')
                  Text(
                    "${depositActions[a]}   ${depositReason(view['${a}_reason'])}",
                  ),
              if (view['earliest_contra'] != null)
                Text("Earliest contra date   ${view['earliest_contra']}"),
              if (view['cancel_reason'] != null)
                Text(depositCancellationMessage(view['cancel_reason'])),
            ],
            Expanded(
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DepositTable(view: view, onUndo: open),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Entry extends StatefulWidget {
  const _Entry({
    required this.action,
    required this.row,
    required this.tenant,
    required this.view,
    required this.request,
    required this.user,
  });
  final String action;
  final Map? row;
  final String tenant;
  final DepositMap view;
  final Future<DepositMap> Function(String, DepositMap) request;
  final MdlPagUser user;
  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  final form = GlobalKey<FormState>();
  final amountController = TextEditingController();
  String get amount => amountController.text.trim().replaceAll(',', '');
  String remark = '', reference = '', method = depositMethods.keys.first;
  DateTime? date;
  bool busy = false;
  String? error;
  DepositMap? pending;
  String get action => widget.action;
  String get label => depositActions[action]!;
  bool get receipt => action == 'topup' || action == 'refund';
  DateTime get today => DateTime.parse(widget.view['today']);
  @override
  void initState() {
    super.initState();
    date = today;
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  void formatAmount() {
    final value = amountController.text.trim();
    if (validateDepositAmount(value, requirement: action == 'requirement') ==
        null) {
      amountController.text = depositMoney(value);
    }
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> post() async {
    if (busy || !form.currentState!.validate()) return;
    formatAmount();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (pending == null) {
        final fields = <String, dynamic>{
          'entry_type': action,
          'remark': remark.trim(),
          'expected_id': widget.view['last_id'],
          if (widget.row != null)
            'reverses_id': widget.row!['id'].toString()
          else ...{
            'amount': amount,
            'entry_timestamp': date!.toIso8601String().split('T').first,
          },
          if (receipt) ...{
            'payment_method': method,
            'reference_no': reference.trim(),
          },
          if (action == 'contra' || action == 'cancel_contra')
            for (final key in ['expected_top_soa_id', 'expected_max_soa_id'])
              key: widget.view[key],
        };
        final preview = await widget.request('preview', fields);
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => WgtConfirmBox(
            title: action == 'cancel_contra'
                ? 'Confirm contra cancellation'
                : 'Confirm $label',
            opName: action == 'cancel_contra' ? 'contra cancellation' : action,
            itemCount: 1,
            onConfirm: () {},
            confirmResult: true,
            footerWidget: DepositConfirmation(
              tenant: widget.tenant,
              action: action,
              fields: fields,
              preview: preview,
              original: widget.row,
            ),
          ),
        );
        if (!mounted || confirmed != true) return;
        pending = {
          ...fields,
          'expected_id': preview['expected_id'],
          'op_id': _uuid(),
        };
      }
      await widget.request(
        action == 'cancel_contra' ? action : 'commit',
        pending!,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final enabled = !busy && pending == null;
    return PopScope(
      canPop: !busy,
      child: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action == 'requirement' || widget.row != null
                      ? label
                      : 'Deposit $label',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (action == 'topup')
                  const Text('Record a deposit paid by the tenant.'),
                if (action == 'requirement')
                  const Text(
                    'Change the total required without moving any money.',
                  ),
                if (action == 'contra')
                  const Text('Use the deposit to settle what the tenant owes.'),
                if (action == 'refund')
                  const Text(
                    'Record money already returned. No transfer will be sent.',
                  ),
                if (widget.row?['entry_type'] == 'refund')
                  const Text('Reverse only a mistake or money received back.'),
                if (widget.row != null)
                  Text(
                    "${widget.row!['entry_timestamp']}   ${widget.row!['entry_type']}   ${depositMoney(widget.row!['amount'] ?? widget.row!['requirement_amount'])}",
                  ),
                if (widget.row == null) ...[
                  const SizedBox(height: 12),
                  DepositSummary(view, action: action),
                  const SizedBox(height: 12),
                  Focus(
                    onFocusChange: (focused) {
                      if (!focused) formatAmount();
                    },
                    child: TextFormField(
                      controller: amountController,
                      enabled: enabled,
                      decoration: InputDecoration(
                        labelText: action == 'requirement'
                            ? 'New total requirement (SGD)'
                            : 'Amount (SGD)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) => validateDepositAmount(
                        v,
                        requirement: action == 'requirement',
                      ),
                    ),
                  ),
                  FormField<DateTime>(
                    initialValue: date,
                    validator: (v) => v == null ? 'Select a date' : null,
                    builder: (field) => Column(
                      children: [
                        WgtDatePicker(
                          timeZone: widget.user.selectedScope
                              .getProjectTimezone(),
                          label: action == 'contra'
                              ? 'Value date'
                              : 'Entry date',
                          defaultFirstDate: DateTime.parse(
                            view[action == 'contra'
                                ? 'earliest_contra'
                                : 'last_date'],
                          ),
                          defaultLastDate: today,
                          initialDate: date,
                          enabled: enabled,
                          onDateChanged: (v) {
                            date = v;
                            field.didChange(v);
                          },
                          onDateCleared: () {
                            date = null;
                            field.didChange(null);
                          },
                        ),
                        if (action == 'contra')
                          Text(
                            "Earliest date allowed  ${view['earliest_contra']}",
                          ),
                        if (field.hasError)
                          getErrorTextPrompt(
                            context: context,
                            errorText: field.errorText!,
                          ),
                      ],
                    ),
                  ),
                ],
                if (receipt) ...[
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Payment method',
                    ),
                    items: [
                      for (final e in depositMethods.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: enabled ? (v) => method = v! : null,
                  ),
                  TextFormField(
                    enabled: enabled,
                    decoration: const InputDecoration(
                      labelText: 'Reference no.',
                    ),
                    maxLength: 255,
                    onChanged: (v) => reference = v,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter a reference' : null,
                  ),
                ],
                TextFormField(
                  enabled: enabled,
                  decoration: InputDecoration(
                    labelText: widget.row == null ? 'Remark' : 'Reason',
                  ),
                  maxLength: 255,
                  onChanged: (v) => remark = v,
                  validator: (v) =>
                      widget.row != null && (v ?? '').trim().isEmpty
                      ? 'Enter a reason'
                      : null,
                ),
                if (error != null)
                  getErrorTextPrompt(
                    context: context,
                    errorText: depositReason(error!),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => Navigator.pop(context, pending != null),
                      child: const Text('Close'),
                    ),
                    WgtCommButton(
                      label: pending == null ? 'Review' : 'Retry',
                      enabled: !busy,
                      inComm: busy,
                      onPressed: post,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
