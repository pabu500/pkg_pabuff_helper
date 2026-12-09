import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// The caller mounts this only for a controller row in the SP PDM project.
class PdmCertificates extends StatefulWidget {
  const PdmCertificates({
    super.key,
    required this.controllerId,
    required this.bearer,
    required this.editable,
  });
  final int controllerId;
  final String bearer;
  final bool editable;

  @override
  State<PdmCertificates> createState() => _PdmCertificatesState();
}

class _PdmCertificatesState extends State<PdmCertificates> {
  Map<String, dynamic>? status;
  String? error, outcome;
  bool busy = false, writable = false;

  Future<Map<String, dynamic>> request(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (body != null && (!widget.editable || !writable)) {
      throw const _Failure('Access denied. Refresh certificate permissions.');
    }
    final uri = Uri.base
        .resolve('/pdm-cert-api/$path')
        .replace(
          queryParameters: body == null
              ? {'controller_id': widget.controllerId.toString()}
              : null,
        );
    final headers = {
      'Authorization': 'Bearer ${widget.bearer}',
      'Content-Type': 'application/json',
    };
    final response = body == null
        ? await http.get(uri, headers: headers)
        : await http.post(uri, headers: headers, body: jsonEncode(body));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode >= 400 && response.statusCode < 500) {
        final message = _operatorError(response);
        if (message != null) throw _Failure(message);
      }
      throw _Failure(switch (response.statusCode) {
        400 => 'Invalid certificate request. Check the controller and selected reason.',
        401 ||
        403 => 'Access denied. Check your sign-in and certificate permissions.',
        404 => 'Controller, certificate or open token no longer exists. Refresh status.',
        409 => 'Controller state changed or is ineligible. Refresh status and check the gateway and open token.',
        _ => 'Certificate service unavailable. Refresh status before retrying.',
      });
    }
    final data = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (body == null && mounted) {
      writable = response.headers['x-pdm-cert-write'] == 'true';
    }
    return data;
  }

  String? _operatorError(http.Response response) {
    if (response.bodyBytes.isEmpty || response.bodyBytes.length > 1024) {
      return null;
    }
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) return null;
      return switch (data['error']) {
        'controller ineligible' =>
          'Check that the controller is in service and has a gateway ID.',
        'cancel the open token first' =>
          'Cancel the open token before issuing another.',
        'token kind does not match active certificate state' => 'The active certificate changed. Refresh status before issuing a token.',
        'controller not found' =>
          'The controller could not be found. Check the selected row.',
        'open token not found' =>
          'There is no open token to cancel. Refresh status.',
        'certificate not found' =>
          'The selected certificate could not be found. Refresh history.',
        'certificate already revoked' =>
          'This certificate was already revoked. Refresh history.',
        'invalid request' => 'The service rejected the request. Check the controller and action details.',
        'access denied' =>
          'Access denied. Check your sign-in and certificate permissions.',
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  Future<void> refresh() async {
    final next = await request('status');
    if (mounted) setState(() => status = next);
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is _Failure ? e.message : 'Could not complete the request. Refresh status before retrying.';
          writable = false;
          status = null;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> issue(String kind) async {
    final reply = await request('token', {
      'controller_id': widget.controllerId,
      'kind': kind,
    });
    if (!mounted) return;
    final value = reply.remove('token') as String;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        title: const Text('Copy the enrollment token now'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This value is shown once. Give it directly to the installer.',
            ),
            SelectableText(value),
            Text('Expires ${reply['expires_at']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: value)),
            child: const Text('Copy token'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> cancel() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Cancel the open token?'),
        content: const Text('The installer will need a newly issued token.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Keep token'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Confirm cancellation'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await request('token/cancel', {'controller_id': widget.controllerId});
    if (mounted) await refresh();
  }

  Future<void> revoke(int certId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (d) {
        String? selected;
        return StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: const Text('Revoke controller certificates?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'This revokes all active and superseded certificates of this controller (ID ${widget.controllerId}).',
                ),
                DropdownButton<String>(
                  value: selected,
                  hint: const Text('Select a reason'),
                  items:
                      ['key_compromise', 'cessation_of_operation', 'replaced']
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                  onChanged: (v) => update(() => selected = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d),
                child: const Text('Back'),
              ),
              TextButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.pop(d, selected),
                child: const Text('Confirm revocation'),
              ),
            ],
          ),
        );
      },
    );
    if (reason == null || !mounted) return;
    final result = await request('revoke', {
      'cert_id': certId,
      'reason': reason,
    });
    final kicks = result['kick_results'] as List;
    final details = <String>[
      'Certificates revoked: ${result['certificates_revoked']}',
      'CRL: ${result['crl_status']}',
    ];
    bool followUp = result['crl_status'] != 'updated' || kicks.isEmpty;
    for (final kick in kicks) {
      final failed = (kick['failed_clients'] as List).join(', ');
      details.add(
        "${kick['instance']}: ${kick['status']}${failed.isEmpty ? '' : ' ($failed)'}",
      );
      followUp |= kick['status'] != 'ok' || failed.isNotEmpty;
    }
    if (followUp) {
      details.add(
        'Administrator follow-up required. Verify CRL publication and broker sessions.',
      );
    }
    if (!mounted) return;
    setState(() => outcome = details.join('\n'));
    await refresh();
  }

  Widget certificate(Map cert) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText('Serial: ${cert['serial_hex']}'),
        Text(
          'State: ${cert['state']}${cert['revoke_reason'] == null ? '' : ' (${cert['revoke_reason']})'}',
        ),
        Text("Valid from ${cert['not_before']} until ${cert['not_after']}"),
        Text("Renew after: ${cert['renew_after'] ?? '—'}"),
        Text("Last check-in: ${cert['last_checkin_timestamp'] ?? '—'}"),
        SelectableText("Release: ${cert['last_release_revision'] ?? '—'}"),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = status?['active'] as Map?;
    final history = status?['history'] as List? ?? [];
    final open = status?['open_token'] as Map?;
    final expiry = DateTime.tryParse(active?['not_after']?.toString() ?? '');
    final now = DateTime.now().toUtc();
    final kind = active == null ? 'enroll' : 'reenroll';
    final canChange = !busy && widget.editable && writable;
    final revocable =
        active ??
        history
            .whereType<Map>()
            .where((c) => c['state'] == 'superseded')
            .firstOrNull;
    return ExpansionTile(
      title: const Text('Certificates'),
      onExpansionChanged: (expanded) {
        if (expanded && status == null) run(refresh);
      },
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (busy) const Text('Certificate operation in progress…'),
              if (error != null) Text(error!),
              if (outcome != null) SelectableText(outcome!),
              TextButton(
                onPressed: busy ? null : () => run(refresh),
                child: const Text('Refresh status'),
              ),
              if (status != null) ...[
                if (active == null)
                  const Text('No active certificate')
                else
                  certificate(active),
                if (expiry != null &&
                    expiry.isBefore(now.add(const Duration(days: 14))))
                  Chip(
                    label: Text(
                      expiry.isAfter(now)
                          ? 'Expires in fewer than 14 days'
                          : 'Expired',
                    ),
                  ),
                if (open != null) ...[
                  Text(
                    "Open ${open['kind']} token · expires ${open['expires_at']}",
                  ),
                  Text(
                    "Attempts: ${open['attempts']} · issued by ${open['issued_by']}",
                  ),
                  TextButton(
                    onPressed: canChange ? () => run(cancel) : null,
                    child: const Text('Cancel token'),
                  ),
                ] else
                  TextButton(
                    onPressed: canChange ? () => run(() => issue(kind)) : null,
                    child: Text('Issue $kind token'),
                  ),
                if (revocable != null)
                  TextButton(
                    onPressed: canChange
                        ? () => run(() => revoke(revocable['cert_id'] as int))
                        : null,
                    child: const Text('Revoke certificates'),
                  ),
                if (history.isNotEmpty)
                  ExpansionTile(
                    title: const Text('Certificate history'),
                    children: [
                      for (final cert in history)
                        ListTile(title: certificate(cert as Map)),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Failure implements Exception {
  const _Failure(this.message);
  final String message;
}
