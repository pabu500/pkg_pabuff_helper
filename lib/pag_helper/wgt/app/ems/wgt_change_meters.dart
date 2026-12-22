import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comm/comm_ex.dart';
import 'meter_button_styles.dart';

typedef MeterRow = Map<String, dynamic>;

String meterDate(String iso) =>
    DateFormat('dd MMM yyyy').format(DateTime.parse(iso));
String _share(Object? value) =>
    NumberFormat('0.###', 'en').format(num.parse('$value'));
String _label(MeterRow m) => "${m['item_name']} · ${m['meter_sn'] ?? '-'}";
bool matchesMeterSerial(MeterRow m, String term) =>
    (m['meter_sn'] ?? '').toString().toLowerCase().contains(term);

enum _Mode {
  remove('Remove', 'Save removal'),
  add('Add', 'Save addition'),
  replace('Replace', 'Save replacement');

  const _Mode(this.label, this.save);
  final String label;
  final String save;
}

String amrGuidance(String mode) => mode == 'split'
    ? 'Try automatic billing. If change readings are missing, use manual meter billing for the whole bill.'
    : 'Try automatic billing for earlier periods. Use manual meter billing if a change falls inside the period.';

// Cancel returns null. An uncertain result always requires a fresh primary read.
class MeterChangeResult {
  const MeterChangeResult(this.summary, {this.manual = true, this.mode});
  final String? mode;
  final bool manual;
  final String? summary;
}

class WgtChangeMeters extends StatefulWidget {
  const WgtChangeMeters({
    super.key,
    required this.groupName,
    required this.info,
    required this.candidates,
    required this.submit,
  });

  final String groupName;
  final MeterRow info;
  final List<MeterRow> candidates;
  final Future<MeterRow> Function(MeterRow) submit;

  @override
  State<WgtChangeMeters> createState() => _WgtChangeMetersState();
}

class _WgtChangeMetersState extends State<WgtChangeMeters> {
  late final _active = List<MeterRow>.from(widget.info['active']);
  late final _today = DateTime.parse(widget.info['today']);
  late final _first = DateTime.tryParse('${widget.info['next_bill_start']}');
  late DateTime _date = _today;
  late _Mode _mode = _active.isEmpty ? _Mode.add : _Mode.replace;
  late MeterRow? _old = _active.length == 1 ? _active.single : null;
  MeterRow? _new;
  String? _pickerHint;
  final _percent = TextEditingController(text: '100');
  bool _busy = false;
  String? _error;
  bool get _removing => _mode != _Mode.add;
  bool get _adding => _mode != _Mode.remove;
  String get _iso => DateFormat('yyyy-MM-dd').format(_date);
  String? get _block {
    if (widget.info['pending'] == true) {
      return 'Release or mark the generated or pending verification bill MFD before changing meters';
    }
    if (_first == null) return 'The tenant has no billing boundary';
    if (_first.isAfter(_today)) return 'The next bill start is after today.';
    return null;
  }

  bool get _validShare {
    final text = _percent.text.trim();
    final value = num.tryParse(text);
    return RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) &&
        value != null &&
        value > 0 &&
        value <= 100;
  }

  bool get _ready =>
      !_busy &&
      _block == null &&
      (!_removing || _old != null) &&
      (!_adding || _new != null) &&
      (_mode != _Mode.add || _validShare);

  @override
  void dispose() {
    _percent.dispose();
    super.dispose();
  }

  void _edit(VoidCallback change) => setState(() {
    change();
    _error = null;
  });

  void _selectMode(_Mode mode) {
    if (mode == _mode) return;
    _edit(() {
      _mode = mode;
      _new = null;
      _pickerHint = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      builder: MeterButtonStyles.datePicker,
      context: context,
      initialDate: _date,
      firstDate: _first!,
      lastDate: _today,
      currentDate: _today,
    );
    if (mounted && picked != null) _edit(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_ready) return;
    _edit(() => _busy = true);
    try {
      final result = await widget.submit({
        'change_date': _iso,
        if (_removing) 'remove_meter_id': _old!['item_id'],
        if (_adding) 'add_meter_id': _new!['item_id'],
        if (_mode == _Mode.add) 'percentage': _percent.text.trim(),
      });
      final summary = [
        '${widget.groupName} changed on ${meterDate(result['change_date'])}',
        if (_removing) "${_old!['item_name']} removed",
        if (_adding)
          "${_new!['item_name']} added at ${_share(result['percentage'])}%",
      ].join(' · ');
      if (mounted) Navigator.pop(context, MeterChangeResult(summary, mode: widget.info['amr_mode']));
    } on PagRequestRejected catch (e) {
      if (mounted && e.message.contains('Commit result is unknown')) {
        Navigator.pop(context, const MeterChangeResult(null));
        return;
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message.replaceFirst(RegExp(r'^m:'), '');
        });
      }
    } catch (_) {
      if (mounted) Navigator.pop(context, const MeterChangeResult(null));
    }
  }

  Iterable<MeterRow> _matches(String term) =>
      widget.candidates.where((m) => _label(m).toLowerCase().contains(term));

  // Only a unique serial identifies a meter without an explicit selection.
  // Keep the input intact so typing a longer serial never moves the cursor.
  MeterRow? _exactSerial(String term) => term.isEmpty
      ? null
      : widget.candidates
            .where(
              (m) => m['meter_sn']?.toString().trim().toLowerCase() == term,
            )
            .singleOrNull;

  void _search(String input) => _edit(() {
    final term = input.trim().toLowerCase();
    _new = _exactSerial(term);
    _pickerHint = null;
    if (_new != null || term.isEmpty) return;
    if (_matches(term).isEmpty) {
      _pickerHint =
          'No eligible meter matches. Check the name or serial number.';
    } else {
      _pickerHint = 'Select a meter from the results to continue.';
    }
  });

  Widget _picker() => Autocomplete<MeterRow>(
    key: ValueKey(_mode),
    displayStringForOption: _label,
    optionsBuilder: (input) {
      final term = input.text.trim().toLowerCase();
      // Do not cover Save or let Enter replace an exact match with a partial one.
      return _exactSerial(term) == null ? _matches(term) : const <MeterRow>[];
    },
    onSelected: (m) => _edit(() {
      _new = m;
      _pickerHint = null;
    }),
    fieldViewBuilder: (context, controller, focus, submit) => TextField(
      controller: controller,
      focusNode: focus,
      decoration: InputDecoration(
        labelText: 'Add meter (same utility)',
        hintText: 'Meter name or S/N',
        suffixIcon: Icon(_new == null ? Icons.arrow_drop_down : Icons.check),
        border: const OutlineInputBorder(),
        helperMaxLines: 3,
        helperText: _new != null
            ? 'Selected: ${_label(_new!)}'
            : widget.candidates.isEmpty
            ? 'No eligible meters of this utility are available in this group’s scope.'
            : _pickerHint ?? 'Enter the full serial number or select a meter from the results.',
      ),
      onChanged: _search,
      onSubmitted: (_) => submit(),
    ),
  );

  String get _note {
    final date = meterDate(_iso);
    final mode = widget.info['amr_mode'];
    if (mode != null) {
      final action = _removing
          ? "${_old!['item_name']} ends${_adding ? " and ${_new!['item_name']} starts" : ''}"
          : "${_new!['item_name']} starts";
      return '$action on $date at 00:00. ${amrGuidance(mode)}';
    }
    final short = DateFormat('dd MMM').format(_date);
    final start = _adding ? " when ${_new!['item_name']} starts" : '';
    return "${_old!['item_name']} ends$start on $date. Bill the period containing $short "
        "with manual meter billing, including the tenant's other meters. "
        "Bills ending on or before $short can't be marked MFD afterwards.";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final owner = widget.info['tenant'];
    final first = widget.info['next_bill_start'];
    final error = _block ?? _error;
    final cutoff = _new?['last_release'] ?? '';
    final gap =
        _adding && cutoff.isNotEmpty && _date.isAfter(DateTime.parse(cutoff));
    void close() => Navigator.pop(context);
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AbsorbPointer(
              absorbing: _busy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Change meters',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text(
                              "${owner['label'] ?? owner['name']} / ${widget.groupName} / ${owner['meter_type']}",
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: close,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: _block == null ? _pickDate : null,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Effective date',
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                        ),
                        helperMaxLines: 2,
                        helperText: first == null
                            ? null
                            : '00:00 Singapore · earliest ${meterDate(first)} (next bill start) · latest today',
                      ),
                      child: Text(meterDate(_iso)),
                    ),
                  ),
                  RadioGroup<_Mode>(
                    groupValue: _mode,
                    onChanged: (v) {
                      if (v != null) _selectMode(v);
                    },
                    child: Wrap(
                      spacing: 16,
                      children: [
                        for (final mode in _Mode.values)
                          InkWell(
                            onTap: _active.isEmpty && mode != _Mode.add
                                ? null
                                : () => _selectMode(mode),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Radio(
                                  value: mode,
                                  enabled:
                                      mode == _Mode.add || _active.isNotEmpty,
                                  visualDensity: VisualDensity.compact,
                                ),
                                Text(mode.label),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_removing)
                    DropdownButtonFormField<MeterRow>(
                      decoration: const InputDecoration(
                        labelText: 'Remove meter',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Select the meter to remove'),
                      initialValue: _old,
                      isExpanded: true,
                      items: [
                        for (final m in _active)
                          DropdownMenuItem(
                            value: m,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _label(m),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text('${_share(m['percentage'])}%'),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (v) => _edit(() => _old = v),
                    ),
                  if (_adding) _picker(),
                  if (_mode == _Mode.replace && _old != null)
                    Text(
                      "New share: ${_share(_old!['percentage'])}%  copied from ${_old!['item_name']}",
                    ),
                  if (_mode == _Mode.add)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 180,
                        child: TextField(
                          controller: _percent,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Share (%)',
                            border: const OutlineInputBorder(),
                            errorMaxLines: 3,
                            errorText: _validShare
                                ? null
                                : 'Enter above 0 to 100 with up to 2 decimals.',
                          ),
                          onChanged: (_) => _edit(() {}),
                        ),
                      ),
                    ),
                  if (gap && error == null)
                    Text(
                      'Gap between the previous release on ${meterDate(cutoff)} and this start on ${meterDate(_iso)}.',
                      style: theme.textTheme.bodySmall,
                    ),
                  if (error != null)
                    SelectableText(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    )
                  else if (((_removing && _old != null) ||
                          (!_removing && widget.info['amr_mode'] != null)) &&
                      (!_adding || _new != null))
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: theme.colorScheme.primary.withAlpha(20),
                      child: Text(_note, style: theme.textTheme.bodySmall),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 12,
                    children: [
                      TextButton(
                        style: MeterButtonStyles.text(context),
                        onPressed: close,
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        style: MeterButtonStyles.primary,
                        onPressed: _ready ? _save : null,
                        child: _busy
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_mode.save),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
