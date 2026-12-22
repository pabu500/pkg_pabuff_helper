import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comm/comm_ex.dart';
import 'meter_button_styles.dart';
import 'wgt_change_meters.dart';

String _action(MeterRow e) {
  String meter(String side) =>
      "${e['${side}_name']} · ${e['${side}_sn'] ?? '—'}";
  if (e['removed'] == null) return 'Added ${meter("added")}';
  if (e['added'] == null) return 'Removed ${meter("removed")}';
  return 'Replaced ${meter("removed")} with ${meter("added")}';
}

class MeterHistory extends StatelessWidget {
  const MeterHistory({super.key, required this.entries, required this.title});
  final List<MeterRow> entries;
  final String title;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Change history · $title'),
    content: SizedBox(
      width: 620,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: entries.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) {
          final e = entries[i];
          final undone = e['undo_id'] != null;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${meterDate(e['effective'])} · ${e['share']}%",
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Text(
                  _action(e),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: undone ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  "Saved by ${e['created_by']} · ${e['created_timestamp']}",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (undone) ...[
                  const SizedBox(height: 8),
                  Text("↳ Undone by ${e['undo_by']} · ${e['undo_at']}"),
                  Text(e['reason'] ?? ''),
                ] else if (e['undoable'] == true)
                  TextButton.icon(
                    style: MeterButtonStyles.text(context),
                    onPressed: () => Navigator.pop(context, e),
                    icon: const Icon(Icons.undo),
                    label: const Text('Undo…'),
                  )
                else
                  Text(e['blocked_reason'] ?? 'Undo unavailable'),
              ],
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        style: MeterButtonStyles.text(context),
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
    ],
  );
}

class UndoMeterChange extends StatefulWidget {
  const UndoMeterChange({
    super.key,
    required this.event,
    required this.title,
    required this.today,
    required this.submit,
  });
  final MeterRow event;
  final String title, today;
  final Future<MeterRow> Function(MeterRow) submit;
  @override
  State<UndoMeterChange> createState() => _UndoState();
}

class _UndoState extends State<UndoMeterChange> {
  final reason = TextEditingController();
  final random = Random.secure();
  String option = 'A';
  String? corrected, error;
  MeterRow? preview, initial;
  MeterRow? retry;
  bool busy = false;
  bool get addition => widget.event['removed'] == null;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  MeterRow _request() => {
    'event_id': widget.event['id'],
    'option': option,
    if (option == 'B') 'change_date': corrected,
  };

  Future<void> _load() async {
    setState(() {
      busy = true;
      error = null;
      preview = null;
    });
    try {
      final data = await widget.submit({..._request(), 'action': 'preview'});
      if (!mounted) return;
      initial = data;
      preview = data;
    } on PagRequestRejected catch (e) {
      error = e.message.replaceFirst(RegExp('^m:'), '');
    } catch (_) {
      error = 'Unable to load the preview. Try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _date() async {
    final first = DateTime.parse(initial!['earliest']);
    final last = DateTime.parse(widget.today);
    final original = DateTime.parse(widget.event['effective']);
    if (first.isAfter(last) || (first == last && first == original)) return;
    final lastChosen = corrected == null ? null : DateTime.parse(corrected!);
    final picked = await showDatePicker(
      builder: MeterButtonStyles.datePicker,
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate:
          lastChosen == null ||
              lastChosen.isBefore(first) ||
              lastChosen.isAfter(last)
          ? (original == first ? last : first)
          : lastChosen,
      selectableDayPredicate: (d) => d != original,
    );
    if (picked == null || !mounted) return;
    option = 'B';
    corrected = DateFormat('yyyy-MM-dd').format(picked);
    await _load();
  }

  Future<void> _save() async {
    final payload =
        retry ??
        {
          ..._request(),
          'action': 'undo',
          'reason': reason.text.trim(),
          'token': preview!['token'],
          'request_key': List.generate(
            4,
            (_) => random.nextInt(1 << 30).toRadixString(16).padLeft(8, '0'),
          ).join(),
        };
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.submit(payload);
      if (mounted) {
        Navigator.pop(
          context,
          MeterChangeResult(
            result['summary'],
            manual: result['manual_from'] != '',
            mode: result['amr_mode'],
          ),
        );
      }
    } on PagRequestRejected catch (e) {
      if (e.message.contains('Commit result is unknown')) {
        retry = payload;
        error = 'Save outcome unknown. Retry to check the same request.';
      } else {
        error = e.message.replaceFirst(RegExp('^m:'), '');
        preview = null;
        retry = null;
      }
    } catch (_) {
      retry = payload;
      error = 'Save outcome unknown. Retry to check the same request.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _choice(String code, String text, {bool available = true}) => ListTile(
    selected: option == code,
    contentPadding: EdgeInsets.zero,
    dense: true,
    leading: Icon(
      option == code ? Icons.radio_button_checked : Icons.radio_button_off,
    ),
    title: Text(text),
    subtitle: switch (code) {
      'A' when initial?['previous'] != '' => Text(
        "Ended ${meterDate(initial!['previous'])} → no active assignment",
      ),
      'B' => Text(
        "Keep ${widget.event['share']}% · earliest ${meterDate(initial!['earliest'])}",
      ),
      'C' => Text(
        "Remove the gap from ${meterDate(initial!['previous'])} to ${meterDate(widget.event['effective'])}",
      ),
      _ => null,
    },
    enabled: available && !busy && retry == null,
    onTap: () async {
      if (code == 'B') {
        await _date();
        return;
      }
      option = code;
      await _load();
    },
  );

  String _billing(MeterRow data) {
    if (data['manual_from'] == '') {
      return 'Eligible for automatic usage under the meter-change rule, subject to reading and tariff checks.';
    }
    final months = (data['manual_periods'] as List)
        .map((start) => DateFormat('MMM yyyy').format(DateTime.parse(start)))
        .toList();
    if (data['amr_mode'] != null) {
      return "${amrGuidance(data['amr_mode'])} Check ${months.join(', ')}.";
    }
    return 'Manual billing for periods starting before ${meterDate(data['manual_from'])}. Monthly periods include ${months.join(", ")}.';
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final theme = Theme.of(context);
    final first = initial?['earliest'];
    final previous = initial?['previous'];
    final label = option == 'C'
        ? 'Undo both changes'
        : option == 'B'
        ? 'Undo and add from ${meterDate(corrected!)}'
        : addition
        ? 'Undo addition'
        : e['added'] == null
        ? 'Undo removal'
        : 'Undo replacement';
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Undo meter change'),
        scrollable: true,
        content: SizedBox(
          width: 570,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.title, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Text("${_action(e)} · ${e['share']}%"),
              Text(
                "Now · ${previous != null && previous != '' ? 'Ended ${meterDate(previous)} → ' : ''}${addition
                    ? 'Added'
                    : e['added'] == null
                    ? 'Removed'
                    : 'Replaced'} ${meterDate(e['effective'])}",
              ),
              if (addition && initial != null) ...[
                _choice('A', 'Undo this addition only'),
                _choice(
                  'B',
                  corrected == null
                      ? 'Undo and add again from another date'
                      : 'Add again from ${meterDate(corrected!)} · 00:00 Singapore',
                  available:
                      first.compareTo(widget.today) < 0 ||
                      (first == widget.today && first != e['effective']),
                ),
                if (initial!['can_restore'] == true)
                  _choice(
                    'C',
                    'Undo both changes and restore continuous service',
                  ),
              ],
              if (busy) const LinearProgressIndicator(),
              if (preview != null) ...[
                const Divider(),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withAlpha(90),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "After · ${preview!['summary']}",
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Billing after this undo',
                  style: theme.textTheme.titleSmall,
                ),
                Text(_billing(preview!)),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: reason,
                maxLength: 255,
                enabled: !busy && retry == null,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Reason for undo',
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null)
                Text(error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: MeterButtonStyles.text(context),
            onPressed: busy
                ? null
                : () => Navigator.pop(
                    context,
                    retry == null ? null : const MeterChangeResult(null),
                  ),
            child: const Text('Cancel'),
          ),
          if (preview == null)
            OutlinedButton(
              style: MeterButtonStyles.outlined(context),
              onPressed: busy ? null : _load,
              child: const Text('Refresh preview'),
            )
          else
            FilledButton(
              style: MeterButtonStyles.primary,
              onPressed: busy || reason.text.trim().isEmpty ? null : _save,
              child: Text(retry == null ? label : 'Retry same request'),
            ),
        ],
      ),
    );
  }
}
