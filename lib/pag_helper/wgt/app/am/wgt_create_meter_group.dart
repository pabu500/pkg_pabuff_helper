import 'dart:async';

import '../../../comm/comm_meter_group.dart' show doGetMeterGroupMeterList;
import '../../../comm/comm_tenant.dart' show getMeterTenantAssignment;
import '../../../def_helper/dh_ems_meter_allocation.dart';

import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/comm/comm_ex.dart';
import 'package:buff_helper/pag_helper/comm/comm_meter.dart';
import 'package:buff_helper/pag_helper/comm/comm_pag_item.dart';
import 'package:buff_helper/pag_helper/comm/pag_be_api_base.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_meter_group.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_tenant.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_building_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_profile.dart';
import 'package:buff_helper/pag_helper/wgt/scope/wgt_scope_setter.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:material_ui/material_ui.dart';

import '../../../model/mdl_pag_app_config.dart';

part 'meter_group_copy.dart';

class WgtCreateMeterGroup extends StatefulWidget {
  const WgtCreateMeterGroup({
    super.key,
    required this.appConfig,
    required this.loggedInUser,
    required this.serviceType,
    this.onCreated,
  });

  final MdlPagAppConfig appConfig;
  final MdlPagUser loggedInUser;
  final MeterGroupServiceType serviceType;
  final Function? onCreated;

  @override
  State<WgtCreateMeterGroup> createState() => _CreateItemState();
}

class _CreateItemState extends State<WgtCreateMeterGroup> {
  // late MdlPagUser? _loggedInUser;
  final double width = 395;

  bool _newItem = true;
  bool _createWait = false;
  bool _createSuccess = false;
  String _errorText = '';

  String? _newItemLabel;
  String? _newItemName;
  bool _isNewItemLabelValidated = false;
  UniqueKey? _newItemLabelResetKey;

  late final MeterGroupServiceType selectedServiceType;
  MeterTypeTag? _selectedMeterType;
  String? _selectedPollingLaw;

  final Map<String, dynamic> _itemScopeMap = {};
  UniqueKey? _scopeSetterKey;

  Map<String, dynamic>? _source;
  Map<String, dynamic>? _scopeSeed;
  bool _editedScope = false, _editedLabel = false, _previewPending = false;
  bool _scopePending = false;
  bool get _canCopy =>
      selectedServiceType == MeterGroupServiceType.ems &&
      widget.loggedInUser.selectedScope.projectProfile?.name == 'cw_p2';
  int _count = 0;
  String? _copySuccess;
  Key _pickerKey = UniqueKey();

  void _pick(Map<String, dynamic>? source, int count) {
    setState(() {
      _source = source;
      _count = count;
      _previewPending = false;
      _newItem = true;
      _createSuccess = false;
      _errorText = '';
      // An exact name may finish loading after the user has edited the form.
      // Seed only untouched fields, and keep the manual type for Clear source.
      if (!_editedLabel) {
        _newItemLabel = source?['label'];
        _newItemLabelResetKey = UniqueKey();
        _isNewItemLabelValidated =
            validateTenantLabel(_newItemLabel ?? '') == null;
      }
      if (!_editedScope && (!_scopePending || source == null)) {
        _scopeSetterKey = UniqueKey();
        _scopePending = false;
        _scopeSeed = source;
        _itemScopeMap.clear();
        for (final level in [
          'site_group',
          'site',
          'building',
          'location_group',
          'location',
        ]) {
          if (source?['${level}_id'] != null) {
            _itemScopeMap
              ..clear()
              ..['${level}_id'] = source!['${level}_id'].toString()
              ..['${level}_name'] = source['${level}_name'];
          }
        }
      }
    });
  }

  Future<dynamic> _createItem() async {
    setState(() {
      _createSuccess = false;
      _createWait = true;
      _errorText = '';
      _newItemName = null;
    });

    try {
      _itemScopeMap['project_id'] = widget
          .loggedInUser
          .selectedScope
          .projectProfile!
          .id
          .toString();
      _itemScopeMap['project_name'] =
          widget.loggedInUser.selectedScope.projectProfile!.name;

      Map<String, dynamic> queryMap = {
        'scope': widget.loggedInUser.selectedScope.toScopeMap(),
        'item_kind': PagItemKind.meterGroup.value,
        'device_cat': PagDeviceCat.meterGroup.value,
        'label': _newItemLabel,
        'meter_type': _source?['meter_type'] ?? _selectedMeterType!.name,
        if (_source != null) 'copy_from_meter_group_id': _source!['id'],
        'polling_id_mapping_law': _selectedPollingLaw ?? '0',
        'service_type': selectedServiceType.value,
        'item_scope_info': _itemScopeMap,
        'item_list': [],
      };

      if (selectedServiceType == MeterGroupServiceType.comm) {
        final result = await doPagCreateDevice(
          widget.loggedInUser,
          widget.appConfig,
          queryMap,
          MdlPagSvcClaim(
            username: widget.loggedInUser.username,
            userId: widget.loggedInUser.id,
            scope: '',
            target: '',
            operation: '',
          ),
        );
        _newItemName = result['name'];
        dev.log('Created AM meter group: $_newItemName');
      } else if (selectedServiceType == MeterGroupServiceType.ems) {
        final result = await ex(
          endpoint: PagUrlBase.eptPagCreateMeterGroup,
          crudType: 'create',
          structuredErrors: true,
          opStr: 'create meter group',
          appConfig: widget.appConfig,
          queryMap: queryMap,
          svcClaim: MdlPagSvcClaim(
            userId: widget.loggedInUser.id,
            username: widget.loggedInUser.username,
            roleId: widget.loggedInUser.selectedRole?.id,
            roleName: widget.loggedInUser.selectedRole?.name,
            roleLabel: widget.loggedInUser.selectedRole?.label,
            scope: '',
            target: '',
            operation: 'create',
          ),
        );
        _newItemName = result['name'];
        _copySuccess = _source == null
            ? null
            : "Meter Group $_newItemName created with ${result['meter_count']} meters copied from ${result['source_name']}. Assign it to the tenant from the tenant's Meter Groups.";
        dev.log('Created EMS meter group: $_newItemName');
      } else {
        throw Exception('Invalid service type: $selectedServiceType');
      }

      _newItem = false;
      _createSuccess = true;
    } catch (e) {
      dev.log('error: $e');

      final message = e.toString().trim();
      _errorText = message.isEmpty || message == 'null'
          ? 'Error creating meter group'
          : message;
      String eStr = e.toString().toLowerCase();

      dev.log('error: $eStr');

      _newItem = true;
      _createSuccess = false;

      return;
    } finally {
      if (mounted) {
        setState(() {
          _createWait = false;
        });
      }
    }
  }

  bool _checkEnableButton() {
    if (!_newItem) {
      return false;
    }
    if (_createWait || _previewPending || _scopePending) {
      return false;
    }
    if (_errorText.isNotEmpty) {
      return false;
    }
    if (_newItemLabel == null || !_isNewItemLabelValidated) {
      return false;
    }

    if (selectedServiceType == MeterGroupServiceType.comm) {
      if (_selectedPollingLaw == null) {
        return false;
      }
    }

    return _newItemLabel != null &&
        (_source != null || _selectedMeterType != null) &&
        _itemScopeMap.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();

    // _loggedInUser =
    //     Provider.of<PagUserProvider>(context, listen: false).currentUser;

    selectedServiceType = widget.serviceType;
    assert(
      [
        MeterGroupServiceType.comm,
        MeterGroupServiceType.ems,
      ].contains(selectedServiceType),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: _createWait,
      child: SingleChildScrollView(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: width,
              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: Column(
                  children: [
                    // verticalSpaceRegular,
                    // getServiceTypeSelector(),
                    // verticalSpaceTiny,
                    if (_canCopy)
                      _CopyPicker(
                        key: _pickerKey,
                        form: widget,
                        onPick: _pick,
                        onPending: (value) =>
                            setState(() => _previewPending = value),
                      ),
                    getBasicInfoBlock(),
                    verticalSpaceTiny,
                    getPollingLawSelector(),
                    verticalSpaceTiny,
                    getMeterTypeSelector(),
                    verticalSpaceTiny,
                    getItemScopeSetter(),
                    if (_scopePending)
                      const Text(
                        'Confirm the scope with the check mark before creating the group.',
                      ),
                    verticalSpaceRegular,
                    WgtCommButton(
                      enabled: _checkEnableButton(),
                      label: _createWait
                          ? 'Creating meter group...'
                          : _createSuccess
                          ? '✓ Meter Group created'
                          : _source == null
                          ? 'Create Meter Group'
                          : 'Create Copy ($_count meters)',
                      onPressed:
                          !_checkEnableButton() //_selectedProjectScope == null
                          ? null
                          : () async {
                              await _createItem();
                              if (!mounted) return;
                              if (_newItem &&
                                  !_createSuccess &&
                                  _errorText.isNotEmpty) {
                                // don't reset the form if there is an error creating the item, allow user to fix the error
                              } else {
                                // reset the form
                                setState(() {
                                  _pickerKey = UniqueKey();
                                  _source = _scopeSeed = null;
                                  _editedScope = _editedLabel = false;
                                  _newItemLabel = null;
                                  _isNewItemLabelValidated = false;
                                  _newItemLabelResetKey = UniqueKey();

                                  _selectedMeterType = null;
                                  _itemScopeMap.clear();
                                  _scopeSetterKey = UniqueKey();
                                });

                                widget.onCreated?.call();
                              }
                            },
                    ),
                    if (_newItem && !_createSuccess && _errorText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: Text(
                          _errorText,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (!_newItem && _createSuccess && _errorText.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: Text(
                          _copySuccess ??
                              'Meter Group ${_newItemName ?? ''} created',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    verticalSpaceRegular,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget getServiceTypeSelector() {
  //   // hard code for now
  //   List<String> serviceTypeList = ["comm", "ems", "evs"];
  //   TextStyle dropDownListTextStyle = TextStyle(
  //       fontSize: 15,
  //       color: Theme.of(context).colorScheme.onSurface,
  //       fontWeight: FontWeight.w500);
  //   TextStyle dropDownListHintStyle =
  //       TextStyle(fontSize: 15, color: Theme.of(context).hintColor);
  //   Widget dropDownUnderline =
  //       Container(height: 1, color: Theme.of(context).hintColor.withAlpha(75));
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.start,
  //     children: [
  //       SizedBox(
  //         width: 95,
  //         child: Align(
  //           alignment: AlignmentDirectional.centerEnd,
  //           child: Text('Service Type:',
  //               style: TextStyle(color: Theme.of(context).hintColor)),
  //         ),
  //       ),
  //       horizontalSpaceSmall,
  //       SizedBox(
  //         width: 110,
  //         child: DropdownButton<String>(
  //             alignment: AlignmentDirectional.centerStart,
  //             hint: Padding(
  //                 padding: const EdgeInsets.only(bottom: 3.0),
  //                 child: Text('Service Type', style: dropDownListHintStyle)),
  //             value: _selectedServiceType,
  //             focusColor: Theme.of(context).hoverColor,
  //             underline: dropDownUnderline,
  //             icon: const Icon(Icons.arrow_drop_down),
  //             iconSize: 21,
  //             style: TextStyle(color: Theme.of(context).colorScheme.primary),
  //             onChanged: (String? value) async {
  //               if (value != null) {
  //                 if (value == _selectedServiceType) {
  //                   return;
  //                 }
  //               }
  //               setState(() {
  //                 _selectedServiceType = value!;
  //                 _newItem = true;
  //                 _createSuccess = false;
  //               });
  //             },
  //             items:
  //                 serviceTypeList.map<DropdownMenuItem<String>>((String value) {
  //               return DropdownMenuItem<String>(
  //                 value: value,
  //                 child: Padding(
  //                   padding: const EdgeInsets.only(bottom: 3.0),
  //                   child: Text(value),
  //                 ),
  //               );
  //             }).toList()),
  //       ),
  //     ],
  //   );
  // }

  Widget getBasicInfoBlock() {
    MdlPagScopeProfile scopeProfile = widget.loggedInUser.selectedScope;
    String projectName = scopeProfile.projectProfile!.name;

    return Column(
      children: [
        verticalSpaceTiny,
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).hintColor.withAlpha(30),
            ),
            borderRadius: BorderRadius.circular(5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Column(
            children: [
              WgtTextField(
                key: _newItemLabelResetKey,
                initialValue: _newItemLabel,
                validateOnChange: _canCopy,
                appConfig: widget.appConfig,
                hintText: 'Label',
                labelText: 'Label',
                maxLength: maxFullNameLength,
                validator: validateTenantLabel,
                checkUnique: doPagCheckUnique,
                uniqueKey: 'label',
                itemTableName: '$projectName.tenant_$projectName',
                onChanged: (val) {
                  setState(() {
                    _editedLabel = true;
                    if (val != _newItemLabel) {
                      _errorText = '';
                    }
                  });
                  if (val.trim().isNotEmpty) {
                    setState(() {
                      _newItem = true;
                      _createSuccess = false;
                    });
                  }
                  _newItemLabel = val;
                  return null;
                },
                onValidate: (String? result) {
                  setState(() {
                    if (result == null) {
                      _isNewItemLabelValidated = true;
                    } else {
                      _isNewItemLabelValidated = false;
                    }
                  });
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget getMeterTypeSelector() {
    if (_source != null) {
      return Row(
        children: [
          const Text('Meter Type:  '),
          Text(_source!['meter_type']),
          const SizedBox(width: 8),
          const Icon(Icons.lock, size: 16),
          const SizedBox(width: 4),
          const Text('from source'),
        ],
      );
    }
    List<MeterTypeTag> meterTypeList = [
      MeterTypeTag.E,
      MeterTypeTag.W,
      MeterTypeTag.SE1,
    ];
    TextStyle dropDownListHintStyle = TextStyle(
      fontSize: 15,
      color: Theme.of(context).hintColor,
    );
    Widget dropDownUnderline = Container(
      height: 1,
      color: Theme.of(context).hintColor.withAlpha(75),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(
          width: 95,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'Meter Type:',
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        ),
        horizontalSpaceSmall,
        SizedBox(
          width: 96,
          child: DropdownButton<MeterTypeTag>(
            isExpanded: true,
            alignment: AlignmentDirectional.centerStart,
            hint: Padding(
              padding: const EdgeInsets.only(bottom: 3.0),
              child: Text('Meter Type', style: dropDownListHintStyle),
            ),
            value: _selectedMeterType,
            focusColor: Theme.of(context).hoverColor,
            underline: dropDownUnderline,
            icon: const Icon(Icons.arrow_drop_down),
            iconSize: 21,
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
            onChanged: (MeterTypeTag? value) async {
              if (value != null) {
                if (value == _selectedMeterType) {
                  return;
                }
              }
              setState(() {
                _selectedMeterType = value!;
                _newItem = true;
                _createSuccess = false;
              });
            },
            items: meterTypeList.map<DropdownMenuItem<MeterTypeTag>>((
              MeterTypeTag value,
            ) {
              return DropdownMenuItem<MeterTypeTag>(
                value: value,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3.0),
                  child: Text(value.name),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget getPollingLawSelector() {
    if (selectedServiceType != MeterGroupServiceType.comm) {
      return Container();
    }

    // hard code for now
    List<String> meterLawList = ["1", "2"];
    TextStyle dropDownListHintStyle = TextStyle(
      fontSize: 15,
      color: Theme.of(context).hintColor,
    );
    Widget dropDownUnderline = Container(
      height: 1,
      color: Theme.of(context).hintColor.withAlpha(75),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(
          width: 95,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'Polling Law:',
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
        ),
        horizontalSpaceSmall,
        SizedBox(
          width: 100,
          child: DropdownButton<String>(
            isExpanded: true,
            alignment: AlignmentDirectional.centerStart,
            hint: Padding(
              padding: const EdgeInsets.only(bottom: 3.0),
              child: Text('Polling Law', style: dropDownListHintStyle),
            ),
            value: _selectedPollingLaw,
            focusColor: Theme.of(context).hoverColor,
            underline: dropDownUnderline,
            icon: const Icon(Icons.arrow_drop_down),
            iconSize: 21,
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
            onChanged: (String? value) async {
              if (value != null) {
                if (value == _selectedPollingLaw) {
                  return;
                }
              }
              setState(() {
                _selectedPollingLaw = value!;
                _newItem = true;
                _createSuccess = false;
              });
            },
            items: meterLawList.map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3.0),
                  child: Text(value),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget getItemScopeSetter() {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: WgtScopeSetter(
        key: _scopeSetterKey,
        autoCascadeScopeFilter: false,
        appConfig: widget.appConfig,
        width: width,
        labelWidth: 130,
        itemScopeMap: _scopeSeed,
        forItemKind: PagItemKind.meterGroup,
        isFlexiScope: _canCopy,
        updateUiOnly: true,
        onPendingChange: _canCopy
            ? (pending) => setState(() => _scopePending = pending)
            : null,
        onScopeSet: (dynamic profile) {
          _editedScope = true;
          _errorText = '';
          if (profile == null) {
            setState(_itemScopeMap.clear);
            dev.log('Profile is null');
            return {};
          }
          String scopeIdColName = '';
          String scopeNameColName = '';
          if (profile is MdlPagSiteGroupProfile) {
            scopeIdColName = 'site_group_id';
            scopeNameColName = 'site_group_name';
          } else if (profile is MdlPagSiteProfile) {
            scopeIdColName = 'site_id';
            scopeNameColName = 'site_name';
          } else if (profile is MdlPagBuildingProfile) {
            scopeIdColName = 'building_id';
            scopeNameColName = 'building_name';
          } else if (profile is MdlPagLocationGroupProfile) {
            scopeIdColName = 'location_group_id';
            scopeNameColName = 'location_group_name';
          } else if (profile is MdlPagLocation) {
            scopeIdColName = 'location_id';
            scopeNameColName = 'location_name';
          }
          if (scopeIdColName.isEmpty) {
            dev.log('Invalid profile type');
            return {};
          }
          setState(() {
            _itemScopeMap.clear();
            _itemScopeMap[scopeIdColName] = profile.id.toString();
            _itemScopeMap[scopeNameColName] = profile.name;
          });
        },
      ),
    );
  }
}
