import 'package:buff_helper/pag_helper/comm/comm_list.dart';
import 'package:buff_helper/pag_helper/comm/comm_meter.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location.dart';
import 'package:buff_helper/pag_helper/wgt/scope/wgt_scope_setter.dart';
import 'package:buff_helper/up_helper/exceptions.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:buff_helper/xt_ui/wdgt/info/get_error_text_prompt.dart';
import 'package:buff_helper/xt_ui/wdgt/input/wgt_text_field2.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';
import 'package:buff_helper/xt_ui/xt_helpers.dart';
import 'package:material_ui/material_ui.dart';

class WgtCreatePdmDevice extends StatefulWidget {
  const WgtCreatePdmDevice({
    super.key,
    required this.appConfig,
    required this.user,
    required this.category,
    this.onCreated,
  });

  final MdlPagAppConfig appConfig;
  final MdlPagUser user;
  final PagDeviceCat category;
  final VoidCallback? onCreated;

  @override
  State<WgtCreatePdmDevice> createState() => _WgtCreatePdmDeviceState();
}

class _WgtCreatePdmDeviceState extends State<WgtCreatePdmDevice> {
  final _values = <String, String>{};
  late final _fields = _getFields();

  int? _locationId;
  Key _scopeSetterKey = UniqueKey();
  bool _saving = false;
  String? _createdName;
  String? _error;

  MdlPagSvcClaim _claim() => MdlPagSvcClaim(
    userId: widget.user.id,
    username: widget.user.username,
    roleId: widget.user.selectedRole?.id,
    roleName: widget.user.selectedRole?.name,
    roleLabel: widget.user.selectedRole?.label,
    scope: '',
    target: '',
    operation: '',
  );

  Future<List<MdlListColController>> _getFields() async {
    final result = await getListInfoList2(widget.appConfig, widget.user, {
      'scope': widget.user.selectedScope.toScopeMap(),
      'item_kind': PagItemKind.device.value,
      'item_type': widget.category.value,
      'op': 'form_create',
    }, _claim()) as List<dynamic>;
    final config = result.single['list_config'] as List<dynamic>;
    final fields = [
      for (final column in config)
        MdlListColController.fromJson(column as Map<String, dynamic>),
    ].where((field) => field.opInfo != null).toList();
    if (fields.isEmpty) throw StateError('No device creation fields available');
    return fields;
  }

  Future<void> _create() async {
    if (_saving || _createdName != null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await doPagCreateDevice(widget.user, widget.appConfig, {
        'scope': widget.user.selectedScope.toScopeMap(),
        'device_cat': widget.category.value,
        if (_locationId != null) 'location_id': _locationId,
        for (final entry in _values.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value,
      }, _claim());
      if (!mounted) return;
      setState(() {
        _createdName = result['name'] as String;
        _locationId = null;
        _scopeSetterKey = UniqueKey();
      });
      widget.onCreated?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = getErrorText(
          error,
          defaultErrorText: 'Could not create device',
        );
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _isRequired(MdlListColController field) =>
      field.opInfo?['is_value_required'] != 'false';

  String? _validate(MdlListColController field, String value) =>
      getPdmDeviceValidator(field.colKey, isValueRequired: _isRequired(field))(
        value.trim(),
      );

  void _updateField(String key, String value) {
    setState(() {
      _values[key] = value.trim();
      _error = null;
    });
  }

  Widget _buildField(MdlListColController field) {
    return WgtTextField(
      key: ValueKey(field.colKey),
      appConfig: widget.appConfig,
      enabled: !_saving && _createdName == null,
      labelText: _isRequired(field)
          ? '${field.colTitle} (Required)'
          : field.colTitle,
      hintText: field.colTitle,
      validator: (String value) => _validate(field, value),
      onChanged: (String value) => _updateField(field.colKey, value),
      onClear: () => _updateField(field.colKey, ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category.label;
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 395),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              verticalSpaceRegular,
              Text('Create $category', style: theme.textTheme.titleLarge),
              verticalSpaceRegular,
              FutureBuilder<List<MdlListColController>>(
                future: _fields,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return getErrorTextPrompt(
                      context: context,
                      errorText: getErrorText(
                        snapshot.error,
                        defaultErrorText: 'Could not load device fields',
                      ),
                    );
                  }
                  final fields = snapshot.data;
                  if (fields == null) return const WgtPagWait();
                  final inputs = fields.where(
                    (field) => field.colKey != 'location_id',
                  );
                  final showLocation =
                      widget.category == PagDeviceCat.controller &&
                      fields.any((field) => field.colKey == 'location_id');
                  final ready =
                      !_saving &&
                      _createdName == null &&
                      inputs.every(
                        (field) =>
                            _validate(field, _values[field.colKey] ?? '') ==
                            null,
                      );
                  return Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.hintColor.withAlpha(30),
                          ),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Column(
                          children: [
                            ...inputs.map(_buildField),
                            if (showLocation)
                              WgtScopeSetter(
                                key: _scopeSetterKey,
                                labelWidth: 105,
                                appConfig: widget.appConfig,
                                forItemKind: PagItemKind.device,
                                isEditable: !_saving && _createdName == null,
                                onScopeSet: (profile) {
                                  if (profile is MdlPagLocation) {
                                    setState(() => _locationId = profile.id);
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                      verticalSpaceRegular,
                      WgtCommButton(
                        enabled: ready,
                        label: _saving
                            ? 'Creating…'
                            : _createdName == null
                            ? 'Create $category'
                            : '✓ $category created',
                        onPressed: ready ? _create : null,
                      ),
                      if (_error case final message?)
                        getErrorTextPrompt(
                          context: context,
                          errorText: message,
                        ),
                      if (_createdName case final name?)
                        Padding(
                          padding: const EdgeInsets.all(5),
                          child: Text(
                            '$category $name created',
                            style: TextStyle(color: theme.colorScheme.primary),
                          ),
                        ),
                    ],
                  );
                },
              ),
              verticalSpaceRegular,
            ],
          ),
        ),
      ),
    );
  }
}
