import '../../comm/comm_ex.dart' show ex2;
import 'landlord_logo_response.dart';
import 'tenant_bill_columns.dart';
import 'dart:convert' show json;
import 'dart:typed_data';

import 'package:buff_helper/pag_helper/comm/comm_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_tariff.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_tariff_package.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_context.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_tenant_soa2.dart';
import 'package:buff_helper/pagrid_helper/comm_helper/local_storage.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/wgt_pag_composite_bill_view.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/tenant/pag_ems_type_usage_calc.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/tenant/wgt_pag_tenant_usage_summary.dart';
import 'package:buff_helper/up_helper/enum/enum_acl.dart';
import 'package:buff_helper/up_helper/enum/enum_item.dart';
import 'package:buff_helper/util/date_time_util.dart';
import 'package:buff_helper/xt_ui/wdgt/info/get_empty_result_prompt.dart';
import 'package:buff_helper/xt_ui/wdgt/info/get_error_text_prompt.dart';
import 'package:buff_helper/xt_ui/wdgt/show_model_bottom_sheet.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';
import 'package:buff_helper/xt_ui/xt_helpers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:buff_helper/pag_helper/pag_app_context_list.dart';
import 'package:provider/provider.dart';

import '../../comm/comm_list.dart';
import '../../comm/comm_pref.dart';
import '../../comm/pag_be_api_base.dart';
import '../../def_helper/dh_acl.dart';
import '../../def_helper/dh_meter_group.dart';
import '../../def_helper/dh_page_route.dart';
import '../../def_helper/dh_pag_acl.dart';
import '../../def_helper/dh_pag_finance.dart';
import '../../def_helper/dh_pag_org.dart';
import '../../model/mdl_pag_app_config.dart';
import '../app/am/wgt_am_meter_group_assignment2.dart';
import '../app/am/wgt_create_device.dart';
import '../app/am/wgt_create_meter_group.dart';
import '../app/am/wgt_create_org.dart';
import '../app/am/wgt_create_scope.dart';
import '../app/ems/wgt_bci_tenant_assignment.dart';
import '../app/ems/wgt_bill_compilation.dart';
import '../app/ems/wgt_create_pag_composite_bill.dart';
import '../app/ems/wgt_create_pag_composite_bill2.dart';
import '../app/ems/wgt_create_tariff_item.dart';
import '../app/ems/wgt_ems_meter_group_assignment.dart';
import '../app/ems/wgt_match_payment_op_item.dart';
import '../app/ems/wgt_tenant_item_assignment.dart';
import '../app/fh/wgt_fh_device_health.dart';
import '../app/platform/acl/wgt_create_acl_item.dart';
import '../app/platform/acl/wgt_create_resource_type.dart';
import '../app/platform/acl/wgt_create_role.dart';
import '../app/platform/acl/wgt_item_group_item_assignment.dart';
import '../app/platform/user_manager/wgt_create_user2.dart';
import '../job/wgt_job_type_op_panel3.dart';
import 'wgt_list_pane.dart';
import 'wgt_pag_item_finder_flexi2.dart';
import '../app/ems/wgt_tariff_package_assignment.dart';
import 'dart:developer' as dev;

import 'wgt_pag_item_info_edit_panel2.dart';

class WgtListSearchItemFlexi extends StatefulWidget {
  const WgtListSearchItemFlexi({
    super.key,
    required this.appConfig,
    required this.pagAppContext,
    required this.itemKind,
    required this.prefKey,
    required this.listContextType,
    this.itemTypeEnum,
    this.listController,
    this.selectedItemInfoList,
    this.onGetListInfoListResult,
    this.onSearching,
    this.onResult,
    this.additionalColumnConfig,
    this.itemTypeListStr,
    this.enablePaneModeSwitcher = false,
    this.getPaneWidget,
    this.getSwitcher,
    this.paneHeight = 820,
    this.finderRefreshKey,
    this.refreshCurrentSearchKey,
    this.onScopeTreeUpdate,
    this.validateTreeChildren,
    this.isCompactFinder = false,
    this.isSingleItemMode = false,
    this.showList = true,
    this.width,
    this.showTimeRangePicker = false,
    this.timeRangePickerWidget,
    this.initialFilterMap = const {},
    this.isInitialValueMutable = true,
    this.initialFilterGroupType,
    this.allowFlexiLabel = false,
    this.hint,
    this.widthOffset = 0.0,
    this.additionalQuery = const {},
    this.sortBy,
    this.sortOrder,
    this.enableSearch = true,
    this.initialNoR,
    this.showFinder = true,
    this.loadOnInit = false,
    this.aclResLabel,
    this.aclListOperation = AclOperation.read,
    this.soaView,
    this.isEditableByAcl,
    this.isCreatableByAcl,
    this.rowLeadingBuilder,
    this.createItemBuilder,
  });

  final MdlPagAppConfig appConfig;
  final MdlPagAppContext? pagAppContext;
  final PagItemKind itemKind;
  final dynamic itemTypeEnum;
  final PagListContextType listContextType;
  final String prefKey;
  final MdlPagListController? listController;
  final List<Map<String, dynamic>>? selectedItemInfoList;
  final Function(List<MdlPagListController>)? onGetListInfoListResult;
  final Function(Map<String, dynamic>)? onResult;
  final List<Map<String, dynamic>>? additionalColumnConfig;
  final String? itemTypeListStr;
  final bool enablePaneModeSwitcher;
  final double paneHeight;
  final Widget Function(Map<String, dynamic>, List<Map<String, dynamic>>)?
      getPaneWidget;
  final Widget Function(
          Map<String, dynamic>, List<Map<String, dynamic>>, Function onPressed)?
      getSwitcher;
  final UniqueKey? finderRefreshKey;

  /// Reruns the most recent search when this changes to a non-null value.
  /// The finder inputs and saved query are preserved.
  final Key? refreshCurrentSearchKey;
  final Function? onScopeTreeUpdate;
  final Function? validateTreeChildren;
  final Function? onSearching;
  final bool isCompactFinder;
  final bool isSingleItemMode;
  final bool showList;
  final double? width;
  final bool showTimeRangePicker;
  final Widget? timeRangePickerWidget;
  final Map<String, dynamic> initialFilterMap;
  final PagFilterGroupType? initialFilterGroupType;
  final bool isInitialValueMutable;
  final bool allowFlexiLabel;
  final String? hint;
  final double widthOffset;
  final Map<String, dynamic> additionalQuery;
  final String? sortBy;
  final String? sortOrder;
  final bool enableSearch;
  final int? initialNoR;
  final bool showFinder;
  final bool loadOnInit;
  final String? aclResLabel;

  /// ACL operation for fetching rows; independent of page access and edits.
  final AclOperation aclListOperation;
  final PageSectionView? soaView;
  final bool? isEditableByAcl;
  final bool? isCreatableByAcl;
  final Widget Function(Map<String, dynamic>)? rowLeadingBuilder;

  /// Builds a custom creation form and reports successful creation to the list.
  final Widget Function(VoidCallback onCreated)? createItemBuilder;

  @override
  State<WgtListSearchItemFlexi> createState() => _WgtListSearchItemFlexiState();
}

class _WgtListSearchItemFlexiState extends State<WgtListSearchItemFlexi> {
  late final MdlPagUser? loggedInUser;

  late final listPrefix = widget.itemKind.name.toLowerCase();

  final initialFilterMap = <String, dynamic>{};
  PagFilterGroupType? _initialFilterGroupType;
  bool _isInitialValueMutable = false;

  bool _isFetchingListInfo = false;
  bool _isFetchingItemList = false;
  bool _showEmptyResult = false;
  String _errorText = '';

  final List<MdlPagListController> _listControllerList = [];
  late final List<Map<String, dynamic>> _entityItems = [];
  MdlPagListController? _selectedListController;

  int _totalItemCount = 0;
  int _currentPage = 1;
  int _maxRowsPerPage = 20;
  String? _sortBy;
  String? _sortOrder;
  UniqueKey? _finderRefreshKey;
  UniqueKey? _listContentRefreshKey;
  UniqueKey? _paneResultKey;
  UniqueKey? _listKey;
  Map<String, dynamic> _queryMap = {};

  bool _itemUpdated = false;

  late final bool _legacyIsEditableByAcl;

  bool get _isLandlordSoa => widget.soaView == PageSectionView.landlordOpsView;
  bool get _allowColumnCustomization =>
      !_isLandlordSoa &&
      !(widget.itemKind == PagItemKind.bill &&
          widget.listContextType == PagListContextType.infoTp);

  bool get isEditableByAcl =>
      !_isLandlordSoa && (widget.isEditableByAcl ?? _legacyIsEditableByAcl);
  bool get isCreatableByAcl =>
      !_isLandlordSoa && (widget.isCreatableByAcl ?? _legacyIsEditableByAcl);

  static const _landlordStatementColumns = {
    'effective_timestamp',
    'entry_type',
    'billing_rec_audit_label',
    'debit_amount',
    'credit_amount',
    'balance_unapplied',
    'pa_usage_amount',
    'pa_interest_amount',
    'balance_usage',
    'balance_interest',
    'balance',
    'remark',
    'payment_remark',
  };
  // The list service uses these inputs for tenant filtering, stable row order,
  // effective payment dates and invoice labels on payment applications.
  static const _landlordStatementQueryKeys = {
    'id',
    'entry_timestamp',
    'created_timestamp',
    'tenant_id',
    'tenant_name',
    'tenant_label',
    'payment_effective_value_timestamp',
    'pa_billing_rec_name',
    'pa_billing_rec_label',
    'pa_billing_rec_audit_label',
  };

  final List<String> meterTypeList = [];

  int _failedPullListInfo = 0;

  bool _meterUsageColumnExists = false;
  bool _meterUsageSeColumnExists = false;
  bool _tenantUsageColumnExists = false;
  bool _viewBillColumnExists = false;
  bool _viewSoAColumnExists = false;
  bool _matchPaymentColumnExists = false;
  bool _deviceHealthColumnExists = false;
  bool _billCompilationColumnExists = false;
  bool _rolePolicyColumnExists = false;
  bool _policyPermColumnExists = false;

  Future<dynamic> _getListInfo() async {
    if (loggedInUser == null) {
      return;
    }

    if (_isFetchingListInfo) {
      return;
    }

    try {
      if (_listControllerList.isEmpty) {
        Map<String, dynamic> queryMap = {
          'scope': loggedInUser!.selectedScope.toScopeMap(),
          'item_kind': widget.itemKind.value,
          'item_type_list_str': widget.itemTypeListStr ?? 'NOT_SET',
          'list_context_type': widget.listContextType.name,
          'op': 'info_edit',
          'require_all_columns': 'true',
        };
        queryMap.addAll(widget.additionalQuery);

        _isFetchingListInfo = true;

        final result = await getListInfoList2(
          widget.appConfig,
          loggedInUser,
          queryMap,
          MdlPagSvcClaim(
            userId: loggedInUser!.id,
            username: loggedInUser!.username,
            scope: '',
            target: '',
            operation: '',
          ),
        );

        final listInfoListJson = result;

        List<Map<String, dynamic>> listInfoList = [];
        if (listInfoListJson != null) {
          for (var item in listInfoListJson) {
            listInfoList.add(item);
          }
        }
        if (listInfoList.isEmpty) {
          throw Exception('list_info_list is empty');
        }

        for (var listInfoMap in listInfoList) {
          MdlPagListController listController = MdlPagListController.fromJson(
              listInfoMap,
              listContextType: widget.listContextType,
              currentScopeType: loggedInUser!.selectedScope.getScopeType(),
              currentPortalType: widget.appConfig.portalType);
          _listControllerList.add(listController);
        }
      }

      if (_listControllerList.isNotEmpty) {
        _selectedListController = _listControllerList[0];

        if (widget.additionalColumnConfig != null &&
            widget.additionalColumnConfig!.isNotEmpty) {
          for (var listConfigMap in widget.additionalColumnConfig!) {
            MdlListColController listColController =
                MdlListColController.fromJson(listConfigMap,
                    currentScopeType:
                        loggedInUser!.selectedScope.getScopeType(),
                    currentPortalType: widget.appConfig.portalType);

            //skip if the listConfigMap is already in the list
            bool isExist = false;
            for (var listCol
                in _selectedListController!.listColControllerList) {
              if (listCol.colKey == listColController.colKey) {
                isExist = true;
                break;
              }
            }
            if (isExist) {
              continue;
            }

            _selectedListController?.listColControllerList
                .add(listColController);
          }
        }

        for (MdlPagListController listController in _listControllerList) {
          if (widget.itemKind == PagItemKind.finance &&
              widget.itemTypeEnum == PagFinanceType.payment) {
            for (final column in listController.listColControllerList) {
              if (column.colKey != 'soa_type') continue;
              final options = [...?column.valueList];
              for (final type in PaymentSoaType.values) {
                if (options.every((option) => option['value'] != type.value)) {
                  options.add({'value': type.value, 'label': type.label});
                }
              }
              column.valueList = options;
            }
          }
          _addPagAppContextColumns(listController);
        }
        // _addPagAppContextColumns();

        if (widget.listContextType == PagListContextType.usage) {
          meterTypeList.clear();
          for (MdlListColController colController
              in _selectedListController!.listColControllerList) {
            if (colController.colKey == 'meter_type') {
              for (var value in colController.valueList ?? []) {
                meterTypeList.add(value['value']);
              }
              break;
            }
          }
        }

        if (_allowColumnCustomization &&
            (widget.aclResLabel == null || widget.aclResLabel!.isEmpty)) {
          _updateCustomize();
        }

        widget.onGetListInfoListResult?.call(_listControllerList);
      }
    } catch (e) {
      dev.log(e.toString());

      _failedPullListInfo++;
      rethrow;
    } finally {
      // rebuild the finder widget after async call
      // to 'persist' the finder widget in the widget tree
      // and avoid additional rebuild due to the async call
      setState(() {
        _isFetchingListInfo = false;
      });
    }
  }

  Future<Uint8List?> _fetchOrganizationLogo(String id, PagOrgType type) async {
    final row = await ex2(
      endpoint: type == PagOrgType.amgr
          ? PagUrlBase.eptGetAmgrLogo
          : PagUrlBase.eptGetLandlordLogo,
      crudType: 'read',
      opStr: 'read ${type.label} logo',
      appConfig: widget.appConfig,
      queryMap: {
        'scope': loggedInUser!.selectedScope.toScopeMap(),
        if (_queryMap['item_scope'] != null) 'item_scope': _queryMap['item_scope'],
        'item_kind': 'org',
        'item_type': type.value,
        'id': id,
      },
      svcClaim: _listClaim(),
      loggedInUser: loggedInUser,
    );
    return decodeLandlordLogo(row, id);
  }

  MdlPagSvcClaim2 _listClaim() => MdlPagSvcClaim2(
        userId: loggedInUser!.id,
        username: loggedInUser!.username,
        roleId: loggedInUser!.selectedRole?.id,
        roleName: loggedInUser!.selectedRole?.name,
        roleLabel: loggedInUser!.selectedRole?.label,
        userScope: loggedInUser!.selectedScope.toScopeMap(),
        permRequestList: [
          {
            'res_label': widget.aclResLabel ??
                getItemTypeValue(_selectedListController!.itemTypeEnum),
            'operation': widget.aclListOperation.name,
          }
        ],
      );

  Future<dynamic> _readList(Map<String, dynamic> query) =>
      fetchItemList2(widget.appConfig, query, _listClaim(), loggedInUser: loggedInUser);

  Future<dynamic> _getItemList({bool isRefresh = false}) async {
    if (_queryMap.isEmpty) {
      dev.log('queryMap is empty');
      return null;
    }

    widget.onSearching?.call();
    setState(() {
      _isFetchingItemList = true;
      _errorText = '';
    });

    Map<String, dynamic> itemFindResult = {};
    _queryMap['scope'] = loggedInUser!.selectedScope.toScopeMap();
    _queryMap['current_page'] = '$_currentPage';
    _queryMap['sort_by'] = _sortBy ?? '';
    _queryMap['sort_order'] = _sortOrder;

    if (widget.listContextType == PagListContextType.soa) {}

    try {
      itemFindResult = await _readList(_queryMap);

      _paneResultKey = UniqueKey();
      List<Map<String, dynamic>> itemList = itemFindResult['item_list'];
      _entityItems.clear();
      for (var item in itemList) {
        _entityItems.add(item);
      }

      setState(() {
        if (_currentPage == 1) {
          _totalItemCount = itemFindResult['count'];
        }
      });

      widget.onResult?.call({
        'item_list': _entityItems,
        'count': _totalItemCount,
        'current_page': _currentPage,
        'query_map': Map<String, dynamic>.from(_queryMap),
        'is_refresh': isRefresh,
      });
    } catch (e) {
      dev.log(e.toString());

      rethrow;
    } finally {
      setState(() {
        _isFetchingItemList = false;
      });
    }
  }

  void _resetFinder() {
    setState(() {
      _entityItems.clear();
      _totalItemCount = 0;
      _queryMap = {};
      _currentPage = 1;
      _sortBy = null;
      _sortOrder = 'desc';
    });
  }

  void _addPagAppContextColumns(MdlPagListController? listController) {
    if (widget.pagAppContext == null || listController == null) return;

    if (_isLandlordSoa && widget.itemKind == PagItemKind.finance) {
      // Reuse the configured order and formatting, but keep only the allowed
      // display columns and the hidden keys needed for the tenant/sort query.
      listController.listColControllerList.removeWhere((column) =>
          !_landlordStatementColumns.contains(column.colKey) &&
          !_landlordStatementQueryKeys.contains(column.colKey));
      for (final column in listController.listColControllerList) {
        column.isMutable = false;
        column.showEditPanel = false;
        if (_landlordStatementQueryKeys.contains(column.colKey)) {
          column.hidden = true;
          column.showColumn = false;
          column.showFilter = false;
        }
      }
      return;
    }

    bool hasInfoViewEditColumn = false;
    for (var col in listController.listColControllerList) {
      if (col.colKey == 'info') {
        hasInfoViewEditColumn = true;
        break;
      }
    }
    bool hasOpColumn = false;
    for (var col in listController.listColControllerList) {
      if (col.colKey == 'op') {
        hasOpColumn = true;
        break;
      }
    }
    bool hasDetailColumn = false;
    for (var col in listController.listColControllerList) {
      if (col.colKey == 'detail') {
        hasDetailColumn = true;
        break;
      }
    }

    // if (_selectedListController == null) {
    //   return;
    // }

    bool addInfoViewEditColumn = !_isLandlordSoa;
    bool isEmsDeviceLs = widget.pagAppContext == appCtxEms &&
        widget.itemKind == PagItemKind.device;
    bool isEmsMeterUsage = widget.pagAppContext == appCtxEms &&
        widget.itemKind == PagItemKind.device &&
        widget.listContextType == PagListContextType.usage;
    bool isEmsTenantUsage = widget.pagAppContext == appCtxEms &&
        widget.itemKind == PagItemKind.tenant &&
        widget.listContextType == PagListContextType.usage;
    bool isBill = widget.itemKind == PagItemKind.bill;
    bool isEsInsights = widget.pagAppContext == appCtxEs &&
        widget.itemKind == PagItemKind.scope;
    bool isSoa = widget.listContextType == PagListContextType.soa;
    bool isPp = widget.listContextType == PagListContextType.paymentMatching;
    bool isCmDeviceLs = widget.pagAppContext == appCtxCm &&
        widget.itemKind == PagItemKind.device;
    bool isFhDevice = widget.pagAppContext == appCtxFh &&
        widget.itemKind == PagItemKind.device;
    bool isBillCompilation = widget.pagAppContext == appCtxEms &&
        widget.itemKind == PagItemKind.scope &&
        widget.listContextType == PagListContextType.billCompilation;
    bool isPaymentApply =
        widget.listContextType == PagListContextType.paymentApply;
    bool isRoleManager = widget.pagAppContext == appCtxPlatform &&
        widget.itemKind == PagItemKind.role;
    bool isPolicyManager = widget.pagAppContext == appCtxPlatform &&
        widget.itemKind == PagItemKind.acl &&
        widget.itemTypeEnum == PagAclType.policy;
    if (isEmsDeviceLs ||
        isEmsMeterUsage ||
        isEmsTenantUsage ||
        isEsInsights ||
        isBill ||
        isBillCompilation ||
        isPp ||
        isCmDeviceLs ||
        isFhDevice ||
        isPaymentApply) {
      addInfoViewEditColumn = false;
    }
    if (hasInfoViewEditColumn) {
      addInfoViewEditColumn = false;
    }

    if (widget.itemKind == PagItemKind.jobType) {
      // role dependency: only show info view/edit panel when at project level
      bool isAtProjectLevel =
          loggedInUser!.selectedScope.isAtScopeType(PagScopeType.project);
      if (!isAtProjectLevel) {
        addInfoViewEditColumn = false;
      }
    }

    bool addOpColumn = false;
    if (widget.itemKind == PagItemKind.jobType ||
        // widget.itemKind == PagItemKind.tariffPackage ||
        // widget.itemKind == PagItemKind.tariff ||
        (widget.itemKind == PagItemKind.tariff &&
            (_selectedListController!.itemTypeEnum == PagTariff.tariffPackage ||
                _selectedListController!.itemTypeEnum ==
                    PagTariff.billingCostItem)) ||
        widget.itemKind == PagItemKind.meterGroup ||
        widget.itemKind == PagItemKind.tenant ||
        widget.listContextType == PagListContextType.paymentMatching) {
      addOpColumn = true;
    }
    if (widget.itemKind == PagItemKind.tenant &&
        widget.listContextType == PagListContextType.soa) {
      addOpColumn = false;
    }
    if (widget.itemKind == PagItemKind.tenant &&
        widget.listContextType == PagListContextType.usage) {
      addOpColumn = false;
    }
    bool isAmDeviceMeterManager = widget.pagAppContext! == appCtxAm &&
        widget.itemKind == PagItemKind.device &&
        _selectedListController!.itemTypeEnum == PagDeviceCat.meterGroup;
    if (isAmDeviceMeterManager) {
      addOpColumn = true;
    }

    // acl
    if (loggedInUser!.selectedRole?.name.contains('project-ops-') ?? false) {
      if (widget.itemKind == PagItemKind.tenant ||
          widget.itemKind == PagItemKind.tariff) {
        addOpColumn = false;
      }
    }

    bool addMeterUsageColumn = false;
    if (isEmsMeterUsage) {
      addMeterUsageColumn = true;
    }
    bool addTenantUsageColumn = false;
    if (isEmsTenantUsage) {
      addTenantUsageColumn = true;
    }
    bool addViewBillColumn = false;
    if (widget.itemKind == PagItemKind.bill &&
        (widget.listContextType == PagListContextType.info ||
            widget.listContextType == PagListContextType.infoTp)) {
      addViewBillColumn = true;
    }

    bool addViewSoAColumn = false;
    if (widget.itemKind == PagItemKind.tenant &&
        widget.listContextType == PagListContextType.soa) {
      addViewSoAColumn = true;
    }
    bool addMatchPaymentColumn = false;
    if (widget.listContextType == PagListContextType.paymentMatching) {
      addMatchPaymentColumn = true;
    }
    bool addDeviceHealthColumn = false;
    if (widget.itemKind == PagItemKind.device &&
        widget.listContextType == PagListContextType.fh) {
      addDeviceHealthColumn = true;
    }

    bool addBillCompilationColumn = false;
    if (isBillCompilation) {
      addBillCompilationColumn = true;
    }

    bool addRolePolicyColumn = false;
    if (isRoleManager) {
      addRolePolicyColumn = true;
    }

    bool addPolicyPermColumn = false;
    if (isPolicyManager) {
      addPolicyPermColumn = true;
    }

    if (hasOpColumn) {
      addOpColumn = false;
    }

    if (addInfoViewEditColumn) {
      _addInfoColumn(listController, addOpColumn);
    }
    if (addOpColumn) {
      _addOpColumn(listController);
    }

    if (addRolePolicyColumn) {
      if (!_rolePolicyColumnExists) {
        _addRolePolicyColumn(listController);
      }
      _rolePolicyColumnExists = true;
    }

    if (addPolicyPermColumn) {
      if (!_policyPermColumnExists) {
        _addPolicyPermColumn(listController);
      }
      _policyPermColumnExists = true;
    }

    if (addMeterUsageColumn) {
      if (!_meterUsageColumnExists) {
        _addMeterUsageColumn(listController);
      }
      _meterUsageColumnExists = true;
    }
    if (addTenantUsageColumn) {
      if (!_tenantUsageColumnExists) {
        _addTenantUsageColumns(listController);
      }
      _tenantUsageColumnExists = true;
    }
    if (addViewBillColumn) {
      if (!_viewBillColumnExists) {
        _addViewBillColumn(listController);
      }
      _viewBillColumnExists = true;
    }
    if (addViewSoAColumn) {
      if (!_viewSoAColumnExists) {
        _addViewSoAColumn(listController);
      }
      _viewSoAColumnExists = true;
    }
    if (addMatchPaymentColumn) {
      if (!_matchPaymentColumnExists) {
        _addMatchPaymentColumn(listController);
      }
      _matchPaymentColumnExists = true;
    }
    if (addDeviceHealthColumn && !hasDetailColumn) {
      if (!_deviceHealthColumnExists) {
        _addDeviceHealthColumn(listController);
      }
      _deviceHealthColumnExists = true;
    }
    if (addBillCompilationColumn) {
      if (!_billCompilationColumnExists) {
        _addBillCompilationColumn(listController);
      }
      _billCompilationColumnExists = true;
    }
  }

  void _addInfoColumn(MdlPagListController listController, bool addOpColumn) {
    Map<String, dynamic> itemScopeMap = {};

    // populate with project scope for possbile later used by MdlPagScope.fromJson
    itemScopeMap['project_id'] =
        loggedInUser!.selectedScope.projectProfile!.id.toString();
    itemScopeMap['project_name'] =
        loggedInUser!.selectedScope.projectProfile!.name;
    //add property edit column
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'info',
      colTitle: 'Info',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: addOpColumn ? 45 : 35,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool allowEdit = true;

        if (widget.itemKind == PagItemKind.user) {
          allowEdit = loggedInUser!.id.toString() != item['id'];
        }

        return Padding(
          padding: EdgeInsets.only(right: addOpColumn ? 21 : 0),
          child: !allowEdit
              ? IconButton(
                  onPressed: null,
                  icon: Icon(
                    Symbols.lock,
                    color: Theme.of(context).hintColor.withAlpha(130),
                  ))
              : IconButton(
                  icon: Icon(
                    isEditableByAcl ? Icons.edit : Symbols.search,
                    color: Theme.of(context).colorScheme.primary.withAlpha(210),
                  ),
                  tooltip: isEditableByAcl ? 'Edit' : 'View',
                  onPressed: () {
                    List<Map<String, dynamic>> fieldList = [];
                    String displayNameKey = '';

                    for (MdlListColController colController
                        in _selectedListController?.listColControllerList ??
                            []) {
                      if (colController.colKey == 'id') {
                        continue;
                      }
                      if (!colController.includeColKeyAsFilter) {
                        continue;
                      }
                      if (colController.isJoinKey) {
                        // populate itemScopeMap for location filter
                        if (colController.filterGroupType ==
                            PagFilterGroupType.location) {
                          itemScopeMap[colController.colKey] =
                              item[colController.colKey];
                          continue;
                        }

                        // join key is not directly editable
                        // therefore exlude from the field list

                        // continue;
                        // show join key as read only
                        if (colController.hidden == true) {
                          continue;
                        } else {
                          if (colController.colKey != 'amgr_name' &&
                              colController.colKey != 'bank_name') {
                            colController.isMutable = false;
                          }
                        }
                      }

                      if (colController.colKey == 'op_timestamp' ||
                          colController.colKey == 'username') {
                        colController.isMutable = false;
                      }

                      String widgetType =
                          // colController.editorWidgetType.name.toLowerCase();
                          colController.filterWidgetType.name.toLowerCase();
                      if (widgetType == 'select') {
                        widgetType = 'dropdown';
                      }

                      if (widgetType == 'dropdown') {
                        assert(colController.valueList != null);
                      }
                      // List<String> dropdownValueList = [];
                      List<Map<String, dynamic>> dropdownValueList = [];
                      if ((colController.valueList ?? []).isNotEmpty) {
                        for (var value in colController.valueList!) {
                          // dropdownValueList.add(value['label']);
                          dropdownValueList.add(value);
                        }
                      }

                      dynamic value;
                      if (widgetType == 'dropdown') {
                        if (item[colController.colKey] != null) {
                          for (var v in dropdownValueList) {
                            if (v['value'] == item[colController.colKey]) {
                              value = v;
                              break;
                            }
                          }
                        }
                      } else {
                        value = item[colController.colKey];
                      }

                      fieldList.add({
                        'show': colController.showColumn,
                        'show_edit_panel': colController.showEditPanel,
                        'col_key': colController.colKey,
                        'label': colController.colTitle,
                        'value': value, //item[colController.colKey],
                        'editable': colController.isMutable,
                        'show_copy': true,
                        'widget': widgetType,
                        'type': colController.filterGroupType,
                        'value_list': dropdownValueList,
                      });
                      if (colController.isDisplayNameKey) {
                        displayNameKey = colController.colKey;
                      }
                    }

                    String itemDisplayName = item[displayNameKey] ?? '-';
                    // if (widget.itemKind == PagItemKind.tariffPackage) {
                    //   itemDisplayName = item['label'];
                    // }

                    Map<String, dynamic> customProperties = {};
                    if (widget.itemKind == PagItemKind.tariff &&
                        _selectedListController!.itemTypeEnum ==
                            PagTariff.tariffPackage) {
                      String tpTypeCatStr =
                          item['tariff_package_type_cat'] ?? '';
                      PagTariffPackageTypeCat? tpTypeCat =
                          PagTariffPackageTypeCat.byTag(tpTypeCatStr);
                      if (tpTypeCat == null) {
                        dev.log(
                            'Unknown tariff package type cat: $tpTypeCatStr');
                      }
                      customProperties = {
                        'tpTypeCat': tpTypeCat,
                      };
                    }

                    final itemType = widget.itemTypeEnum ?? widget.listController?.itemTypeEnum;
                    xtShowModelBottomSheet(
                      context,
                      WgtPagItemInfoEditPanel2(
                        appConfig: widget.appConfig,
                        itemKind: widget.itemKind,
                        itemTypeEnum: itemType,
                        // widget.listController?.itemType?.value,
                        strItemIndex: item['id'],
                        fieldList: fieldList,
                        itemDisplayName:
                            itemDisplayName, //item[displayNameKey] ?? '',
                        listController: _selectedListController,
                        itemScopeMap: itemScopeMap,
                        itemInfoMap: item,
                        onLocationUpdated: () {
                          if (mounted) {
                            setState(() => _listContentRefreshKey = UniqueKey());
                          }
                        },
                        loadOrganizationLogo: itemType is PagOrgType
                            ? (id) => _fetchOrganizationLogo(id, itemType)
                            : null,
                        onScopeTreeUpdate: widget.onScopeTreeUpdate,
                        validateTreeChildren: widget.validateTreeChildren,
                        customProperties: customProperties,
                        isEditableByAcl: isEditableByAcl,
                        onClose: () {
                          setState(() {
                            _listContentRefreshKey = UniqueKey();
                          });
                        },
                        onUpdate: () {
                          setState(() {
                            _itemUpdated = true;
                          });
                        },
                      ),
                      onClosed: () {
                        if (_itemUpdated) {
                          setState(() {
                            _listContentRefreshKey = UniqueKey();
                            _itemUpdated = false;
                          });
                        }
                      },
                    );
                  },
                ),
        );
      },
    );
    // _selectedListController?.listColControllerList.add(appCtxCol);
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addOpColumn(MdlPagListController listController) {
    if (widget.itemKind != PagItemKind.jobType &&
        widget.itemKind != PagItemKind.tariff &&
        widget.itemKind != PagItemKind.meterGroup &&
        widget.itemKind != PagItemKind.tenant &&
        widget.itemKind != PagItemKind.device) {
      return;
    }

    Map<String, dynamic> itemScopeMap = {};
    //add property edit column
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'op',
      colTitle: 'Ops',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 35,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool allowOps = true;

        IconData opIcon = Symbols.settings_b_roll;
        switch (widget.itemKind) {
          case PagItemKind.jobType:
            opIcon = Symbols.settings_b_roll;
            break;
          case PagItemKind.tariff:
            opIcon = Symbols.assignment;
            if (item['tpt_cat'] == 'system_rate') {
              // system rate is not for assignment
              allowOps = false;
            }
            break;
          case PagItemKind.meterGroup:
            opIcon = Symbols.assignment;
          case PagItemKind.tenant:
            opIcon = Symbols.assignment;
          case PagItemKind.device:
            opIcon = Symbols.assignment;
          default:
            allowOps = false;
        }

        return !allowOps
            ? IconButton(
                onPressed: null,
                icon: Icon(
                  Symbols.lock,
                  color: Theme.of(context).hintColor.withAlpha(130),
                ))
            : Padding(
                padding: const EdgeInsets.only(left: 0),
                child: IconButton(
                  icon: Icon(
                    opIcon,
                    color: Theme.of(context).colorScheme.primary.withAlpha(200),
                  ),
                  onPressed: () {
                    List<Map<String, dynamic>> fieldList = [];
                    String displayNameKey = '';

                    for (MdlListColController colController
                        in _selectedListController?.listColControllerList ??
                            []) {
                      if (colController.colKey == 'id') {
                        continue;
                      }
                      if (!colController.includeColKeyAsFilter) {
                        continue;
                      }
                      if (colController.isJoinKey) {
                        // populate itemScopeMap for location filter
                        if (colController.filterGroupType ==
                            PagFilterGroupType.location) {
                          itemScopeMap[colController.colKey] =
                              item[colController.colKey];
                        }
                        // join key is not directly editable
                        // therefore exlude from the field list
                        continue;

                        // // show join key as read only
                        // colController.isMutable = false;
                      }

                      String widgetType =
                          // colController.editorWidgetType.name.toLowerCase();
                          colController.filterWidgetType.name.toLowerCase();
                      if (widgetType == 'select') {
                        widgetType = 'dropdown';
                      }

                      if (widgetType == 'dropdown') {
                        assert(colController.valueList != null);
                      }
                      // List<String> dropdownValueList = [];
                      List<Map<String, dynamic>> dropdownValueList = [];
                      if ((colController.valueList ?? []).isNotEmpty) {
                        for (var value in colController.valueList!) {
                          // dropdownValueList.add(value['label']);
                          dropdownValueList.add(value);
                        }
                      }

                      dynamic value;
                      if (widgetType == 'dropdown') {
                        if (item[colController.colKey] != null) {
                          for (var v in dropdownValueList) {
                            if (v['value'] == item[colController.colKey]) {
                              value = v;
                              break;
                            }
                          }
                        }
                      } else {
                        value = item[colController.colKey];
                      }

                      fieldList.add({
                        'col_key': colController.colKey,
                        'label': colController.colTitle,
                        'value': value, //item[colController.colKey],
                        'editable': colController.isMutable,
                        'show_copy': true,
                        'widget': widgetType,
                        'value_list': dropdownValueList,
                      });

                      if (colController.isDisplayNameKey) {
                        displayNameKey = colController.colKey;
                      }
                    }

                    MdlPagScope? jobTypeScope;
                    if (widget.itemKind == PagItemKind.jobType) {
                      item['project_id'] = loggedInUser!
                          .selectedScope.projectProfile!.id
                          .toString();
                      item['project_name'] =
                          loggedInUser!.selectedScope.projectProfile!.name;
                      jobTypeScope = MdlPagScope.fromJson(item);
                    }

                    String? scopeLabel = jobTypeScope?.getLeafScopeLabel();

                    item['project_id'] = loggedInUser!
                        .selectedScope.projectProfile!.id
                        .toString();
                    item['project_name'] =
                        loggedInUser!.selectedScope.projectProfile!.name;
                    MdlPagScope itemScope = MdlPagScope.fromJson(item);

                    Widget opWidget = Container();
                    switch (widget.itemKind) {
                      case PagItemKind.jobType:
                        opWidget = WgtJobTypeOpPanel3(
                          appConfig: widget.appConfig,
                          loggedInUser: loggedInUser!,
                          itemDisplayName: item[displayNameKey] ?? '',
                          jobTypeName: item['name'],
                          jobTaskType: item['task_type'],
                          jobTypeScope: jobTypeScope,
                          jobScopeLabel: scopeLabel,
                          listController: _selectedListController,
                          onScopeTreeUpdate: widget.onScopeTreeUpdate,
                          onClose: () {
                            setState(() {
                              _listContentRefreshKey = UniqueKey();
                            });
                          },
                          onUpdate: () {
                            setState(() {
                              _itemUpdated = true;
                            });
                          },
                        );
                        break;
                      case PagItemKind.tariff:
                        _selectedListController!.itemTypeEnum ==
                                PagTariff.tariffPackage
                            ? opWidget = WgtTariffPackageAssignment(
                                appConfig: widget.appConfig,
                                loggedInUser: loggedInUser!,
                                meterType: item['meter_type'] ?? '',
                                itemGroupIndexStr: item['id'],
                                itemInfo: item,
                                itemName: item['name'],
                                itemLabel: item['label'] ?? '',
                                itemScope: itemScope,
                                onUpdate: () {
                                  setState(() {
                                    _itemUpdated = true;
                                  });
                                },
                              )
                            : _selectedListController!.itemTypeEnum ==
                                    PagTariff.billingCostItem
                                ? opWidget = WgtBciTenantAssignment(
                                    appConfig: widget.appConfig,
                                    loggedInUser: loggedInUser!,
                                    itemGroupIndexStr: item['id'],
                                    itemName: item['name'],
                                    itemLabel: item['label'] ?? '',
                                    itemInfo: item,
                                    itemScope: itemScope,
                                    onUpdate: () {
                                      setState(() {
                                        _itemUpdated = true;
                                      });
                                    },
                                  )
                                : Container();
                      case PagItemKind.tenant:
                        opWidget = WgtTenantItemAssignment(
                          appConfig: widget.appConfig,
                          appContext: widget.pagAppContext!,
                          loggedInUser: loggedInUser!,
                          strItemGroupIndex: item['id'],
                          itemName: item['name'],
                          itemLabel: item['label'] ?? '',
                          itemScope: itemScope,
                          onUpdate: () {
                            setState(() {
                              _itemUpdated = true;
                            });
                          },
                        );
                      case PagItemKind.device:
                        _selectedListController?.itemTypeEnum ==
                                PagDeviceCat.meterGroup
                            ? opWidget = WgtAmMeterGroupAssignment2(
                                appConfig: widget.appConfig,
                                meterType: item['meter_type'] ?? '',
                                strItemGroupIndex: item['id'],
                                itemName: item['name'],
                                itemLabel: item['label'] ?? '',
                                itemScope: itemScope,
                                onUpdate: () {
                                  setState(() {
                                    _itemUpdated = true;
                                  });
                                },
                              )
                            : Container();
                        break;
                      case PagItemKind.meterGroup:
                        opWidget = WgtEmsMeterGroupAssignment(
                          manualBillingBuilder: (tenant) => WgtCreatePagCompositeBill2(
                            appConfig: widget.appConfig,
                            pagAppContext: widget.pagAppContext!,
                            loggedInUser: loggedInUser!,
                            manualTenant: tenant,
                          ),
                          appContext: widget.pagAppContext!,
                          appConfig: widget.appConfig,
                          meterType: item['meter_type'] ?? '',
                          strItemGroupIndex: item['id'],
                          itemName: item['name'],
                          itemLabel: item['label'] ?? '',
                          itemInfo: item,
                          itemScope: itemScope,
                          onUpdate: () {
                            setState(() {
                              _itemUpdated = true;
                            });
                          },
                        );
                        break;
                      default:
                        opWidget = Container();
                    }

                    xtShowModelBottomSheet(
                      context,
                      opWidget,
                      onClosed: () {
                        if (_itemUpdated) {
                          setState(() {
                            _listContentRefreshKey = UniqueKey();
                            _itemUpdated = false;
                          });
                        }
                      },
                    );
                  },
                ),
              );
      },
    );
    // _selectedListController?.listColControllerList.add(appCtxCol);
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addRolePolicyColumn(MdlPagListController listController) {
    //add property edit column
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'policy',
      colTitle: 'Policy',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 50,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        item['project_id'] =
            loggedInUser!.selectedScope.projectProfile!.id.toString();
        item['project_name'] = loggedInUser!.selectedScope.projectProfile!.name;
        MdlPagScope itemScope = MdlPagScope.fromJson(item);

        return Padding(
          padding: const EdgeInsets.only(left: 0),
          child: IconButton(
            icon: Icon(
              Symbols.lock_open,
              color: Theme.of(context).colorScheme.primary.withAlpha(200),
            ),
            onPressed: () {
              xtShowModelBottomSheet(
                context,
                // WgtRolePolicyAssignment(
                //   appConfig: widget.appConfig,
                //   loggedInUser: loggedInUser!,
                //   strItemGroupIndex: item['id'],
                //   itemName: item['name'],
                //   itemLabel: item['label'] ?? '',
                //   itemScope: itemScope,
                //   onUpdate: () {
                //     setState(() {
                //       _itemUpdated = true;
                //     });
                //   },
                // ),
                WgtItemGroupItemAssignment(
                  appConfig: widget.appConfig,
                  loggedInUser: loggedInUser!,
                  strItemGroupIndex: item['id'],
                  itemName: item['name'],
                  itemLabel: item['label'] ?? '',
                  itemScope: itemScope,
                  eptGetItemGroupScopeMatchingItemList:
                      PagUrlBase.eptGetRoleScopePolicyList,
                  eptUpdateItemGroupItemAssignment:
                      PagUrlBase.eptUpdateRolePolicyList,
                  maxAssignmentCount: 1000,
                  onUpdate: () {
                    setState(() {
                      _itemUpdated = true;
                    });
                  },
                ),
                onClosed: () {
                  if (_itemUpdated) {
                    setState(() {
                      _listContentRefreshKey = UniqueKey();
                      _itemUpdated = false;
                    });
                  }
                },
              );
            },
          ),
        );
      },
    );
    // _selectedListController?.listColControllerList.add(appCtxCol);
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addPolicyPermColumn(MdlPagListController listController) {
    //add property edit column
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'perm',
      colTitle: 'Perm',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 50,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        item['project_id'] =
            loggedInUser!.selectedScope.projectProfile!.id.toString();
        item['project_name'] = loggedInUser!.selectedScope.projectProfile!.name;
        MdlPagScope itemScope = MdlPagScope.fromJson(item);

        return Padding(
          padding: const EdgeInsets.only(left: 0),
          child: IconButton(
            icon: Icon(
              Symbols.assignment,
              color: Theme.of(context).colorScheme.primary.withAlpha(200),
            ),
            onPressed: () {
              xtShowModelBottomSheet(
                context,
                WgtItemGroupItemAssignment(
                  appConfig: widget.appConfig,
                  loggedInUser: loggedInUser!,
                  strItemGroupIndex: item['id'],
                  itemName: item['name'],
                  itemLabel: item['label'] ?? '',
                  itemScope: itemScope,
                  eptGetItemGroupScopeMatchingItemList:
                      PagUrlBase.eptGetPolicyScopePermList,
                  eptUpdateItemGroupItemAssignment:
                      PagUrlBase.eptUpdatePolicyPermList,
                  maxAssignmentCount: 1000,
                  onUpdate: () {
                    setState(() {
                      _itemUpdated = true;
                    });
                  },
                ),
                onClosed: () {
                  if (_itemUpdated) {
                    setState(() {
                      _listContentRefreshKey = UniqueKey();
                      _itemUpdated = false;
                    });
                  }
                },
              );
            },
          ),
        );
      },
    );
    // _selectedListController?.listColControllerList.add(appCtxCol);
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addMeterUsageColumn(MdlPagListController listController) {
    //add property edit column
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'usage_first_reading_timestamp',
      colTitle: 'first reading time',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      // add usage_ to avoid conflict with existing last_reading_value (LRT) col
      colKey: 'usage_last_reading_timestamp',
      colTitle: 'last reading time',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_first_reading_value',
      colTitle: 'first reading',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 110,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_last_reading_value',
      colTitle: 'last reading',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 110,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage',
      colTitle: 'usage',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 90,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);
  }

  void _addMeterUsageColumnSE(MdlPagListController listController) {
    //add property edit column
    // MdlListColController appCtxCol = MdlListColController(
    //   colKey: 'usage_first_reading_timestamp',
    //   colTitle: 'first reading time',
    //   includeColKeyAsFilter: false,
    //   showColumn: true,
    //   colWidth: 150,
    //   colWidgetType: PagColWidgetType.TEXT,
    // );
    // listController.listColControllerList.add(appCtxCol);

    // appCtxCol = MdlListColController(
    //   // add usage_ to avoid conflict with existing last_reading_value (LRT) col
    //   colKey: 'usage_last_reading_timestamp',
    //   colTitle: 'last reading time',
    //   includeColKeyAsFilter: false,
    //   showColumn: true,
    //   colWidth: 150,
    //   colWidgetType: PagColWidgetType.TEXT,
    // );
    // listController.listColControllerList.add(appCtxCol);

    MdlListColController appCtxCol = MdlListColController(
      colKey: 'usage_first_reading_value_import',
      colTitle: 'first reading (imp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_last_reading_value_import',
      colTitle: 'last reading (imp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_import',
      colTitle: 'usage (imp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 120,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_first_reading_value_export',
      colTitle: 'first reading (exp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_last_reading_value_export',
      colTitle: 'last reading (exp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 150,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);

    appCtxCol = MdlListColController(
      colKey: 'usage_export',
      colTitle: 'usage (exp.)',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 120,
      colWidgetType: PagColWidgetType.TEXT,
      align: 'right',
      useComma: true,
    );
    listController.listColControllerList.add(appCtxCol);
  }

  void _addTenantUsageColumns(MdlPagListController listController) {
    for (String meterType in meterTypeList) {
      MdlListColController appCtxCol = MdlListColController(
        colKey: 'usage_${meterType.toLowerCase()}',
        colTitle: 'usage_${meterType.toLowerCase()} ',
        includeColKeyAsFilter: false,
        showColumn: true,
        colWidth: 90,
        colWidgetType: PagColWidgetType.TEXT,
        align: 'right',
        useComma: true,
      );
      listController.listColControllerList.insert(0, appCtxCol);
    }

    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: ' ',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 35,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool showDetail = false;
        final tenantUsageSummary = item['tenant_usage_summary'];
        String? tenantUsageSummaryError = item['tenant_usage_summary_error'];

        if (tenantUsageSummaryError != null &&
            tenantUsageSummaryError.isNotEmpty) {
          tenantUsageSummaryError = tenantUsageSummaryError;
        } else {
          if (tenantUsageSummary != null && tenantUsageSummary.isNotEmpty) {
            final meterGroupUsageList =
                tenantUsageSummary['meter_group_usage_list'];
            if (meterGroupUsageList != null && meterGroupUsageList.isNotEmpty) {
              final meterGroupUsageSummary0 = meterGroupUsageList.first;
              if (meterGroupUsageSummary0 != null &&
                  meterGroupUsageSummary0.isNotEmpty) {
                final meterGroupUsageSummary =
                    meterGroupUsageSummary0['meter_group_usage_summary'];
                if (meterGroupUsageSummary != null &&
                    meterGroupUsageSummary.isNotEmpty) {
                  final meterUsageList =
                      meterGroupUsageSummary['meter_usage_list'];
                  if (meterUsageList != null && meterUsageList.isNotEmpty) {
                    final meterUsageList0 = meterUsageList.first;
                    if (meterUsageList0 != null && meterUsageList0.isNotEmpty) {
                      showDetail = true;
                    }
                  }
                }
              }
            }
          }
        }

        return Padding(
          padding: const EdgeInsets.only(right: 0),
          child: IconButton(
            tooltip: tenantUsageSummaryError != null &&
                    tenantUsageSummaryError.isNotEmpty
                ? tenantUsageSummaryError
                : showDetail
                    ? 'View tenant usage summary'
                    : 'No tenant usage summary available',
            icon: Icon(
              Symbols.pageview,
              color: tenantUsageSummaryError != null &&
                      tenantUsageSummaryError.isNotEmpty
                  ? Theme.of(context).colorScheme.error.withAlpha(200)
                  : showDetail
                      ? Theme.of(context).colorScheme.primary.withAlpha(200)
                      : Theme.of(context).hintColor.withAlpha(130),
            ),
            onPressed: !showDetail
                ? null
                : () {
                    List<Map<String, dynamic>> fieldList = [];
                    String displayNameKey = '';

                    DateTime fromDatetime =
                        DateTime.tryParse(_queryMap['from_timestamp'])!;
                    DateTime toDatetime =
                        DateTime.tryParse(_queryMap['to_timestamp'])!;

                    PagEmsTypeUsageCalc emsTypeUsageCalc = PagEmsTypeUsageCalc(
                      costDecimals: 2,
                      // gst: gst,
                      // typeRates: typeRates,
                      usageFactor: {
                        'E': 1.0,
                        'W': 1.0,
                        'B': 1.0,
                        'N': 1.0,
                        'G': 1.0
                      },
                      autoUsageSummary: item['tenant_usage_summary'],
                      // subTenantUsageSummary: subTenantListUsageSummary,
                      // manualUsageList: manualUsage,
                      // lineItemList: lineItems,
                      // billBarFromMonth: billBarFromMonth,
                      //use billed trending snapshot
                      // billedTrendingSnapShot: billedTrendingSnapShot,
                    );
                    emsTypeUsageCalc.doCalc(isForBilling: false);

                    xtShowModelBottomSheet(
                      context,
                      WgtPagTenantUsageSummary(
                        costDecimals: 2,
                        appConfig: widget.appConfig,
                        loggedInUser: loggedInUser!,
                        displayContextStr: '',
                        usageCalc: emsTypeUsageCalc,
                        isBillMode: false,
                        showRenderModeSwitch: true,
                        itemType: ItemType.meter_iwow,
                        isMonthly: false,
                        fromDatetime: fromDatetime,
                        toDatetime: toDatetime,
                        effectiveToDatetime: null,
                        tenantName: item['name'],
                        tenantLabel: item['label'],
                        tenantAccountId: item['account_number'],
                        tenantType: '',
                        tenantUsageSummary: tenantUsageSummary,
                        useMeterMultiplierFactor: true,
                        // subTenantListUsageSummary: subTenantListUsageSummary,
                        // manualUsages: manualUsage,
                        // lineItems: lineItems,
                        // excludeAutoUsage: _bill['exclude_auto_usage'] == 'true'
                        //     ? true
                        //     : false,
                        excludeAutoUsage: false,
                        // typeRates: typeRates,
                      ),
                      onClosed: () {},
                    );
                  },
          ),
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addViewBillColumn(MdlPagListController listController) {
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: 'Bill',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 45,
      showOnCard: true,
      rowOnCard: 2,
      rowOrder: 3,
      // align: 'right',
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool showDetail = true;
        return Padding(
          padding: EdgeInsets.only(
              right: 0, left: widget.isCompactFinder ? 30.0 : 0.0),
          child: InkWell(
            onTap: !showDetail
                ? null
                : () {
                    xtShowModelBottomSheet(
                      context,
                      WgtPagCompositeBillView(
                        costDecimals: 2,
                        appConfig: widget.appConfig,
                        loggedInUser: loggedInUser!,
                        listContextType: widget.listContextType,
                        billingRecIndexStr: item['id'],
                        defaultBillLcStatusStr: item['lc_status'],
                        modes: item['lc_status'] == 'released' ||
                                item['lc_status'] == 'pv'
                            ? const ['wgt', 'pdf']
                            : const ['wgt'],
                        genTypes: item['lc_status'] == 'released' ||
                                item['lc_status'] == 'pv'
                            ? const ['generated', 'released']
                            : const ['generated'],
                        onUpdate: () {
                          setState(() {
                            _itemUpdated = true;
                          });
                        },
                      ),
                      onClosed: () async {
                        // Map<String, dynamic> itemFindResult =
                        //     await _getItemList();
                        // widget.onResult?.call(itemFindResult);
                        if (_itemUpdated) {
                          setState(() {
                            _listContentRefreshKey = UniqueKey();
                            _itemUpdated = false;
                          });
                        }
                      },
                    );
                  },
            child: Icon(
              Symbols.request_quote,
              color: showDetail
                  ? Theme.of(context).colorScheme.primary.withAlpha(200)
                  : Theme.of(context).hintColor.withAlpha(130),
            ),
          ),
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addViewSoAColumn(MdlPagListController listController) {
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: 'SoA',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 45,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool showDetail = true;
        return Padding(
          padding: const EdgeInsets.only(right: 0),
          child: InkWell(
            onTap: !showDetail
                ? null
                : () {
                    xtShowModelBottomSheet(
                      context,
                      WgtTenantSoA2(
                        appConfig: widget.appConfig,
                        loggedInUser: loggedInUser!,
                        pagAppContext: widget.pagAppContext!,
                        tenantInfo: item,
                        view: widget.soaView,
                        aclResLabel: widget.aclResLabel,
                      ),
                      onClosed: () {},
                    );
                  },
            child: Icon(
              Symbols.contract,
              color: showDetail
                  ? Theme.of(context).colorScheme.primary.withAlpha(200)
                  : Theme.of(context).hintColor.withAlpha(130),
            ),
          ),
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addMatchPaymentColumn(MdlPagListController listController) {
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: 'Match',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 45,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        return WgtPaymentMatchOpItem(
          appConfig: widget.appConfig,
          loggedInUser: loggedInUser!,
          paymentMatchInfo: item,
          tenantInfo: {
            'tenant_id': item['tenant_id'],
            'tenant_name': item['tenant_name'],
            'tenant_label': item['tenant_label'],
          },
          regFresh: (doRefreshItem) {
            item['is_comm'] = doRefreshItem;
          },
          onUpdate: () {
            setState(() {
              _itemUpdated = true;
            });
          },
          onClosed: () async {
            if (_itemUpdated) {
              setState(() {
                _listContentRefreshKey = UniqueKey();
                _itemUpdated = false;
              });
            }
          },
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addDeviceHealthColumn(MdlPagListController listController) {
    PagDeviceCat? deviceCat = listController.itemTypeEnum;
    assert(deviceCat != null);

    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: ' ',
      includeColKeyAsFilter: false,
      showColumn: true,
      showOnCard: true,
      rowOnCard: 2,
      rowOrder: 3,
      colWidth: 35,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        return Padding(
          padding: const EdgeInsets.only(right: 0),
          child: IconButton(
            icon: Icon(Symbols.pageview,
                color: Theme.of(context).colorScheme.primary.withAlpha(200)),
            iconSize: 30,
            onPressed: () {
              xtShowModelBottomSheet(
                  context,
                  WgtFhDeviceHealth(
                    appConfig: widget.appConfig,
                    loggedInUser: loggedInUser!,
                    deviceCat: deviceCat!,
                    deviceInfo: item,
                  ),
                  onClosed: () {},
                  padding: const EdgeInsets.symmetric(
                      horizontal: 13.0, vertical: 3));
            },
          ),
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _addBillCompilationColumn(MdlPagListController listController) {
    MdlListColController appCtxCol = MdlListColController(
      colKey: 'detail',
      colTitle: 'Comp',
      includeColKeyAsFilter: false,
      showColumn: true,
      colWidth: 50,
      colWidgetType: PagColWidgetType.CUSTOM,
      getCustomWidget: (item, fullList) {
        bool showDetail = true;
        return Padding(
          padding: const EdgeInsets.only(right: 0),
          child: InkWell(
            onTap: !showDetail
                ? null
                : () {
                    xtShowModelBottomSheet(
                      context,
                      WgtBillCompilation(
                        appConfig: widget.appConfig,
                        loggedInUser: loggedInUser!,
                        pagAppContext: widget.pagAppContext!,
                        scopeType: _selectedListController!.itemTypeEnum,
                        scopeInfo: item,
                      ),
                      onClosed: () {},
                    );
                  },
            child: Icon(
              Symbols.contract,
              color: showDetail
                  ? Theme.of(context).colorScheme.primary.withAlpha(200)
                  : Theme.of(context).hintColor.withAlpha(130),
            ),
          ),
        );
      },
    );
    listController.listColControllerList.insert(0, appCtxCol);
  }

  void _updateCustomize() {
    if (_selectedListController == null) {
      return;
    }
    dynamic listCustmize = readFromSharedPref(widget.prefKey);
    Map<String, dynamic> colCustomize = json.decode(listCustmize ?? '{}');

    for (MdlListColController item
        in _selectedListController?.listColControllerList ?? []) {
      if (colCustomize.containsKey(item.colKey)) {
        item.showColumn = colCustomize[item.colKey];
      }
    }
  }

  String _getListPrefix() {
    String prefix = widget.itemKind.name.toLowerCase();

    if (widget.itemTypeEnum != null) {
      prefix += '_${widget.itemTypeEnum}'.toLowerCase();
    } else if (_selectedListController != null &&
        _selectedListController!.itemTypeEnum != null) {
      prefix +=
          '_${_selectedListController!.itemTypeEnum}'.toString().toLowerCase();
    }

    prefix += '_${widget.listContextType.name}';

    if (_queryMap['from_timestamp'] != null) {
      String filenameSafeFromTimestamp =
          getFilenameSafeDateTimeStrFromDateTimeStr(
              _queryMap['from_timestamp']);
      prefix += '_$filenameSafeFromTimestamp';
    }
    if (_queryMap['to_timestamp'] != null) {
      String filenameSafeToTimestamp =
          getFilenameSafeDateTimeStrFromDateTimeStr(_queryMap['to_timestamp']);
      prefix += '_$filenameSafeToTimestamp';
    }
    return prefix;
  }

  @override
  void initState() {
    super.initState();
    loggedInUser =
        Provider.of<PagUserProvider>(context, listen: false).currentUser;
    // _finderRefreshKey = UniqueKey();
    bool isAtProjectLevel =
        loggedInUser!.selectedScope.isAtScopeType(PagScopeType.project);
    bool isAdmin = loggedInUser!.selectedRole?.isAdmin() ?? false;
    _legacyIsEditableByAcl = isAdmin || isAtProjectLevel;

    if (widget.listController != null) {
      _selectedListController = widget.listController;
    }

    _sortBy = widget.sortBy;
    _sortOrder = widget.sortOrder;

    initialFilterMap.clear();
    initialFilterMap.addAll(widget.initialFilterMap);
    _isInitialValueMutable = widget.isInitialValueMutable;
    _initialFilterGroupType = widget.initialFilterGroupType;

    if (widget.itemKind == PagItemKind.meterGroup) {
      initialFilterMap['service_type'] = MeterGroupServiceType.ems.value;
      if (widget.pagAppContext == appCtxEvs) {
        initialFilterMap['service_type'] = MeterGroupServiceType.evs.value;
      }

      _isInitialValueMutable = false;
      _initialFilterGroupType = PagFilterGroupType.spec;
    }
  }

  @override
  void didUpdateWidget(covariant WgtListSearchItemFlexi oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.refreshCurrentSearchKey == null ||
        widget.refreshCurrentSearchKey == oldWidget.refreshCurrentSearchKey) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _queryMap.isEmpty) return;

      try {
        await _getItemList(isRefresh: true);
      } catch (e) {
        dev.log('Error refreshing current item search: $e');
        if (mounted) {
          widget.onResult?.call({
            'error': 'Error refreshing item information',
            'is_refresh': true,
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.finderRefreshKey != null) {
      if (_finderRefreshKey != widget.finderRefreshKey) {
        _finderRefreshKey = widget.finderRefreshKey;
        // Future.delayed(const Duration(milliseconds: 100), () async {
        //   await _getListInfo();
        // });
        _resetFinder();
      }
    }

    if (_listContentRefreshKey != null) {
      if (_listContentRefreshKey != _listKey) {
        _listKey = _listContentRefreshKey;
        Future.delayed(const Duration(milliseconds: 100), () async {
          await _getItemList();
        });
      }
    }

    if (_failedPullListInfo > 3) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              getErrorTextPrompt(
                  context: context, errorText: 'Error getting list info'),
            ],
          ),
        ],
      );
    }

    bool fetchListInfo = _failedPullListInfo <= 3 &&
        _listControllerList.isEmpty &&
        !_isFetchingListInfo;

    if (widget.listController != null) {
      fetchListInfo = false;
      _selectedListController = widget.listController;
      _addPagAppContextColumns(_selectedListController!);
    }

    return SingleChildScrollView(
      // put the result widget as part of the loading widget
      // to avoid additional rebuild
      child: Column(
        children: [
          fetchListInfo
              ? FutureBuilder(
                  future: _getListInfo(),
                  builder: (context, snapshot) {
                    switch (snapshot.connectionState) {
                      case ConnectionState.waiting:
                        dev.log('getListInfo ...');

                        return const SizedBox(
                          height: 130,
                          // width: 130,
                          child: Center(child: WgtPagWait()),
                        );
                      default:
                        if (snapshot.hasError) {
                          dev.log(snapshot.error.toString());

                          return getErrorTextPrompt(
                              context: context, errorText: 'Serivce Error');
                        } else {
                          dev.log('FutureBuilder -> getCompletedWidget');

                          return getCompletedWidget();
                        }
                    }
                  })
              : getCompletedWidget(),
        ],
      ),
    );
  }

  Widget getCompletedWidget() {
    // assert(_selectedListController != null);
    if (widget.listController != null) {
      _selectedListController = widget.listController;
    }

    final controller = _selectedListController;
    if (controller == null) return Container();

    if (_isLandlordSoa && widget.itemKind == PagItemKind.finance &&
        ((initialFilterMap['tenant_name']?.toString().trim() ?? '').isEmpty ||
            !controller.listColControllerList.any(
              (column) => column.colKey == 'tenant_name',
            ))) {
      return getErrorTextPrompt(
        context: context,
        errorText: 'Unable to open SoA: the tenant filter is unavailable.',
      );
    }

    if (widget.listContextType == PagListContextType.infoTp) {
      _isInitialValueMutable = false;
    }

    return Column(
      children: [
        // verticalSpaceTiny,
        // if (_selectedListController != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            getAddItemButton(),
            Flexible(
              child: Offstage(
                offstage: !widget.showFinder,
                child: WgtPagItemFinderFlexi2(
                  key: _finderRefreshKey, //_listContentRefreshKey,
                  enableSearch: widget.enableSearch,
                  initialNoR: widget.initialNoR,
                  loadOnInit: widget.loadOnInit,
                  width: widget.width,
                  widthOffset: widget.widthOffset,
                  loggedInUser: loggedInUser!,
                  appConfig: widget.appConfig,
                  projectId: loggedInUser!.selectedScope.projectProfile!.id,
                  itemKind: widget.itemKind,
                  itemType: _selectedListController!.itemTypeEnum,
                  listContextType: widget.listContextType,
                  listController: _selectedListController!,
                  selectedItemInfoList: widget.selectedItemInfoList,
                  isCompactMode: widget.isCompactFinder,
                  isSingleItemMode: widget.isSingleItemMode,
                  meterTypeList: meterTypeList,
                  // right padding as clerance for context menu
                  sidePadding: const EdgeInsets.only(left: 0, right: 60),
                  showTimeRangePicker: widget.showTimeRangePicker,
                  timeRangePickerWidget: widget.timeRangePickerWidget,
                  maxDurationDays:
                      widget.listContextType == PagListContextType.usage
                      ? 1100
                      : null,
                  initialFilterMap: initialFilterMap,
                  initialFilterGroupType: _initialFilterGroupType,
                  isInitialValueMutable: _isInitialValueMutable,
                  allowFlexiLabel: widget.allowFlexiLabel,
                  hint: widget.hint,
                  additionalQuery: widget.additionalQuery,
                  sortBy: _sortBy,
                  sortOrder: _sortOrder,
                  aclResLabel: widget.aclResLabel,
                  aclListOperation: widget.aclListOperation,
                  onSearching: () {
                    setState(() {
                      _isFetchingItemList = true;
                    });
                    widget.onSearching?.call();
                  },
                  onClearSearch: () {
                    widget.onSearching?.call();
                    _resetFinder();
                  },
                  onModified: () {
                    widget.onSearching?.call();
                    _resetFinder();
                  },
                  onResult: (Map<String, dynamic> itemFindResult) {
                    if (itemFindResult['error'] != null) {
                      setState(() {
                        _isFetchingItemList = false;
                        _errorText = itemFindResult['error'];
                      });
                      return;
                    }
                    _errorText = '';

                    if (_listControllerList.isEmpty) {
                      final configs = itemFindResult['list_config'];
                      if (configs == null && widget.listController == null) {
                        setState(() {
                          _isFetchingItemList = false;
                          _errorText = 'Failed to get list config';
                        });
                        return;
                      }

                      for (var config in configs ?? const []) {
                        _listControllerList.add(
                          MdlPagListController.fromJson(
                            config,
                            currentPortalType: widget.appConfig.portalType,
                            currentScopeType: loggedInUser!.selectedScope
                                .getScopeType(),
                          ),
                        );
                      }
                    }

                  if (_currentPage == 1) {
                    _totalItemCount = itemFindResult['count'];
                  }
                  _entityItems.clear();
                  _entityItems.addAll(itemFindResult['item_list']);

                  setState(() {
                    _totalItemCount = itemFindResult['count'];

                      // copy the query map from the item finder
                      _queryMap = Map<String, dynamic>.from(
                        itemFindResult['query_map'],
                      );
                      _paneResultKey = UniqueKey();
                      _currentPage =
                          int.tryParse(
                            _queryMap['current_page']?.toString() ?? '',
                          ) ??
                          1;
                      _sortBy = _queryMap['sort_by']?.toString();
                      _sortOrder = _queryMap['sort_order']?.toString();

                    _maxRowsPerPage =
                        int.parse(_queryMap['max_rows_per_page'] ?? '20');

                    if (_totalItemCount == 0) {
                      _showEmptyResult = true;
                    } else {
                      _showEmptyResult = false;
                    }
                    _isFetchingItemList = false;
                  });

                  setState(() {
                    _isFetchingItemList = false;
                  });

                    widget.onResult?.call({
                      ...itemFindResult,
                      'query_map': Map<String, dynamic>.from(_queryMap),
                    });
                  },
                ),
              ),
            ),
          ],
        ),
        verticalSpaceTiny,
        _isFetchingItemList
            ? const WgtPagWait()
            : _errorText.isNotEmpty
            ? getErrorTextPrompt(context: context, errorText: _errorText)
            : _entityItems.isEmpty
            ? _queryMap.isEmpty
                  ? Container()
                  : getEmptyResultPrompt(
                      context: context,
                      emptyResultText: 'No result found',
                    )
            : getResultList(),
      ],
    );
  }

  Widget getAddItemButton() {
    if (context.isPhone && widget.createItemBuilder == null) {
      return Container();
    }
    if (widget.appConfig.portalType != PagPortalType.pagConsole) {
      return Container();
    }
    if (widget.listContextType == PagListContextType.infoTp) {
      return Container();
    }
    if (widget.listContextType == PagListContextType.usage) {
      return Container();
    }
    if (widget.listContextType == PagListContextType.billCompilation) {
      return Container();
    }
    if (widget.listContextType == PagListContextType.rolePermAssignment) {
      return Container();
    }
    if (widget.listContextType == PagListContextType.linkAssetOp) {
      return Container();
    }
    if (widget.pagAppContext == appCtxFh) {
      return Container();
    }

    if (!isCreatableByAcl) {
      if (loggedInUser?.selectedScope.projectProfile?.name == 'sp_pdm' &&
          (widget.itemKind == PagItemKind.device || widget.itemKind == PagItemKind.scope)) {
        return const SizedBox.shrink();
      }
      return IconButton(
        tooltip: 'No create access',
        onPressed: null,
        icon: Icon(
          Icons.add,
          color: Theme.of(context).hintColor.withAlpha(130),
        ),
      );
    }

    Color buttonColor = Theme.of(context).colorScheme.primary;

    final createItemBuilder = widget.createItemBuilder;
    if (createItemBuilder != null) {
      return IconButton(
        tooltip: 'Create ${widget.itemKind.name}',
        icon: Icon(Icons.add, color: buttonColor),
        onPressed: () {
          bool itemCreated = false;
          xtShowModelBottomSheet(
            context,
            createItemBuilder(() => itemCreated = true),
            onClosed: () {
              if (!mounted || !itemCreated) return;
              setState(() {
                _listContentRefreshKey = UniqueKey();
              });
            },
          );
        },
      );
    }

    if (widget.itemKind == PagItemKind.tenant ||
        widget.itemKind == PagItemKind.finance ||
        widget.listContextType == PagListContextType.billCompilation ||
        (widget.pagAppContext == appCtxEms &&
            widget.itemKind == PagItemKind.device) ||
        (widget.listContextType == PagListContextType.rolePermAssignment)) {
      return Padding(
        padding: const EdgeInsets.only(right: 10),
        child: IconButton(
            onPressed: null, icon: const Icon(Symbols.add), color: buttonColor),
      );
    }

    return IconButton(
      onPressed: () {
        switch (widget.itemKind) {
          case PagItemKind.device:
            xtShowModelBottomSheet(
              context,
              WgtCreateDevice(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                itemTypeEnum: _selectedListController?.itemTypeEnum,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.role:
            xtShowModelBottomSheet(
              context,
              WgtCreateRole(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.user:
            xtShowModelBottomSheet(
              context,
              WgtCreateUser2(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.scope:
            xtShowModelBottomSheet(
              context,
              WgtCreateScope(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                itemTypeEnum: _selectedListController?.itemTypeEnum,
                onScopeTreeUpdate: widget.onScopeTreeUpdate,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.meterGroup:
            xtShowModelBottomSheet(
              context,
              WgtCreateMeterGroup(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                serviceType: MeterGroupServiceType.ems,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.tariff:
            xtShowModelBottomSheet(
              context,
              WgtCreateTariffItem(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                itemTypeEnum: _selectedListController?.itemTypeEnum,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.org:
            xtShowModelBottomSheet(
              context,
              WgtCreateOrg(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                itemTypeEnum: _selectedListController?.itemTypeEnum,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.resourceType:
            xtShowModelBottomSheet(
              context,
              WgtCreateResourceType(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.acl:
            xtShowModelBottomSheet(
              context,
              WgtCreateAclItem(
                appConfig: widget.appConfig,
                loggedInUser: loggedInUser!,
                itemTypeEnum: _selectedListController?.itemTypeEnum,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
            break;
          case PagItemKind.bill:
            xtShowModelBottomSheet(
              context,
              WgtCreatePagCompositeBill(
                appConfig: widget.appConfig,
                pagAppContext: widget.pagAppContext!,
                loggedInUser: loggedInUser!,
                onCreated: () {
                  setState(() {
                    _itemUpdated = true;
                  });
                },
              ),
              onClosed: () async {
                if (_itemUpdated) {
                  setState(() {
                    _listContentRefreshKey = UniqueKey();
                    _itemUpdated = false;
                  });
                }
              },
            );
          default:
            break;
        }
      },
      icon: Icon(Icons.add, color: buttonColor),
    );
  }

  Widget getResultList() {
    if (!widget.showList) {
      return Container();
    }
    if (_selectedListController == null) {
      return getErrorTextPrompt(
          context: context, errorText: 'List Controller not found');
    }

    if (widget.enablePaneModeSwitcher &&
        (widget.getPaneWidget == null /*|| widget.getSwitcher == null*/)) {
      return Container();
    }

    // if (widget.finderRefreshKey != null) {
    //   return Container();
    // }
    if (widget.itemKind == PagItemKind.device &&
        widget.itemTypeListStr == 'meter' &&
        widget.listContextType == PagListContextType.usage) {
      if (_queryMap['filter_value_info']?['meter_type'] == 'SE1') {
        // remove from list col controller in list controller, the usage_first_reading_timestamp, usage_last_reading_timestamp, usage_first_reading_value, usage_last_reading_value, usage
        _selectedListController?.listColControllerList.removeWhere(
            (colController) =>
                // colController.colKey == 'usage_first_reading_timestamp' ||
                // colController.colKey == 'usage_last_reading_timestamp' ||
                colController.colKey == 'usage_first_reading_value' ||
                colController.colKey == 'usage_last_reading_value' ||
                colController.colKey == 'usage');

        // add in usage_first_reading_value_import, usage_last_reading_value_import, usage_import
        if (!_meterUsageSeColumnExists) {
          _addMeterUsageColumnSE(_selectedListController!);
          _meterUsageSeColumnExists = true;
        }
      }
    }

    final columnPrefKey =
        widget.aclResLabel == null || widget.aclResLabel!.trim().isEmpty
            ? ''
            : getListColumnPrefKey(
                aclResLabel: widget.aclResLabel!,
                itemKind: widget.itemKind,
                itemType: _selectedListController!.itemTypeEnum,
                listContextType: widget.listContextType,
              );

    // Tenant Bill handles its own responsive table and cards in the same list.
    final tenantBills = isTenantBillList(
      widget.appConfig.portalType,
      widget.itemKind,
      widget.listContextType,
    );
    final pane = WgtListPane(
      key: _paneResultKey,
      appConfig: widget.appConfig,
      projectId: loggedInUser!.selectedScope.projectProfile!.id,
      itemKind: widget.itemKind,
      enablePaneModeSwitcher: widget.enablePaneModeSwitcher,
      initialItemList: _entityItems,
      rowLeadingBuilder: widget.rowLeadingBuilder,
      onSearching: () => widget.onSearching?.call(),
      listContextType: widget.listContextType,
      queryMap: _queryMap,
      displayMode: widget.isCompactFinder && !tenantBills ? 'card' : 'table',
      totalItemCount: _totalItemCount,
      listController: _selectedListController!,
      getPaneWidget: widget.getPaneWidget,
      getSwitcher: widget.getSwitcher ?? getPaneModeSwitcher,
      sectionName: columnPrefKey,
      paneHeight: widget.paneHeight,
      itemType: widget.itemTypeEnum ?? widget.listController?.itemTypeEnum,
      listPrefix: _getListPrefix(),
      aclResLabel: widget.aclResLabel,
      aclListOperation: widget.aclListOperation,
      allowColumnCustomization: _allowColumnCustomization,
      onResult: (Map<String, dynamic> result) {
        if (result['query_map'] is Map) {
          _queryMap = Map<String, dynamic>.from(result['query_map']);
          _currentPage =
              int.tryParse(_queryMap['current_page']?.toString() ?? '') ??
              1;
          _sortBy = _queryMap['sort_by']?.toString();
          _sortOrder = _queryMap['sort_order']?.toString();
        }
        widget.onResult?.call(result);
      },
    );
    if (tenantBills) return pane;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.only(left: 0, right: 60),
        child: pane,
      ),
    );
  }

  Widget getPaneModeSwitcher(
    Map<String, dynamic> item,
    List<Map<String, dynamic>> fullList,
    Function onPressed,
  ) {
    return InkWell(
      child: Icon(
        Symbols.pageview,
        color: Theme.of(context).colorScheme.primary.withAlpha(200),
      ),
      onTap: () {
        onPressed(item, fullList);
      },
    );
  }
}
