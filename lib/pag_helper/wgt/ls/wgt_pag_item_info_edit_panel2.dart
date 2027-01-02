import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_tenant_deposit.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:buff_helper/pag_helper/comm/comm_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_tariff_package.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_building_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_profile.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_payment_lc_status_op.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_item_delete_op.dart';
import 'package:buff_helper/pagrid_helper/batch_op_helper/wgt_confirm_box.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pag_helper/def_helper/def_item_group.dart';
import 'package:provider/provider.dart';
import 'dart:developer' as dev;

import '../../comm/comm_ex.dart';
import '../../comm/comm_fin_ops.dart';
import '../../comm/pag_be_api_base.dart';
import '../../def_helper/dh_acl.dart';
import '../../def_helper/dh_device.dart';
import '../../def_helper/dh_pag_org.dart';
import '../../def_helper/dh_pag_finance.dart';
import '../../def_helper/dh_pag_tariff.dart';
import '../../def_helper/dh_pag_tenant.dart';
import '../../def_helper/tariff_package_helper.dart';
import '../../model/mdl_pag_app_config.dart';
import '../app/am/wgt_meter_reset.dart';
import '../app/ems/wgt_tenant_lc_status_op.dart';
import '../app/ems/tenant_date_review.dart';
import '../scope/wgt_scope_setter.dart';
import '../tree/wgt_item_group_tree.dart';
import '../user/wgt_op_reset_password.dart';
import '../user/wgt_uesr_role_setter.dart';
import 'pdm_certificates.dart';
import 'landlord_logo_picker_options.dart'
    if (dart.library.js_interop) 'landlord_logo_picker_options_web.dart';

class WgtPagItemInfoEditPanel2 extends StatefulWidget {
  const WgtPagItemInfoEditPanel2({
    super.key,
    required this.appConfig,
    required this.strItemIndex,
    required this.itemKind,
    required this.itemDisplayName,
    required this.fieldList,
    required this.isEditableByAcl,
    this.itemTypeEnum,
    this.listController,
    this.itemScopeMap,
    this.itemInfoMap,
    this.loadOrganizationLogo,
    this.loadLandlordLogo,
    this.onClose,
    this.onUpdate,
    this.onLocationUpdated,
    this.onScopeTreeUpdate,
    this.validateTreeChildren,
    this.customProperties,
  });

  final MdlPagAppConfig appConfig;
  final String strItemIndex;
  final PagItemKind itemKind;
  final String itemDisplayName;
  final MdlPagListController? listController;
  final Map<String, dynamic>? itemScopeMap;
  final Map<String, dynamic>? itemInfoMap;
  final Future<Uint8List?> Function(String id)? loadOrganizationLogo;
  final Future<Uint8List?> Function(String id)? loadLandlordLogo;
  final List<Map<String, dynamic>> fieldList;
  final bool isEditableByAcl;
  final dynamic itemTypeEnum;
  final Function? onClose;
  final Function? onUpdate;
  final VoidCallback? onLocationUpdated;
  final Function? onScopeTreeUpdate;
  final Function? validateTreeChildren;
  final Map<String, dynamic>? customProperties;

  @override
  State<WgtPagItemInfoEditPanel2> createState() =>
      _WgtPagItemInfoEditPanel2State();
}

class _WgtPagItemInfoEditPanel2State extends State<WgtPagItemInfoEditPanel2> {
  late MdlPagUser? _loggedInUser;
  final double width = 500;
  final double labelWidth = 150;

  String? _itemDisplayName;

  String _currentField = '';
  bool _fieldUpdated = false;
  bool get _supportsLogo =>
      widget.itemTypeEnum == PagOrgType.landlord || widget.itemTypeEnum == PagOrgType.amgr;
  PagOrgType get _logoOwner => widget.itemTypeEnum as PagOrgType;

  bool _savingLogo = false;
  bool _hasLogo = false;
  Future<Uint8List?>? _logoPreview;
  String? _logoError;

  final List<Widget> fields = [];

  bool _isTenantUser = false;

  bool _deposits = false;
  bool get isEditableByAcl => widget.isEditableByAcl &&
      widget.itemInfoMap?['payment_method'] != 'deposit_contra';

  bool get _isEmsMeterGroup {
    if (widget.itemKind != PagItemKind.meterGroup) return false;
    final serviceType = widget.itemInfoMap?['service_type'] ??
        widget.fieldList
            .where((field) => field['col_key'] == 'service_type')
            .map((field) => field['value'])
            .firstOrNull;
    return (serviceType is Map ? serviceType['value'] : serviceType) == 'ems';
  }

  late bool isDeleteableItem;
  late final bool isDeleteableByAcl;
  bool _isDeleting = false;
  String _deleteResultText = '';

  String _errorText = '';

  UniqueKey? _lcStatusOpsKey;
  dynamic _lcStatusDisplay;

  bool _isFetchingPaymentApplies = false;
  bool _paymentAppliesFetched = false;
  String _getPaymentAppliesErrorText = '';
  List<Map<String, dynamic>> _paymentApplyList = [];
  double? _totalAppliedAmount;

  double _getTotalAppliedAmount() {
    double total = 0.0;
    for (var apply in _paymentApplyList) {
      double? appliedUsageAmount =
          double.tryParse(apply['applied_usage_amount']);
      double? appliedInterestAmount =
          double.tryParse(apply['applied_interest_amount']);
      if (appliedInterestAmount == null || appliedUsageAmount == null) {
        continue;
      }
      total += appliedUsageAmount + appliedInterestAmount;
    }
    return total;
  }

  bool _isTenantDate(Object? key) =>
      widget.itemKind == PagItemKind.tenant &&
      _loggedInUser?.selectedScope.projectProfile?.name == 'cw_p2' &&
      tenantDateLabels.containsKey(key);

  Future<List<Map<String, dynamic>>> _updateProfile(String key, String? value,
      {String? oldVal, String? scopeProfileIdColName}) async {
    try {
      if (_isTenantDate(key)) {
        final saved = await reviewTenantDates(
          context, widget.appConfig, _loggedInUser!, key,
          [{'tenant_id': widget.strItemIndex, 'value': value ?? ''}],
          bulk: false,
        );
        return [if (saved) {'message': 'Date saved'} else {'error': 'Date unchanged'}];
      }
      Map<String, dynamic> opItem = {
        'id': widget.strItemIndex,
        key: value,
        'checked': true,
      };
      if (scopeProfileIdColName != null) {
        opItem['scope_profile_id_column_name'] = scopeProfileIdColName;
      }

      Map<String, dynamic> queryMap = {
        'op_name': 'key_val_update',
        'op': 'key_val_update',
        'scope': _loggedInUser!.selectedScope.toScopeMap(),
        'item_kind': widget.itemKind.value,
        'item_type': getItemTypeValue(widget.itemTypeEnum),
        'id_type': PagIdType.indexType.value,
        'item_id_key': 'id',
        'item_id_value': widget.strItemIndex,
        // 'key1, key2, key3, ...'
        'update_key_str': key,
        'op_list': [opItem],
      };

      final result = await ex(
        endpoint: PagUrlBase.eptDoOpKeyValUpdate,
        user: _loggedInUser,
        crudType: 'update',
        opStr: 'update key value',
        appConfig: widget.appConfig,
        queryMap: queryMap,
        svcClaim: MdlPagSvcClaim(
          userId: _loggedInUser!.id,
          username: _loggedInUser!.username,
          roleId: _loggedInUser!.selectedRole?.id,
          roleName: _loggedInUser!.selectedRole?.name,
          roleLabel: _loggedInUser!.selectedRole?.label,
          operation: 'update',
        ),
      );
      final opResultList = result;
      List<Map<String, dynamic>> listOped = [];
      for (Map<String, dynamic> item in opResultList) {
        Map<String, dynamic> listItem = item;
        if (item['error'] != null) {
          listItem['error'] = item['error'];
        }
        listOped.add(listItem);
      }
      return listOped;
    } catch (e) {
      dev.log(e.toString());

      //return a Map
      Map<String, dynamic> result = {};
      result['error'] =
          getErrorText(e, defaultErrorText: 'Error updating field');

      //result is a List
      return [result];
    }
  }

  Future<dynamic> _doDelete(String itemName) async {
    if (_isDeleting) {
      return {};
    }
    setState(() {
      _isDeleting = true;
    });
    // await Future.delayed(const Duration(milliseconds: 1000));
    try {
      String itemTypeStr = '';
      if (widget.itemTypeEnum is PagScopeType) {
        itemTypeStr = (widget.itemTypeEnum as PagScopeType).name;
      } else if (widget.itemTypeEnum is PagDeviceCat) {
        itemTypeStr = (widget.itemTypeEnum as PagDeviceCat).name;
      }
      Map<String, dynamic> queryMap = {
        'scope': _loggedInUser!.selectedScope.toScopeMap(),
        'id': widget.strItemIndex,
        'item_kind': widget.itemKind.value,
        'item_type': itemTypeStr,
        'item_id_type': ItemIdType.id.name,
        'item_id_key': 'id',
        'item_id_value': widget.strItemIndex,
        'item_name': itemName,
      };
      if (widget.listController != null) {
        queryMap['item_table_name'] = widget.listController!.rootTableName;
      }

      dynamic data = await doPagDelete(
        widget.appConfig,
        _loggedInUser,
        queryMap,
        MdlPagSvcClaim(
          username: _loggedInUser!.username,
          userId: _loggedInUser!.id,
          scope: '',
          operation: 'delete',
        ),
      );

      return data;
    } catch (e) {
      dev.log(e.toString());
      return {
        'error': getErrorText(e, defaultErrorText: 'Error deleting item')
      };
    } finally {
      setState(() {
        _isDeleting = false;
      });
    }
  }

  Future<dynamic> _doDeleteAclItem(PagAclType aclType) async {
    if (_isDeleting) {
      return {};
    }

    setState(() {
      _isDeleting = true;
      _deleteResultText = '';
    });

    try {
      final endpoint = switch (aclType) {
        PagAclType.resource => PagUrlBase.eptDeleteAclRes,
        PagAclType.permission => PagUrlBase.eptDeleteAclPerm,
        PagAclType.policy => PagUrlBase.eptDeleteAclPolicy,
      };
      final itemIdKey = switch (aclType) {
        PagAclType.resource => 'res_id',
        PagAclType.permission => 'perm_id',
        PagAclType.policy => 'policy_id',
      };

      final result = await ex2(
        endpoint: endpoint,
        crudType: 'delete',
        opStr: 'delete ACL ${aclType.label.toLowerCase()}',
        appConfig: widget.appConfig,
        queryMap: {
          'scope': _loggedInUser!.selectedScope.toScopeMap(),
          itemIdKey: widget.strItemIndex,
        },
        svcClaim: MdlPagSvcClaim2(
            userId: _loggedInUser!.id,
            username: _loggedInUser!.username,
            roleId: _loggedInUser!.selectedRole?.id,
            roleName: _loggedInUser!.selectedRole?.name,
            roleLabel: _loggedInUser!.selectedRole?.label,
            userScope: _loggedInUser!.selectedScope.toScopeMap(),
            // resName: getResNameByItemType(widget.itemTypeEnum),
            // operation: 'delete',
            permRequestList: [
              {
                'res_label': getResNameByItemType(widget.itemTypeEnum),
                'operation': 'delete',
              }
            ]),
      );

      return result is Map<String, dynamic> ? result : {};
    } catch (e) {
      dev.log(e.toString());
      return {
        'error': getErrorText(e,
            defaultErrorText: 'Error deleting ACL ${aclType.label}')
      };
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<Map<String, dynamic>> _doDeleteTenant(String itemName) async {
    if (_isDeleting) return {'error': 'Deletion is already in progress'};
    setState(() {
      _isDeleting = true;
      _deleteResultText = '';
    });
    try {
      final result = await ex(
        endpoint: PagUrlBase.eptDeleteItem,
        crudType: 'delete',
        opStr: 'delete tenant',
        appConfig: widget.appConfig,
        user: _loggedInUser,
        authenticated: true,
        queryMap: {
          'scope': _loggedInUser!.selectedScope.toScopeMap(),
          'id': widget.strItemIndex,
          'item_kind': PagItemKind.tenant.value,
          'item_type': PagItemKind.tenant.name,
          'item_id_type': 'id',
          'item_id_key': 'id',
          'item_id_value': widget.strItemIndex,
          'item_name': itemName,
        },
        svcClaim: MdlPagSvcClaim(
          username: _loggedInUser!.username,
          userId: _loggedInUser!.id,
          roleId: _loggedInUser!.selectedRole?.id,
          target: 'ems.tenantManager.tenantList',
          operation: 'delete',
        ),
      );
      if (result is! Map<String, dynamic> || result['id']?.toString() != widget.strItemIndex) {
        return {'error': 'Deletion could not be confirmed. Refresh the list to check the tenant'};
      }
      return result;
    } catch (e) {
      return {'error': getErrorText(e, defaultErrorText: 'Error deleting tenant')};
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _showDeleteTenantConfirmation(String itemName) {
    showDialog(
      context: context,
      builder: (_) => WgtConfirmBox(
        title: 'Delete Tenant',
        opName: 'delete_tenant',
        itemCount: 1,
        footerWidget: Text(
          '$itemName\n\n'
          'This permanently deletes the MFD tenant and its user, tariff and cost-item associations.\n'
          'Tenants with bills, payments, readings or audit history cannot be deleted.',
        ),
        onConfirm: () async {
          final result = await _doDeleteTenant(itemName);
          if (!mounted) return;
          if (result['error'] != null) {
            setState(() => _deleteResultText = result['error'].toString());
            return;
          }
          setState(() => _deleteResultText = 'Item deleted');
          widget.onUpdate?.call();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<Map<String, dynamic>> _doDeleteMeterGroup(String itemName) async {
    if (_isDeleting) return {'error': 'Deletion is already in progress'};
    setState(() {
      _isDeleting = true;
      _deleteResultText = '';
    });
    try {
      final result = await ex2(
        endpoint: PagUrlBase.eptPagDeleteMeterGroup,
        crudType: 'delete',
        opStr: 'delete meter group',
        appConfig: widget.appConfig,
        queryMap: {
          'scope': _loggedInUser!.selectedScope.toScopeMap(),
          'meter_group_id': widget.strItemIndex,
          'meter_group_name': itemName,
        },
        svcClaim: MdlPagSvcClaim2(
          userId: _loggedInUser!.id,
          username: _loggedInUser!.username,
          roleId: _loggedInUser!.selectedRole?.id,
          roleName: _loggedInUser!.selectedRole?.name,
          roleLabel: _loggedInUser!.selectedRole?.label,
          userScope: _loggedInUser!.selectedScope.toScopeMap(),
          permRequestList: [
            {
              'res_label': 'emsMeterGroup',
              'operation': 'delete',
            }
          ],
        ),
      );
      if (result is! Map<String, dynamic> ||
          result['id']?.toString() != widget.strItemIndex) {
        return {'error': 'Deletion could not be confirmed. Refresh the list to check the meter group'};
      }
      return result;
    } catch (e) {
      return {'error': getErrorText(e, defaultErrorText: 'Error deleting meter group')};
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _showDeleteMeterGroupConfirmation(String itemName) {
    showDialog(
      context: context,
      builder: (context) => WgtConfirmBox(
        title: 'Delete Meter Group',
        message1: 'This will delete the meter group and its meter links. The meters will remain.',
        message2: 'The group must be unassigned and unused by bills or onboarding/offboarding readings.',
        opName: 'delete_meter_group',
        keyInConfirmStrList: ['delete', itemName],
        itemCount: 1,
        onConfirm: () async {
          final result = await _doDeleteMeterGroup(itemName);
          if (!mounted) return;
          if (result['error'] != null) {
            setState(() => _deleteResultText = result['error'].toString());
            return;
          }
          setState(() => _deleteResultText = 'Item deleted');
          widget.onUpdate?.call();
          Navigator.of(this.context).pop();
        },
      ),
    );
  }

  Future<dynamic> _doDeleteScope(
      PagScopeType scopeType, String itemName) async {
    if (_isDeleting) {
      return {};
    }

    setState(() {
      _isDeleting = true;
      _deleteResultText = '';
    });

    try {
      final result = await ex(
        endpoint: PagUrlBase.eptDeleteScope,
        user: _loggedInUser,
        crudType: 'delete',
        opStr: 'delete ${scopeType.label.toLowerCase()} scope',
        appConfig: widget.appConfig,
        queryMap: {
          'scope': _loggedInUser!.selectedScope.toScopeMap(),
          'item_type': scopeType.name,
          'item_id_value': widget.strItemIndex,
          'item_name': itemName,
        },
        svcClaim: MdlPagSvcClaim(
          userId: _loggedInUser!.id,
          username: _loggedInUser!.username,
          roleId: _loggedInUser!.selectedRole?.id,
          roleName: _loggedInUser!.selectedRole?.name,
          roleLabel: _loggedInUser!.selectedRole?.label,
          scope: '',
          target: '',
          operation: 'delete',
        ),
      );

      return result is Map<String, dynamic> ? result : {};
    } catch (e) {
      dev.log(e.toString());
      return {
        'error': getErrorText(e, defaultErrorText: 'Error deleting scope item')
      };
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<dynamic> _doDeleteResourceType() async {
    if (_isDeleting) {
      return {};
    }

    setState(() {
      _isDeleting = true;
      _deleteResultText = '';
    });

    try {
      final result = await ex(
        endpoint: PagUrlBase.eptDeleteResourceType,
        crudType: 'delete',
        opStr: 'delete resource type',
        appConfig: widget.appConfig,
        queryMap: {
          'scope': _loggedInUser!.selectedScope.toScopeMap(),
          'res_type_id': widget.strItemIndex,
        },
        svcClaim: MdlPagSvcClaim(
          userId: _loggedInUser!.id,
          username: _loggedInUser!.username,
          roleId: _loggedInUser!.selectedRole?.id,
          roleName: _loggedInUser!.selectedRole?.name,
          roleLabel: _loggedInUser!.selectedRole?.label,
          scope: '',
          target: '',
          operation: 'delete',
        ),
      );

      return result is Map<String, dynamic> ? result : {};
    } catch (e) {
      dev.log(e.toString());
      return {
        'error':
            getErrorText(e, defaultErrorText: 'Error deleting resource type')
      };
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  void _showDeleteAclItemConfirmation(String itemName, PagAclType aclType) {
    final itemLabel = aclType.label.toLowerCase();
    final usageDescription = switch (aclType) {
      PagAclType.resource => 'a permission',
      PagAclType.permission => 'a policy',
      PagAclType.policy => 'a role or permission assignment',
    };

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return WgtConfirmBox(
          title: 'Delete ${aclType.label}',
          message1: 'This operation will delete the selected ACL $itemLabel',
          message2: 'A $itemLabel used by $usageDescription cannot be deleted',
          opName: 'delete_acl_${aclType.value}',
          keyInConfirmStrList: ['delete', itemName],
          itemCount: 1,
          onConfirm: () async {
            final result = await _doDeleteAclItem(aclType);
            if (!mounted) {
              return;
            }

            if (result['error'] != null) {
              setState(() {
                _deleteResultText = result['error'].toString();
              });
              return;
            }

            setState(() {
              _deleteResultText = 'Item deleted';
            });
            widget.onUpdate?.call();
            Navigator.of(this.context).pop();
          },
        );
      },
    );
  }

  void _showDeleteScopeConfirmation(String itemName, PagScopeType scopeType) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return WgtConfirmBox(
          title: 'Delete ${scopeType.label}',
          message1: 'This operation will delete the selected scope item',
          message2: 'A scope item with child scope items cannot be deleted',
          opName: 'delete_${scopeType.name}_scope',
          keyInConfirmStrList: ['delete', itemName],
          itemCount: 1,
          onConfirm: () async {
            final result = await _doDeleteScope(scopeType, itemName);
            if (!mounted) {
              return;
            }

            if (result['error'] != null) {
              setState(() {
                _deleteResultText = result['error'].toString();
              });
              return;
            }

            setState(() {
              _deleteResultText = 'Item deleted';
            });
            widget.onUpdate?.call();
            widget.onScopeTreeUpdate?.call();
            Navigator.of(this.context).pop();
          },
        );
      },
    );
  }

  void _showDeleteResourceTypeConfirmation(String itemName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return WgtConfirmBox(
          title: 'Delete Resource Type',
          message1: 'This operation will delete the selected resource type',
          message2: 'A resource type used by a resource cannot be deleted',
          opName: 'delete_resource_type',
          keyInConfirmStrList: ['delete', itemName],
          itemCount: 1,
          onConfirm: () async {
            final result = await _doDeleteResourceType();
            if (!mounted) {
              return;
            }

            if (result['error'] != null) {
              setState(() {
                _deleteResultText = result['error'].toString();
              });
              return;
            }

            setState(() {
              _deleteResultText = 'Item deleted';
            });
            widget.onUpdate?.call();
            Navigator.of(this.context).pop();
          },
        );
      },
    );
  }

  void _updateIsTenantUser(List<Map<String, dynamic>> userRoleList) {
    bool isTenantUser = false;
    for (Map<String, dynamic> roleInfo in userRoleList) {
      if (roleInfo['portal_type'] == PagPortalType.pagEmsTp.value) {
        isTenantUser = true;
        break;
      }
    }
    setState(() {
      _isTenantUser = isTenantUser;
    });
  }

  Future<dynamic> _getPaymentApplies() async {
    if (_isFetchingPaymentApplies || _paymentAppliesFetched) {
      return;
    }

    _isFetchingPaymentApplies = true;
    _getPaymentAppliesErrorText = '';

    try {
      Map<String, dynamic> queryMap = {
        'scope': _loggedInUser!.selectedScope.toScopeMap(),
        'payment_id': widget.strItemIndex,
        'item_kind': widget.itemKind.value,
        'item_id_type': ItemIdType.id.name,
      };

      final result = await getPaymentApplyInfo(
        widget.appConfig,
        queryMap,
        MdlPagSvcClaim(
          username: _loggedInUser!.username,
          userId: _loggedInUser!.id,
          scope: '',
          operation: 'delete',
        ),
      );

      final paymentApplyList = result['payment_apply_list'];
      if (paymentApplyList is List) {
        _paymentApplyList = List<Map<String, dynamic>>.from(paymentApplyList);
        _totalAppliedAmount = _getTotalAppliedAmount();
      } else {
        throw Exception('Invalid payment apply list');
      }
    } catch (e) {
      dev.log(e.toString());
      _getPaymentAppliesErrorText = 'Error getting Payment Applies';
      rethrow;
    } finally {
      setState(() {
        _isFetchingPaymentApplies = false;
        _paymentAppliesFetched = true;
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _loggedInUser =
        Provider.of<PagUserProvider>(context, listen: false).currentUser;
    if (widget.itemKind == PagItemKind.tenant &&
        _loggedInUser?.selectedScope.projectProfile?.name == 'cw_p2') {
      _deposits = true;
      depositsEnabled(widget.appConfig, _loggedInUser!).then((enabled) {
        if (mounted) setState(() => _deposits = enabled);
      });
    }
    _itemDisplayName = widget.itemDisplayName;
    _fieldUpdated = false;
    if (_supportsLogo &&
        widget.itemInfoMap?['has_${_logoOwner.value}_logo'].toString() == 'true') {
      _hasLogo = true;
      _logoPreview = (widget.loadOrganizationLogo ??
              (_logoOwner == PagOrgType.landlord ? widget.loadLandlordLogo : null))
          ?.call(widget.strItemIndex);
    }

    bool isAtProjectLevel =
        _loggedInUser!.selectedScope.isAtScopeType(PagScopeType.project);
    bool isAdmin = _loggedInUser!.selectedRole?.isAdmin() ?? false;

    bool isProjectBilling =
        _loggedInUser!.selectedRole?.name.contains('project-billing-') ?? false;

    isDeleteableItem = false;
    switch (widget.itemKind) {
      case PagItemKind.device:
        if (widget.itemTypeEnum is PagDeviceCat) {
          if (widget.itemTypeEnum == PagDeviceCat.meter) {
            isDeleteableItem = true;
          }
        }
        break;
      case PagItemKind.bill:
        isDeleteableItem = true;
        break;
      case PagItemKind.tenant:
        isDeleteableItem = true;
        break;
      case PagItemKind.scope:
        isDeleteableItem = widget.itemTypeEnum is PagScopeType &&
            widget.itemTypeEnum != PagScopeType.project;
        break;
      case PagItemKind.resourceType:
        isDeleteableItem = true;
        break;
      case PagItemKind.meterGroup:
        isDeleteableItem = _isEmsMeterGroup;
        break;
      case PagItemKind.acl:
        isDeleteableItem = widget.itemTypeEnum is PagAclType;
        break;
      default:
        break;
    }

    isDeleteableByAcl = isEditableByAcl && isAtProjectLevel && isAdmin;
  }

  @override
  Widget build(BuildContext context) {
    final bool isAclItem =
        widget.itemKind == PagItemKind.acl && widget.itemTypeEnum is PagAclType;
    final bool isResourceTypeItem = widget.itemKind == PagItemKind.resourceType;
    final bool isMeterGroupItem = _isEmsMeterGroup;
    final bool isScopeItem = widget.itemKind == PagItemKind.scope &&
        widget.itemTypeEnum is PagScopeType;
    final bool deleteSucceeded = _deleteResultText == 'Item deleted';
    bool isItemMFD = false;
    for (Map<String, dynamic> field in widget.fieldList) {
      if (field['col_key'] != 'lc_status') {
        continue;
      }

      if (field['value'] is Map) {
        isItemMFD = field['value']['value'] == 'mfd';
      } else {
        isItemMFD = field['value'] == 'mfd';
      }
      break;
    }
    String itemName = '';
    if (widget.itemKind == PagItemKind.tenant) {
      // Dropdown fields may omit MFD; use the record, as the status strip does.
      isItemMFD = (_lcStatusDisplay?.value ?? widget.itemInfoMap?['lc_status']) ==
          PagTenantLcStatus.mfd.value;
    }
    for (Map<String, dynamic> field in widget.fieldList) {
      if (field['col_key'] == 'name') {
        itemName = field['value'];
        break;
      }
    }
    if (itemName.isEmpty) {
      isDeleteableItem = false;
    }

    return SizedBox(
        width: width,
        child: SingleChildScrollView(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
              if (widget.itemKind == PagItemKind.tenant) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      const SizedBox(width: 48),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(_itemDisplayName ?? '',
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(context).hintColor)),
                            ),
                            SizedBox(
                              width: 40,
                              child: getCopyButton(
                                  context, _itemDisplayName ?? '',
                                  direction: 'left'),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: IconButton(
                          tooltip: 'Close properties',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            Navigator.of(context).pop();
                            if (_fieldUpdated) widget.onClose?.call();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Row(
                    children: [
                      if (isDeleteableItem && isDeleteableByAcl && isItemMFD)
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: _isDeleting
                              ? const Center(child: WgtPagWait(size: 21))
                              : IconButton(
                                  tooltip: 'Delete tenant',
                                  icon: Icon(Icons.delete,
                                      color: Theme.of(context).colorScheme.error),
                                  onPressed: () => _showDeleteTenantConfirmation(itemName),
                                ),
                        ),
                      Expanded(
                        child: getLcStatusOp(widget.fieldList.firstWhere(
                            (element) => element['col_key'] == 'lc_status',
                            orElse: () => {})),
                      ),
                    ],
                  ),
                ),
              ] else
              Stack(children: [
                if (!isScopeItem && !isMeterGroupItem &&
                    isDeleteableItem &&
                    isDeleteableByAcl &&
                    isItemMFD)
                  _isDeleting
                      ? const WgtPagWait(size: 35)
                      : (_deleteResultText.isNotEmpty)
                          ? deleteSucceeded
                              ? Text(
                                  _deleteResultText,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: commitColor,
                                  ),
                                )
                              : getErrorTextPrompt(
                                  errorText: _deleteResultText,
                                  context: context,
                                )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                  IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () {
                                        showDialog(
                                            context: context,
                                            builder: (BuildContext context) {
                                              return WgtConfirmBox(
                                                  title: 'Delete Confirmation',
                                                  message1:
                                                      'This operation will delete the selected item',
                                                  message2:
                                                      'It\'s recommended to double check before proceeding',
                                                  opName: 'item_delete',
                                                  keyInConfirmStrList: [
                                                    'delete',
                                                    itemName
                                                  ],
                                                  itemCount: 1,
                                                  onConfirm: () async {
                                                    await _doDelete(itemName)
                                                        .then((result) {
                                                      if (result is Map) {
                                                        if (result['error'] !=
                                                            null) {
                                                          setState(() {
                                                            _deleteResultText =
                                                                result['error'];
                                                          });
                                                        } else {
                                                          setState(() {
                                                            _deleteResultText =
                                                                'Item deleted';
                                                          });
                                                        }
                                                      }
                                                      widget.onUpdate?.call();
                                                    });
                                                  });
                                            });
                                      })
                                ]),
                Align(
                    alignment: Alignment.bottomCenter,
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isMeterGroupItem &&
                              isDeleteableItem &&
                              isDeleteableByAcl)
                            _isDeleting
                                ? const WgtPagWait(size: 21)
                                : IconButton(
                                    tooltip: 'Delete meter group',
                                    icon: Icon(Icons.delete,
                                        color: Theme.of(context).colorScheme.error),
                                    onPressed: () => _showDeleteMeterGroupConfirmation(itemName),
                                  ),
                          if (isAclItem &&
                              isDeleteableItem &&
                              isDeleteableByAcl)
                            _isDeleting
                                ? const WgtPagWait(size: 21)
                                : IconButton(
                                    tooltip:
                                        'Delete ${(widget.itemTypeEnum as PagAclType).label.toLowerCase()}',
                                    icon: Icon(Icons.delete,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error),
                                    onPressed: () =>
                                        _showDeleteAclItemConfirmation(itemName,
                                            widget.itemTypeEnum as PagAclType),
                                  ),
                          if (isResourceTypeItem &&
                              isDeleteableItem &&
                              isDeleteableByAcl)
                            _isDeleting
                                ? const WgtPagWait(size: 21)
                                : IconButton(
                                    tooltip: 'Delete resource type',
                                    icon: Icon(Icons.delete,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error),
                                    onPressed: () =>
                                        _showDeleteResourceTypeConfirmation(
                                            itemName),
                                  ),
                          if (isScopeItem &&
                              isDeleteableItem &&
                              isDeleteableByAcl)
                            _isDeleting
                                ? const WgtPagWait(size: 21)
                                : IconButton(
                                    tooltip:
                                        'Delete ${(widget.itemTypeEnum as PagScopeType).label.toLowerCase()}',
                                    icon: Icon(Icons.delete,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error),
                                    onPressed: () =>
                                        _showDeleteScopeConfirmation(
                                            itemName,
                                            widget.itemTypeEnum
                                                as PagScopeType),
                                  ),
                          horizontalSpaceTiny,
                          Text(_itemDisplayName ?? '',
                              style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).hintColor)),
                          SizedBox(
                              width: 40,
                              child: getCopyButton(
                                  context, _itemDisplayName ?? '',
                                  direction: 'left'))
                        ])),
                Row(
                    // mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: getLcStatusOp(widget.fieldList.firstWhere(
                              (element) => element['col_key'] == 'lc_status',
                              orElse: () => {}))),
                      const Spacer(),
                      IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            Navigator.of(context).pop();
                            if (_fieldUpdated) {
                              widget.onClose?.call();
                            }
                          }),
                      horizontalSpaceMedium,
                    ])
              ]),
              // verticalSpaceSmall,
              const Divider(height: 1),
              if ((isAclItem || isResourceTypeItem || isScopeItem || isMeterGroupItem || widget.itemKind == PagItemKind.tenant) &&
                  _deleteResultText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: deleteSucceeded
                      ? Text(_deleteResultText,
                          style: TextStyle(color: commitColor))
                      : getErrorTextPrompt(
                          errorText: _deleteResultText, context: context),
                ),
              verticalSpaceSmall,
              deleteSucceeded
                  ? Container()
                  : Column(
                      // alignment: WrapAlignment.center,
                      children: [
                          getPaymentApplyList(),
                          Container(
                              decoration: BoxDecoration(
                                  border: Border.all(
                                      color: Theme.of(context)
                                          .hintColor
                                          .withAlpha(50)),
                                  borderRadius: BorderRadius.circular(5)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 3, vertical: 3),
                              width: width,
                              child: Column(children: [...getFields()])),
                          getUserRoleSetter(),
                          getUserPasswordReset(),
                          if (widget.appConfig.portalType == PagPortalType.pagConsole &&
                              widget.itemKind == PagItemKind.device &&
                              widget.itemTypeEnum == PagDeviceCat.controller)
                            Consumer<PagUserProvider>(builder: (context, provider, _) {
                              final user = provider.currentUser;
                              final id = int.tryParse(widget.strItemIndex);
                              if (user?.selectedScope.projectProfile?.name != 'sp_pdm' ||
                                  id == null || id <= 0 || (user?.loginToken ?? '').isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return PdmCertificates(
                                key: ValueKey((id, identityHashCode(user), user?.loginToken.hashCode)),
                                controllerId: id, bearer: user!.loginToken!,
                                editable: widget.isEditableByAcl,
                              );
                            }),
                          getItemScopeSetter(),
                          getItemGroupTree(),
                          getMeterReset(),
                        ]),
              verticalSpaceSmall,
            ])));
  }

  Future<Uint8List?> _pickLogo() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png'],
      webOptions: landlordLogoPickerOptions,
    );
    if (file == null || !mounted) return null;
    final size = await file.length();
    if (size != null && size > 256 * 1024) {
      throw const FormatException('Select a PNG up to 256 KB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('Could not read the selected PNG.');
    }
    if (bytes.length > 256 * 1024) {
      throw const FormatException('Select a PNG up to 256 KB.');
    }
    return bytes;
  }

  Future<void> _saveLogo({bool clear = false}) async {
    if (_savingLogo) return;
    setState(() {
      _savingLogo = true;
      _logoError = null;
    });
    try {
      final bytes = clear ? null : await _pickLogo();
      if (!mounted || (!clear && bytes == null)) return;
      final result = await _updateProfile(
        'logo_png_base64',
        bytes == null ? '' : base64Encode(bytes),
      );
      if (!mounted) return;
      final error = result.firstOrNull?['error'];
      if (result.isEmpty || error != null) {
        setState(() {
          _logoError =
              (error is Map ? error['status'] : error)?.toString() ??
                  'Could not save the ${_logoOwner.label.toLowerCase()} logo.';
        });
        return;
      }
      setState(() {
        _hasLogo = bytes != null;
        _logoPreview = bytes == null ? null : Future.value(bytes);
        _fieldUpdated = true;
      });
      widget.onUpdate?.call();
    } on FormatException catch (e) {
      if (mounted) setState(() => _logoError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _logoError = 'Could not save the ${_logoOwner.label.toLowerCase()} logo.');
      }
    } finally {
      if (mounted) setState(() => _savingLogo = false);
    }
  }

  Widget _logoField() {
    final hintColor = Theme.of(context).hintColor;
    final uploadLabel = _hasLogo ? 'Replace PNG' : 'Upload PNG';
    Widget logoButton(IconData icon, String tooltip, VoidCallback action,
            {Color? color}) =>
        SizedBox(
          width: 40,
          height: 28,
          child: IconButton(
            onPressed: _savingLogo ? null : action,
            icon: Icon(icon),
            color: color ?? hintColor,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: tooltip,
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: labelWidth,
                child: Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Text(
                    '${_logoOwner.label} Logo',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: hintColor),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: hintColor, width: 0.5),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: _savingLogo || !_hasLogo
                      ? Text(
                          _savingLogo ? 'Saving…' : 'No logo uploaded',
                          style: TextStyle(color: hintColor),
                        )
                      : FutureBuilder<Uint8List?>(
                          future: _logoPreview,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Text('Loading logo…');
                            }
                            final bytes = snapshot.data;
                            if (snapshot.hasError) return const Text('Logo preview unavailable');
                            if (bytes == null) return const Text('No logo uploaded');
                            return ColoredBox(
                              color: Colors.white,
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Image.memory(
                                  bytes,
                                  height: 72,
                                  fit: BoxFit.contain,
                                  semanticLabel: '${widget.itemDisplayName} ${_logoOwner.label.toLowerCase()} logo',
                                  errorBuilder: (_, __, ___) =>
                                      const Text('Logo preview unavailable'),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
              SizedBox(
                width: 40,
                child: isEditableByAcl
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          logoButton(
                            Icons.upload_file,
                            '$uploadLabel\nUp to 256 KB and 1024 × 1024 pixels',
                            () => _saveLogo(),
                          ),
                          if (_hasLogo)
                            logoButton(
                              Icons.close,
                              'Clear logo',
                              () => _saveLogo(clear: true),
                              color: Theme.of(context).colorScheme.error,
                            ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(width: 35),
            ],
          ),
          if (_logoError case final message?)
            Padding(
              padding: EdgeInsets.only(left: labelWidth, right: 75, top: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: getErrorTextPrompt(context: context, errorText: message),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> getFields() {
    // List<Widget> fields = [];

    fields.clear();
    for (Map<String, dynamic> field in widget.fieldList) {
      if (field['show_edit_panel'] == false) {
        continue;
      }

      if (field['col_key'] == 'updated_timestamp') {
        continue;
      }

      if (_isTenantDate(field['col_key'])) {
        field['validator'] = validateTenantDateEdit;
      }
      String? hintText;
      if (field['type'] == PagFilterGroupType.datetime ||
          field['widget'] == 'datetime') {
        hintText = 'YYYY-MM-DD hh:mm:ss';
        if (field['validator'] == null) {
          field['validator'] = (String? value) {
            if (value == null || value.isEmpty) {
              // return 'Please enter a date';
              return null;
            }
            DateTime? dateTime = DateTime.tryParse(value);
            if (dateTime == null) {
              return 'Invalid date format';
            }
            return null;
          };
        }
      }

      if (field['col_key'] == 'tag') {
        if (field['validator'] == null) {
          field['validator'] = validateTag;
        }
        if (widget.itemKind == PagItemKind.role) {
          field['validator'] = validateRoleTag;
        }
      }

      final refreshScopeTree = widget.itemKind == PagItemKind.scope &&
          !const {
            'address_line_1',
            'address_line_2',
            'address_line_3',
          }.contains(field['col_key']);

      final protected = _deposits && {'deposit_amount', 'deposit_amount_collected'}
          .contains(field['col_key']);
      final currentValue = field['value'] ?? field['val'] ?? '';
      final isPdm =
          _loggedInUser?.selectedScope.projectProfile?.name == 'sp_pdm';
      fields.add((field['widget'] ?? 'input') == 'input'
          ? Padding(
              padding: const EdgeInsets.only(top: 5.0),
              child: WgtViewEditField(
                  width: width,
                  editable: !protected && isEditableByAcl && (field['editable'] ?? false),
                  showCopy: field['show_copy'] ?? false,
                  useDatePicker: field['useDatePicker'] ?? false,
                  showLabel: true,
                  labelWidth: labelWidth,
                  hintText: hintText,
                  labelText: field['label'] ?? field['title'],
                  originalValue: isPdm ? currentValue.toString() : currentValue,
                  onFocus: (hasFocus) {
                    setState(() {
                      _currentField = field['col_key'];
                    });
                  },
                  hasFocus: _currentField == field['col_key'],
                  onSetValue: (newValue) async {
                    List<Map<String, dynamic>> result =
                        await _updateProfile(field['col_key'], newValue);
                    Map<String, dynamic> resultMap = result[0];
                    if (resultMap['error'] == null) {
                      setState(() {
                        field['value'] = newValue;
                        field['val'] = newValue;
                        _fieldUpdated = true;
                        widget.onUpdate?.call();
                      });
                      if (refreshScopeTree) {
                        widget.onScopeTreeUpdate?.call();
                      }
                    } else {
                      Map<String, dynamic> errorMap =
                          resultMap['error'] is String
                              ? {'message': resultMap['error']}
                              : resultMap['error'];
                      String? status = errorMap['status'];
                      dev.log('Status: $status');
                      setState(() {
                        _errorText = 'Error updating field';
                      });
                    }

                    return resultMap;
                  },
                  validator: field['validator'] ??
                      getItemKindValidator(
                        widget.itemKind,
                        field['col_key'],
                        isValueRequired:
                            isValueRequiredByField(field['col_key']),
                        itemType: widget.itemTypeEnum,
                        projectName: _loggedInUser?.selectedScope.projectProfile?.name,
                      ),
                  textStyle: null,
                  onPullRefVal: field['onPullRefVal'] == null
                      ? null
                      : () {
                          // return field['onPullRefVal'].call(itemNameField['val']);
                        }
                  // field['onPullRefVal'].call(itemNameField['val']),
                  ))
          : field['widget'] == 'dropdown' && field['value_list'] != null
              ? WgtViewEditDropdown(
                  width: width,
                  readOnly: !(!protected && isEditableByAcl && (field['editable'] ?? false)),
                  hasFocus: _currentField == field['col_key'],
                  showLabel: true,
                  labelWidth: labelWidth,
                  dropdownValueListMap: field['value_list'],
                  originalValueMap: field['value'] ?? field['val'],
                  hint: 'NOT SET', //field['label'] ?? field['title'],
                  labelText: field['label'] ?? field['title'],
                  onFocus: (hasFocus) {
                    setState(() {
                      _currentField = field['col_key'];
                    });
                  },
                  onSetValue: (newValue) async {
                    String value;
                    if (newValue is Map) {
                      value = newValue['value'] ?? newValue['val'];
                    } else {
                      value = newValue;
                    }
                    List<Map<String, dynamic>> result = await _updateProfile(
                      field['col_key'],
                      value,
                    );
                    Map<String, dynamic> resultMap = result[0];

                    if (resultMap['error'] == null) {
                      setState(() {
                        field['value'] = newValue;
                        field['val'] = newValue;
                        _fieldUpdated = true;
                        widget.onUpdate?.call();
                      });
                      if (refreshScopeTree) {
                        widget.onScopeTreeUpdate?.call();
                      }
                    } else {
                      Map<String, dynamic> errorMap = resultMap['error'];
                      String? status = errorMap['status'];
                      dev.log('Status: $status');
                      setState(() {
                        _errorText = 'Error updating field';
                      });
                    }
                    return resultMap;
                  })
              : Container());
      // fields.add(verticalSpaceSmall);
    }
    if (_supportsLogo &&
        _loggedInUser?.selectedScope.projectProfile?.name == 'cw_p2') {
      fields.add(_logoField());
    }
    return fields;
  }

  bool isValueRequiredByField(String fieldColKey) {
    for (MdlListColController colController
        in widget.listController?.listColControllerList ?? []) {
      if (colController.colKey == fieldColKey) {
        final opInfo = colController.opInfo;
        if (opInfo != null && opInfo['is_value_required'] == 'false') {
          return false;
        }
      }
    }
    return true;
  }

  Widget getUserPasswordReset() {
    if (!isEditableByAcl ||
        (widget.itemKind != PagItemKind.user) ||
        (_loggedInUser == null)) {
      return Container();
    }

    return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: WgtOpResetPassword(
            appConfig: widget.appConfig,
            loggedInUser: _loggedInUser!,
            targetUserIndexStr: widget.strItemIndex,
            targetUsername: widget.itemInfoMap?['username'] ?? '',
            targetUserAuthProvider: widget.itemInfoMap?['auth_provider'] ?? '',
            // height: 200,
            onPasswordReset: () {
              // setState(() {
              //   _fieldUpdated = true;
              //   widget.onUpdate?.call();
              // });
            }));
  }

  String? get _targetUserPortalTypeStr {
    final fromInfo = widget.itemInfoMap?['portal_type_str'];
    if (fromInfo is String && fromInfo.trim().isNotEmpty) return fromInfo;
    for (final field in widget.fieldList) {
      if (field['col_key'] != 'portal_type_str') continue;
      final value = field['val'] ?? field['value'];
      if (value is String) return value;
    }
    return null;
  }

  Widget getUserRoleSetter() {
    if (!isEditableByAcl ||
        (widget.itemKind != PagItemKind.user) ||
        (_loggedInUser == null)) {
      return Container();
    }

    return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: WgtUesrRoleSetter(
            appConfig: widget.appConfig,
            loggedInUser: _loggedInUser!,
            key: ValueKey(widget.strItemIndex),
            userIndexStr: widget.strItemIndex,
            targetPortalTypeStr: _targetUserPortalTypeStr,
            onUserRoleListLoaded: (List<Map<String, dynamic>> userRoleList) {
              if (userRoleList.isEmpty) {
                return;
              }
              _updateIsTenantUser(userRoleList);
              // for (Map<String, dynamic> roleInfo in userRoleList) {
              //   if (roleInfo['portal_type'] == 'ems-tp') {
              //     setState(() {
              //       _isTenantUser = true;
              //     });
              //     break;
              //   }
              // }
            },
            onUserRoleListSet: (List<Map<String, dynamic>> userRoleList) {
              _updateIsTenantUser(userRoleList);
              setState(() {
                _fieldUpdated = true;
                widget.onUpdate?.call();
              });
            }));
  }

  Widget getItemScopeSetter() {
    final isPdmDevice = widget.itemKind == PagItemKind.device &&
        pdmDeviceIdentityKeys.containsKey(widget.itemTypeEnum) &&
        _loggedInUser?.selectedScope.projectProfile?.name == 'sp_pdm';
    if ((widget.itemScopeMap ?? {}).isEmpty ||
        (isPdmDevice && widget.itemTypeEnum != PagDeviceCat.controller)) {
      return Container();
    }
    if (widget.itemKind == PagItemKind.jobType ||
        widget.itemKind == PagItemKind.user ||
        widget.itemKind == PagItemKind.role ||
        widget.itemKind == PagItemKind.finance ||
        widget.itemKind == PagItemKind.tariff ||
        widget.itemKind == PagItemKind.org ||
        widget.itemKind == PagItemKind.resourceType ||
        (widget.itemKind == PagItemKind.acl &&
            widget.itemTypeEnum == PagAclType.permission)) {
      return Container();
    }

    bool isSingleLabel = false;
    bool isEditableByKind = true;
    bool isEditableByMapping = true;
    // String leafScopeLabel = '';
    MdlPagScope? initialScope;
    if (widget.itemKind == PagItemKind.tariff ||
        /*widget.itemKind == PagItemKind.meterGroup ||*/
        widget.itemKind == PagItemKind.org) {
      isSingleLabel = true;
      isEditableByKind = false;

      initialScope = MdlPagScope.fromJson(widget.itemScopeMap!);
      // leafScopeLabel = scope.getLeafScopeLabel();
    }

    // if tenant_id for meter group is not null (meter group is assigned to a tenant),
    // disable scope edit
    if (widget.itemKind == PagItemKind.meterGroup &&
        (widget.itemInfoMap?['tenant_id'] != null)) {
      isEditableByMapping = false;
    }

    bool isFlexiScope = false;
    if (/* widget.itemKind == PagItemKind.scope ||*/
        widget.itemKind == PagItemKind.meterGroup ||
            widget.itemKind == PagItemKind.tariff) {
      isFlexiScope = true;
    }

    return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: WgtScopeSetter(
            appConfig: widget.appConfig,
            isEditable:
                isEditableByKind && isEditableByAcl && isEditableByMapping,
            isSingleLabel: isSingleLabel,
            // singleScopeLabel: leafScopeLabel,
            initialScope: initialScope,
            width: width,
            labelWidth: 130,
            itemScopeMap: widget.itemScopeMap!,
            forItemKind: widget.itemKind,
            editSavedDeviceLocation: isPdmDevice,
            isFlexiScope: isFlexiScope,
            forScopeType: widget.itemTypeEnum is PagScopeType
                ? widget.itemTypeEnum
                : null,
            onScopeSet: (dynamic profile) async {
              if (profile == null && !isPdmDevice) {
                dev.log('Profile is null');
                return {};
              }
              String scopeIdColName = isPdmDevice ? 'location_id' : '';
              if (profile is MdlPagSiteGroupProfile) {
                scopeIdColName = 'site_group_id';
                // widget.onScopeTreeUpdate?.call();
              } else if (profile is MdlPagSiteProfile) {
                scopeIdColName = 'site_id';
                // widget.onScopeTreeUpdate?.call();
              } else if (profile is MdlPagBuildingProfile) {
                scopeIdColName = 'building_id';
                // widget.onScopeTreeUpdate?.call();
              } else if (profile is MdlPagLocationGroupProfile) {
                scopeIdColName = 'location_group_id';
                // widget.onScopeTreeUpdate?.call();
              } else if (profile is MdlPagLocation) {
                scopeIdColName = 'location_id';
              }

              if (scopeIdColName.isEmpty) {
                dev.log('Invalid profile type');
                return {};
              }
              final refreshController = widget.onLocationUpdated ?? widget.onUpdate;
              List<Map<String, dynamic>> result = await _updateProfile(
                isFlexiScope ? 'scope_id' : scopeIdColName,
                profile?.id?.toString(),
                scopeProfileIdColName: scopeIdColName,
              );
              Map<String, dynamic> resultMap = result[0];
              if (isPdmDevice) {
                if (resultMap['error'] == null) {
                  if (mounted) setState(() => _fieldUpdated = true);
                  refreshController?.call();
                } else if (mounted) {
                  final error = resultMap['error'];
                  final detail = error is Map ? error['status'] : error;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(getErrorText(detail, defaultErrorText: 'Error updating location')),
                  ));
                }
                return resultMap;
              }
              if (!mounted) return resultMap;
              if (resultMap['error'] == null) {
                setState(() {
                  _fieldUpdated = true;
                  widget.onScopeTreeUpdate?.call();
                  widget.onUpdate?.call();
                });
              } else {
                dev.log('Error updating scope: ${resultMap['error']}');
                setState(() {
                  Map<String, dynamic> errorMap = resultMap['error'];
                  String? status = errorMap['status'];
                  if (status != null) {
                    status = 'm:$status';
                  }
                  // _errorText = status != null
                  //     ? 'Error updating scope: $status'
                  //     : 'Error updating scope';
                  _errorText = getErrorText(status,
                      defaultErrorText: 'Error updating scope');
                });
              }
              return resultMap;
            }));
  }

  Widget getItemGroupTree() {
    PagItemGroupType? itemGroupType;
    Map<String, dynamic> queryMap = {};
    String rootName = '';
    String rootLabel = '';

    String? addButtonLabelSuffix;

    switch (widget.itemKind) {
      case PagItemKind.user:
        if (!_isTenantUser) {
          return Container();
        }

        itemGroupType = PagItemGroupType.userTenant;

        String userId = widget.strItemIndex;
        String userName = widget.fieldList
            .firstWhere((element) => element['col_key'] == 'username')['value'];

        queryMap = {'user_id': userId, 'username': userName};
        rootName = userName;
        rootLabel = userName;
        addButtonLabelSuffix = 'tenant';
        break;
      case PagItemKind.tenant:
        itemGroupType = PagItemGroupType.tenantUser;

        String tenantId = widget.strItemIndex;
        String tenantName = widget.fieldList
            .firstWhere((element) => element['col_key'] == 'name')['value'];

        queryMap = {'tenant_id': tenantId, 'tenantName': tenantName};
        rootName = tenantName;
        rootLabel = tenantName;
        addButtonLabelSuffix = 'user';
        break;
      case PagItemKind.jobType:
        itemGroupType = PagItemGroupType.jobTypeSub;
        queryMap = {'job_type_id': widget.strItemIndex};
        rootName = widget.itemDisplayName;
        rootLabel = widget.itemDisplayName;
        addButtonLabelSuffix = 'sub';
        break;
      case PagItemKind.tariff:
        if (widget.itemTypeEnum == PagTariff.tariffPackage
            // || widget.itemType == PagTariff.tariffPackage.value
            ) {
          itemGroupType = PagItemGroupType.tariffPackageTariffRate;
          queryMap = {'tariff_package_id': widget.strItemIndex};
          rootName = widget.itemDisplayName;
          rootLabel = widget.itemDisplayName;
          addButtonLabelSuffix = 'tariff rate';
        }
        break;
      default:
        break;
    }

    if (itemGroupType == null) {
      return Container();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 200,
          maxHeight: 395,
          // maxWidth: _width,
        ),
        child: WgtItemGroupTree(
          appConfig: widget.appConfig,
          mode: isEditableByAcl ? 'edit' : 'view',
          width: width,
          loggedInUser: _loggedInUser!,
          groupItemId: widget.strItemIndex,
          itemGroupType: itemGroupType,
          queryMap: queryMap,
          rootName: rootName,
          rootLabel: rootLabel,
          initalValueMap: widget.itemInfoMap,
          addButtonLabelSuffix: addButtonLabelSuffix,
          // newItemWidget: getNewSubWidget(),
          validateTreeChildren: (List<Map<String, dynamic>> childreanList) {
            if (widget.itemKind != PagItemKind.tariff) {
              return 'valid';
            }
            int tpComingMonthCount = 6;
            PagTariffPackageTypeCat? tpTypeCat =
                widget.customProperties?['tpTypeCat'];
            assert(tpTypeCat != null);

            String validatedResult = widget.validateTreeChildren?.call() ??
                validateTpRateList(
                  isEdit: true,
                  tpTypeCat: tpTypeCat!,
                  rateList: childreanList,
                  tpComingMonthCount: tpComingMonthCount,
                  timezone: _loggedInUser!.selectedScope.getProjectTimezone(),
                );

            if (validatedResult != 'valid') {
              dev.log('Invalid list');

              return validatedResult;
            }
            return 'valid';
          },
        ),
      ),
    );
  }

  Widget getLcStatusOp(Map<String, dynamic> field) {
    if (!isEditableByAcl ||
        widget.itemInfoMap == null ||
        widget.itemInfoMap!.isEmpty) {
      return Container();
    }

    String? lcStatusStr = widget.itemInfoMap?['lc_status'];
    if (lcStatusStr == null || lcStatusStr.isEmpty) {
      dev.log('lc status is null or empty');
      return Container();
    }

    // PagPaymentLcStatus? lcStatusDisplay;

    switch (widget.itemKind) {
      case PagItemKind.finance:
        if (widget.itemTypeEnum is PagFinanceType) {
          if (widget.itemTypeEnum != PagFinanceType.payment) {
            return Container();
          } else {
            _lcStatusDisplay ??= PagPaymentLcStatus.byValue(lcStatusStr);

            widget.itemInfoMap!['item_kind'] = widget.itemKind.name;
          }
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            horizontalSpaceRegular,
            if (_lcStatusDisplay == PagPaymentLcStatus.mfd)
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: WgtItemDeleteOp(
                  appConfig: widget.appConfig,
                  itemKind: PagItemKind.finance,
                  itemType: PagFinanceType.payment,
                  itemIndexStr: widget.strItemIndex,
                  itemDeleteRef: widget.strItemIndex,
                  onDeleting: () {
                    setState(() {
                      _isDeleting = true;
                    });
                  },
                  onDeleted: (Map<String, dynamic> result) {
                    setState(() {
                      _isDeleting = false;
                      if (result['error'] != null) {
                        setState(() {
                          _deleteResultText = result['error'];
                        });
                      } else {
                        setState(() {
                          _deleteResultText = 'Item deleted';
                        });
                      }
                    });
                    widget.onUpdate?.call();
                  },
                ),
              ),
            WgtPagPaymentLcStatusOp(
              key: _lcStatusOpsKey,
              appConfig: widget.appConfig,
              loggedInUser: _loggedInUser!,
              enableEdit: true,
              paymentInfo: widget.itemInfoMap!,
              initialStatus: _lcStatusDisplay!,
              totalAppliedAmount: _totalAppliedAmount,
              onCommitted: (newStatus) {
                setState(() {
                  _lcStatusOpsKey = UniqueKey();
                  // _bill['lc_status'] = newStatus.value;
                  field['lc_status'] = newStatus.value;

                  _lcStatusDisplay = newStatus;
                });
                dev.log('on committed: $newStatus');
                widget.onUpdate?.call();
              },
            ),
          ],
        );
      case PagItemKind.tenant:
        _lcStatusDisplay ??= PagTenantLcStatus.byValue(lcStatusStr);
        widget.itemInfoMap!['item_kind'] = widget.itemKind.name;

        return Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            horizontalSpaceRegular,
            Expanded(
              child: WgtPagTenantLcStatusOp(
                key: _lcStatusOpsKey,
                appConfig: widget.appConfig,
                loggedInUser: _loggedInUser!,
                enableEdit: true,
                tenantInfo: widget.itemInfoMap!,
                initialStatus: _lcStatusDisplay!,
                onCommitted: (newStatus) {
                  setState(() {
                    _lcStatusOpsKey = UniqueKey();
                    field['lc_status'] = newStatus.value;

                    _lcStatusDisplay = newStatus;
                  });
                  dev.log('on committed: $newStatus');
                  widget.onUpdate?.call();
                },
              ),
            ),
          ],
        );
      default:
        return Container();
    }
  }

  Widget getPaymentApplyList() {
    if (widget.itemKind != PagItemKind.finance ||
        widget.itemTypeEnum != PagFinanceType.payment) {
      return Container();
    }
    return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Container(
            width: width,
            decoration: BoxDecoration(
              border:
                  Border.all(color: Theme.of(context).hintColor.withAlpha(50)),
              borderRadius: BorderRadius.circular(5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
            child: Center(
              child: FutureBuilder(
                  future: _getPaymentApplies(),
                  builder:
                      (BuildContext context, AsyncSnapshot<dynamic> snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const WgtPagWait(size: 30);
                    } else if (snapshot.hasError) {
                      return getErrorTextPrompt(
                          context: context,
                          errorText: _getPaymentAppliesErrorText);
                      // } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      //   return const Text('No Payment Applies found');
                    } else {
                      if (_paymentApplyList.isEmpty) {
                        return const Text('No Payment Applies found');
                      }
                      List<Widget> appliesWidgets = [];
                      appliesWidgets.add(Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8.0, vertical: 5.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Payment Applies (${_paymentApplyList.length})',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).hintColor),
                          ),
                        ),
                      ));
                      for (Map<String, dynamic> applyInfo
                          in _paymentApplyList) {
                        String tenantLabel = applyInfo['tenant_label'] ?? '-';
                        String invoiceNumber =
                            getFinanceInvoiceNumber(applyInfo);
                        String billedTotalCost =
                            applyInfo['billed_total_cost'] ?? '-';
                        String appliedTimestamp =
                            applyInfo['applied_timestamp'] ?? '-';
                        String appliedByOpName =
                            applyInfo['applied_by_op_username'] ?? '-';
                        String appliedUsageAmountStr =
                            applyInfo['applied_usage_amount'] ?? '-';
                        String appliedInterestAmountStr =
                            applyInfo['applied_interest_amount'] ?? '-';

                        double keyWidth1 = 85.0;
                        double keyWidth2 = 85.0;

                        appliesWidgets.add(Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8.0, vertical: 5.0),
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth1,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Tenant: ',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(tenantLabel,
                                              style: const TextStyle(
                                                  fontSize: 13.5))
                                        ]),
                                        Row(children: [
                                          SizedBox(
                                            width: keyWidth1,
                                            child: const Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Text('Bill: ',
                                                    style: TextStyle(
                                                        fontSize: 13.5))),
                                          ),
                                          Text(
                                            invoiceNumber,
                                            style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold),
                                          )
                                        ]),
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth1,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Applied by ',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(appliedByOpName,
                                              style: const TextStyle(
                                                  fontSize: 13.5))
                                        ]),
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth1,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Applied on ',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(appliedTimestamp,
                                              style: const TextStyle(
                                                  fontSize: 13.5))
                                        ]),
                                      ]),
                                  const Spacer(),
                                  Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth2,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Billed Total ',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(billedTotalCost,
                                              style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold))
                                        ]),
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth2,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Usage Amt.',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(appliedUsageAmountStr,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold))
                                        ]),
                                        Row(children: [
                                          SizedBox(
                                              width: keyWidth2,
                                              child: const Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: Text('Interest Amt.',
                                                      style: TextStyle(
                                                          fontSize: 13.5)))),
                                          Text(appliedInterestAmountStr,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold))
                                        ])
                                      ])
                                ])));
                      }
                      return Column(children: appliesWidgets);
                    }
                  }),
            )));
  }

  Widget getMeterReset() {
    if (!isEditableByAcl ||
        widget.itemKind != PagItemKind.device ||
        widget.itemTypeEnum != PagDeviceCat.meter) {
      return Container();
    }

    return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: WgtMeterReset(
          appConfig: widget.appConfig,
          loggedInUser: _loggedInUser!,
          width: width,
          meterInfo: widget.itemInfoMap ?? {},
        ));
  }
}
