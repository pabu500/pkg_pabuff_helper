part of 'wgt_create_meter_group.dart';

class _CopyPicker extends StatefulWidget {
  const _CopyPicker({
    super.key,
    required this.form,
    required this.onPick,
    required this.onPending,
  });
  final WgtCreateMeterGroup form;
  final void Function(Map<String, dynamic>?, int) onPick;
  final ValueChanged<bool> onPending;

  @override
  State<_CopyPicker> createState() => _CopyPickerState();
}

class _CopyPickerState extends State<_CopyPicker> {
  final _text = TextEditingController();
  Timer? _timer;
  int _request = 0;
  bool _loading = false;
  String _message = '';
  List<Map<String, dynamic>> _results = [], _meters = [];
  Map<String, dynamic>? _selected;
  final _warnings = <String>[];

  MdlPagUser get _user => widget.form.loggedInUser;
  MdlPagSvcClaim _claim() => MdlPagSvcClaim(
    username: _user.username,
    userId: _user.id,
    scope: '',
    target: '',
    operation: 'read',
  );

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  String _title(Map row) => "${row['name']} · ${row['label'] ?? ''}";
  String _meter(Map row) =>
      "${row['name'] ?? row['meter_name'] ?? row['meter_id']}";
  String _percent(dynamic value) {
    final amount = (meterAllocationPercentage(value) ?? 0).toStringAsFixed(2);
    return "${amount.replaceFirst(RegExp(r'\.?0+$'), '')}%";
  }

  void _search(String text) {
    _timer?.cancel();
    final request = ++_request;
    final term = text.trim();
    setState(() {
      _results = [];
      _loading = term.isNotEmpty;
      _message = '';
    });
    widget.onPending(term.isNotEmpty);
    if (term.isEmpty) return;
    _timer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final rows = await ex(
          endpoint: '/ems/meter_group/search_copy_sources',
          crudType: 'read',
          opStr: 'search EMS groups',
          appConfig: widget.form.appConfig,
          queryMap: {'scope': _user.selectedScope.toScopeMap(), 'search': term},
          svcClaim: _claim(),
          structuredErrors: true,
        );
        if (!mounted || request != _request) return;
        _results = List<Map<String, dynamic>>.from(rows);
        final exact = _results
            .where(
              (row) =>
                  row['name']?.toString().trim().toLowerCase() ==
                  term.toLowerCase(),
            )
            .singleOrNull;
        if (exact != null) {
          await _preview(exact);
          return;
        }
        if (_results.isEmpty) _message = 'No matching EMS groups';
      } catch (e) {
        if (!mounted || request != _request) return;
        _message = e.toString();
      }
      setState(() => _loading = false);
    });
  }

  void _clear() {
    _text.clear();
    _search('');
    if (_selected != null) widget.onPick(null, 0);
    _selected = null;
    _warnings.clear();
    _meters = [];
  }

  Future<void> _preview(Map<String, dynamic> source) async {
    final request = ++_request;
    setState(() {
      _text.text = _title(source);
      _selected = source;
      _results = [];
      _loading = true;
    });
    final scope = _user.selectedScope.toScopeMap();
    final config = widget.form.appConfig;
    try {
      final data = await doGetMeterGroupMeterList(config, {
        'scope': scope,
        'item_group_id': source['id'].toString(),
        'service_type': 'ems',
      }, _claim());
      if (!mounted || request != _request) return;
      _meters = List<Map<String, dynamic>>.from(data['item_group_item_list']);
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _message = e.toString();
      });
      return;
    }
    widget.onPick(source, _meters.length);
    setState(() => _loading = false);
    // Count the source too. The new group adds its own share on assignment.
    for (final meter in _meters) {
      try {
        final allocations = await getMeterTenantAssignment(config, {
          'scope': scope,
          'meter_id': meter['meter_id'].toString(),
        }, _claim());
        if (!mounted || request != _request) return;
        double allocated = 0;
        final tenants = <String>[];
        for (final row in allocations) {
          final tenant = row['tenant_info'];
          if (!meterAllocationHasActiveTenant(tenant)) continue;
          allocated += meterAllocationPercentage(row['percentage']) ?? 0;
          tenants.add(
            "${row['meter_group_name']} → ${tenant['label'] ?? tenant['name']}",
          );
        }
        if (allocated + (meterAllocationPercentage(meter['percentage']) ?? 0) >
            100.000001) {
          setState(
            () => _warnings.add(
              '${_meter(meter)} is already ${_percent(allocated)} allocated to an active tenant (${tenants.join(', ')}). The copy can be created, but assigning it to a tenant will be refused.',
            ),
          );
        }
      } catch (_) {
        if (!mounted || request != _request) return;
        setState(
          () => _warnings.add(
            'Unable to check allocations for ${_meter(meter)}. The server will check on assignment.',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final amber = HSLColor.fromColor(colors.tertiary)
        .withHue(42)
        .withSaturation(.95)
        .withLightness(theme.brightness == Brightness.dark ? .72 : .31)
        .toColor();
    final source = _selected;
    final tenant = source?['tenant_label'] ?? source?['tenant_name'];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Copy meters from (optional)',
            style: theme.textTheme.titleSmall,
          ),
          TextField(
            controller: _text,
            readOnly: source != null,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search EMS meter group by name or label',
              hintStyle: theme.textTheme.bodySmall,
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear source',
                      icon: const Icon(Icons.clear),
                      onPressed: _clear,
                    ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_message.isNotEmpty)
            Text(_message, style: TextStyle(color: colors.error)),
          if (!_loading && (source == null || _message.isNotEmpty))
            Text(
              _text.text.trim().isEmpty
                  ? 'Leave blank for an empty group. Enter a full group name to preview a copy.'
                  : _results.isEmpty
                  ? 'Clear the source to create an empty group or try another search.'
                  : 'Select a result to copy its meters or clear the source to create an empty group.',
              style: theme.textTheme.bodySmall,
            ),
          if (_results.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 170),
              child: ListView(
                shrinkWrap: true,
                primary: false,
                children: [
                  for (final row in _results)
                    ListTile(
                      dense: true,
                      title: Text(_title(row)),
                      onTap: () => _preview(row),
                    ),
                ],
              ),
            ),
          if (source != null && !_loading && _message.isEmpty) ...[
            verticalSpaceTiny,
            Text(
              "${tenant == null ? 'No tenant' : 'Tenant: $tenant (${source['lc_status']})'} · Type ${source['meter_type']} · ${_meters.length} meters",
            ),
            Table(
              columnWidths: const {2: FlexColumnWidth(.55)},
              children: [
                const TableRow(
                  children: [Text('Meter'), Text('S/N'), Text('Share')],
                ),
                for (final row in _meters)
                  TableRow(
                    children: [
                      Text(_meter(row)),
                      Text("${row['meter_sn'] ?? '—'}"),
                      Text(_percent(row['percentage'])),
                    ],
                  ),
              ],
            ),
            for (final warning in _warnings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(warning, style: TextStyle(color: amber)),
              ),
            Text(
              'Edit the label or scope before creating the copy. Clear Location to use the Location Group.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
