import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';

import '../../../comm/comm_ex.dart';
import '../../../model/acl/mdl_pag_svc_claim.dart';
import '../../../model/mdl_pag_app_config.dart';
import '../../../model/mdl_pag_user.dart';
import '../../wgt_comm_button.dart';

const tenantDateLabels = {
  'requested_turn_on_timestamp': 'Requested Turn On Date',
  'ftf_start_timestamp': 'FTF Start Date',
};

// Validate calendar dates without DateTime.parse's overflow normalization.
// The service interprets these wall-clock values in the project time zone.
String? validateTenantDateEdit(String input) {
  final value = input.trim();
  if (value.isEmpty) return null;
  const error = 'Use YYYY-MM-DD or YYYY-MM-DD HH:mm:ss';
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}([ T]\d{2}:\d{2}:\d{2})?$').hasMatch(value)) {
    return error;
  }
  final full = value.length == 10
      ? '$value 00:00:00'
      : value.replaceFirst('T', ' ');
  final date = DateTime.tryParse('${full}Z');
  if (date == null ||
      date.year < 1 ||
      date.toString().substring(0, 19) != full) {
    return error;
  }
  return null;
}

typedef DateRow = Map<String, dynamic>;
typedef DateRequest = Future<DateRow> Function(DateRow request);

Future<bool> reviewTenantDates(
  BuildContext context,
  MdlPagAppConfig appConfig,
  MdlPagUser user,
  String field,
  List<DateRow> rows, {
  required bool bulk,
}) async {
  final scope = user.selectedScope.toScopeMap();
  final role = user.selectedRole?.id;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => TenantDateReview(
      field: field,
      bulk: bulk,
      inputs: rows,
      request: (payload) async {
        if (role != user.selectedRole?.id ||
            !mapEquals(scope, user.selectedScope.toScopeMap())) {
          throw PagRequestRejected(
            'Scope changed. Close and reload the tenant list.',
          );
        }
        return Map<String, dynamic>.from(
          await ex(
            endpoint: '/ems/tenant/edit_dates',
            appConfig: appConfig,
            user: user,
            structuredErrors: true,
            crudType: 'update',
            opStr: 'review tenant dates',
            queryMap: {'scope': scope, ...payload},
            svcClaim: MdlPagSvcClaim(
              userId: user.id,
              username: user.username,
              roleId: role,
              target: 'ems.tenantManager.tenantList',
              operation: 'update',
            ),
          ),
        );
      },
    ),
  );
  return result == true;
}

class TenantDateReview extends StatefulWidget {
  const TenantDateReview({
    super.key,
    required this.field,
    required this.bulk,
    required this.inputs,
    required this.request,
  });
  final String field;
  final bool bulk;
  final List<DateRow> inputs;
  final DateRequest request;
  @override
  State<TenantDateReview> createState() => _TenantDateReviewState();
}

class _TenantDateReviewState extends State<TenantDateReview> {
  List<DateRow> rows = [];
  bool csvInvalid = false;
  bool busy = true;
  bool overwrite = false;
  String reason = '';
  String? failure;

  @override
  void initState() {
    super.initState();
    _preview();
  }

  DateRow payload(String action, List<DateRow> values) => {
    'field': widget.field,
    'mode': widget.bulk ? 'bulk' : 'single',
    'action': action,
    'rows': values,
  };

  Future<void> _preview() async {
    setState(() {
      busy = true;
      overwrite = false;
      failure = null;
      rows = [];
      reason = '';
    });
    try {
      final invalid = widget.inputs.where((r) => r['error'] != null).toList();
      if (invalid.isNotEmpty) {
        rows = invalid;
        csvInvalid = true;
        return;
      }
      final result = await widget.request(payload('preview', widget.inputs));
      if (!mounted) return;
      rows = List<DateRow>.from(result['rows']);
    } catch (e) {
      failure = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool eligible(DateRow row) => row['error'] == null && row['skip'] == null;
  bool selected(DateRow row) =>
      eligible(row) && (row['overwrite'] != true || overwrite);

  Future<void> _save(List<DateRow> changes) async {
    setState(() => busy = true);
    try {
      final result = await widget.request({
        ...payload('save', changes),
        'confirmed': true,
        'overwrite': overwrite,
        'reason': reason.trim(),
      });
      if (result['saved'] != changes.length) {
        throw PagRequestRejected('Save could not be confirmed. Preview again.');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          failure = e.toString();
        });
      }
    }
  }

  Widget _row(DateRow row) {
    final note = row['error'] ?? row['skip'] ?? row['warning'];
    final account = row['account_number'] ?? '';
    final old = row['old'] ?? '';
    final next = row['value'] ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              account,
              row['status'],
              selected(row) ? 'Will save' : 'Skipped',
            ].where((s) => s != null && s != '').join(' · '),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (row.containsKey('old'))
            Text(
              '${old == '' ? 'Empty' : old} → ${next == '' ? (widget.bulk ? 'No change' : 'Clear date') : next}',
            ),
          if (!row.containsKey('old') && next != '')
            Text('Imported value: $next'),
          if (note != null)
            Text(
              note,
              style: TextStyle(
                color: row['error'] == null
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final changes = rows.where(selected).toList();
    final hasExisting = rows.any((r) => eligible(r) && r['overwrite'] == true);
    final canSave = !busy && changes.isNotEmpty && reason.trim().isNotEmpty;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text('Review ${tenantDateLabels[widget.field]}'),
        scrollable: true,
        content: SizedBox(
          width: 620,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (failure != null)
                Text(failure!, style: TextStyle(color: theme.colorScheme.error))
              else if (rows.isEmpty)
                const Text('Checking tenant dates…')
              else ...[
                if (csvInvalid)
                  const Text(
                    'Correct the following CSV errors and import again. No dates will be saved.',
                  )
                else
                  Text(
                    widget.field == 'requested_turn_on_timestamp'
                        ? 'Singapore time. This date affects the first usage report. Opening readings and bills stay unchanged.'
                        : 'Singapore time. This date does not change assigned tariffs, rates or bills.',
                  ),
                if (hasExisting)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      widget.bulk
                          ? 'Overwrite existing dates'
                          : rows.first['value'] == ''
                          ? 'Clear the existing date'
                          : 'Replace the existing date',
                    ),
                    value: overwrite,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => overwrite = v!),
                  ),
                SizedBox(
                  height: rows.length == 1 ? 130 : 230,
                  child: ListView.separated(
                    primary: false,
                    itemCount: rows.length,
                    separatorBuilder: (_, index) => const Divider(height: 1),
                    itemBuilder: (_, index) => _row(rows[index]),
                  ),
                ),
                if (rows.any(eligible))
                  TextField(
                    enabled: !busy,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Reason for change',
                    ),
                    onChanged: (v) => setState(() => reason = v),
                  ),
                Text(
                  '${changes.length} to save · ${rows.length - changes.length} skipped',
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface,
            ),
            onPressed: busy ? null : () => Navigator.pop(context, false),
            child: Text(!busy && !rows.any(eligible) ? 'Close' : 'Cancel'),
          ),
          if (failure != null)
            WgtCommButton(label: 'Preview again', onPressed: _preview)
          else if (busy || rows.any(eligible))
            WgtCommButton(
              label: widget.bulk
                  ? 'Confirm and save dates'
                  : 'Confirm and save',
              enabled: canSave,
              inComm: busy,
              onPressed: canSave ? () => _save(changes) : null,
            ),
        ],
      ),
    );
  }
}
