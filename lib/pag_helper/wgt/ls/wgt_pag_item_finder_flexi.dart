import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/comm/comm_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_finance.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_org.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_building_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_profile.dart';
import 'package:buff_helper/pag_helper/wgt/cam/wgt_code_scanner2.dart';
import 'package:buff_helper/pag_helper/wgt/datetime/wgt_date_range_picker_monthly.dart';
import 'package:buff_helper/xt_ui/wdgt/show_model_bottom_sheet.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';

import '../../../pagrid_helper/comm_helper/local_storage.dart';
import '../../../up_helper/enum/enum_acl.dart';
import '../../../util/date_time_util.dart';
import '../../../xt_ui/wdgt/dropdown/wgt_dropdown_selector.dart';
import '../../../xt_ui/wdgt/get_collapsed_bar.dart';
import '../../../xt_ui/wdgt/info/get_error_text_prompt.dart';
import '../../../xt_ui/xt_helpers.dart';
import '../../comm/comm_list.dart';
import '../../comm/comm_pref.dart';
import '../../def_helper/dh_acl.dart';
import '../../def_helper/dh_device.dart';
import '../../def_helper/dh_pag_tariff.dart';
import '../../model/mdl_pag_user.dart';
import '../../model/scope/mdl_pag_scope_profile.dart';
import '../wgt_custom_pin.dart';
import 'wgt_finder_field_input.dart';
import '../wgt_input_dropdown.dart';

class WgtPagItemFinderFlexi extends StatefulWidget {
  const WgtPagItemFinderFlexi({
    super.key,
    required this.loggedInUser,
    required this.appConfig,
    required this.itemKind,
    required this.itemType,
    required this.listController,
    required this.listContextType,
    required this.onResult,
    this.selectedItemInfoList,
    this.meterTypeList = const [],
    this.sectionName = '',
    this.panelName = '',
    this.panelTitle = '',
    this.width,
    this.onModified,
    this.onSearching,
    this.onClearSearch,
    this.identifySingleItem = false,
    this.getCountOnly = false,
    this.showTimeRangePicker = false,
    this.timeRangePickerWidget,
    this.initialType,
    this.initialNoR,
    this.iniShowPanel,
    this.onShowPanel,
    this.sidePadding = EdgeInsets.zero,
    this.onLabelSelected,
    this.onCustomizeSet,
    this.validator,
    this.isCompactMode = false,
    this.isSingleItemMode = false,
    this.initialFilterMap = const {},
    this.initialFilterGroupType,
    this.isInitialValueMutable = false,
    this.allowFlexiLabel = false,
    this.hint,
    this.widthOffset = 0.0,
    this.additionalQuery = const {},
    this.maxDurationDays,
    this.sortBy,
    this.sortOrder,
    this.isScopeProvider = false,
    this.onScopeChanged,
    this.prevailingScopeProfile,
    this.enableSearch = true,
    this.autoCascadeScopeFilter = true,
    this.loadOnInit = false,
    this.aclResLabel,
    this.aclListOperation = AclOperation.read,
    this.useServerPinPreference = false,
    this.projectId,
  });

  final MdlPagUser loggedInUser;
  final MdlPagAppConfig appConfig;
  final PagItemKind itemKind;
  final dynamic itemType;
  final MdlPagListController listController;
  final PagListContextType listContextType;
  final List<String> meterTypeList;
  final String sectionName;
  final String panelName;
  final String panelTitle;
  final List<Map<String, dynamic>>? selectedItemInfoList;
  final void Function()? onModified;
  final void Function()? onSearching;
  final void Function(Map<String, dynamic> itemFindResult) onResult;
  final void Function()? onClearSearch;
  final double? width;
  final bool identifySingleItem;
  final bool getCountOnly;
  final bool showTimeRangePicker;
  final Widget? timeRangePickerWidget;
  final String? initialType;
  final int? initialNoR;
  final bool? iniShowPanel;
  final Function? onShowPanel;
  final EdgeInsets sidePadding;
  final void Function(String)? onLabelSelected;
  final void Function()? onCustomizeSet;
  final String? Function(String)? validator;
  final bool isCompactMode;
  final bool isSingleItemMode;
  final Map<String, dynamic> initialFilterMap;
  final PagFilterGroupType? initialFilterGroupType;
  final bool isInitialValueMutable;
  final bool allowFlexiLabel;
  final String? hint;
  final double widthOffset;
  final Map<String, dynamic> additionalQuery;
  final int? maxDurationDays;
  final String? sortBy;
  final String? sortOrder;
  final bool isScopeProvider;
  final bool enableSearch;
  final bool autoCascadeScopeFilter;
  final bool loadOnInit;
  final String? aclResLabel;
  final AclOperation aclListOperation;
  final bool useServerPinPreference;
  final int? projectId;
  final MdlPagScopeProfile? prevailingScopeProfile;
  final void Function(MdlPagSiteGroupProfile?, MdlPagSiteProfile?,
      MdlPagBuildingProfile?, MdlPagLocationGroupProfile?)? onScopeChanged;

  @override
  State<WgtPagItemFinderFlexi> createState() => _WgtPagItemFinderFlexiState();
}

class _WgtPagItemFinderFlexiState extends State<WgtPagItemFinderFlexi> {
  bool _isPhone = false;

  bool _isCompactMode = false;

  int _filterCount = 0;

  late final String listName;
  late final String itemTypeStr;
  BoxDecoration? blockDecoration;

  late DateTime _lastLoadingTime;
  DateTime? _lastRequestTime;
  String _errorText = '';

  bool _isFullPanel = false;
  bool _showPanel = false;

  late final MdlPagListController _listController;

  final TextEditingController _numberOfRecordsController =
      TextEditingController();

  final _defaultNorCap = 20;
  final _rowsPerPage = [20, 50, 100];
  int _selectedRowsPerPage = 20;
  int _currentPage = 1;
  final _norCap = 300;

  bool _isCustSet = false;

  bool _isLoadingPinPreference = false;
  int _pinPreferenceRevision = 0;
  int _pinPreferenceLoadSequence = 0;
  Timer? _pinPreferenceSaveTimer;
  bool _isSavingPinPreference = false;
  bool _pinPreferenceSavePending = false;

  late TextStyle _dropDownListTextStyle;
  late TextStyle _dropDownListHintStyle;
  late Widget _dropDownUnderline;

  late bool _enableSearch;
  bool _isSearching = false;
  bool _isLoaded = false;

  bool _filterListPulled = false;

  MdlPagSiteGroupProfile? _selectedSiteGroupProfile;
  MdlPagSiteProfile? _selectedSiteProfile;
  MdlPagBuildingProfile? _selectedBuildingProfile;
  MdlPagLocationGroupProfile? _selectedLocationGroupProfile;

  MdlListColController? _selectedSiteGroupColController;
  MdlListColController? _selectedSiteColController;
  MdlListColController? _selectedBuildingColController;
  MdlListColController? _selectedLocationGroupColController;

  final TextEditingController siteGroupController = TextEditingController();
  final TextEditingController siteController = TextEditingController();
  final TextEditingController buildingController = TextEditingController();
  final TextEditingController locationGroupController = TextEditingController();

  UniqueKey? _timePickerKey;
  DateTime? _selectedFromDate;
  DateTime? _selectedToDate;
  bool _customDateRangeSelected = false;
  bool _isMTD = false;
  DateTime? _pickedMonth;

  String? _defaultItemIdValidator(String idStr) {
    if (idStr.isEmpty) {
      return 'Item ID cannot be empty';
    }
    if (idStr.length < 8) {
      return 'Item ID must be at least 8 characters';
    }
    // alphanumeric only, 8-21
    if (!RegExp(r'^[a-zA-Z0-9]{8,21}$').hasMatch(idStr)) {
      return 'alphanumeric, length 8-21';
    }

    return null;
  }

  Future<dynamic> _getItemList() async {
    if (_isSearching) {
      return null;
    }

    setState(() {
      _isSearching = true;
      _isLoaded = false;
      _errorText = '';
      _enableSearch = false;
    });

    widget.onSearching?.call();

    Map<String, dynamic> result = {};

    // this query map will be passed on to ls_item_flexi
    // when query with sort or page
    Map<String, dynamic> queryMap = {
      'scope': widget.loggedInUser.selectedScope.toScopeMap(),
      'item_kind': widget.itemKind.value,
      'item_type': itemTypeStr,
      'max_rows_per_page': '$_selectedRowsPerPage',
      'current_page': '$_currentPage',
      'sort_by': widget.sortBy,
      'sort_order': widget.sortOrder,
      'get_count_only': widget.getCountOnly ? 'true' : 'false',
      'list_context_type': widget.listContextType.name,
      'allow_flexi_label': widget.allowFlexiLabel ? 'true' : 'false',
    };

    if (widget.listContextType == PagListContextType.soa) {
      // queryMap['sort_by'] = 'entry_timestamp';
    }

    if (widget.selectedItemInfoList != null) {
      queryMap['selected_item_info_list'] = widget.selectedItemInfoList;
    }

    if (widget.listContextType == PagListContextType.usage) {
      queryMap['meter_type_list'] = widget.meterTypeList;
    }

    if (_selectedFromDate != null) {
      _genAlignedFromTo(_selectedFromDate, _selectedToDate);

      queryMap['from_timestamp'] = _selectedFromDate!.toIso8601String();
      queryMap['to_timestamp'] = _selectedToDate!.toIso8601String();
      // queryMap['is_mtd'] = '$_isMTD';
      queryMap['is_monthly'] =
          (_pickedMonth == null || _isMTD) ? 'false' : 'true';
    }

    Map<String, dynamic> filterValueInfo = widget.listController.getFilterMap(
      getFilterValueKey: (MdlListColController colController) {
        if (colController.filterGroupType == PagFilterGroupType.spec ||
            colController.filterGroupType == PagFilterGroupType.status) {
          return "value";
        }

        // Exclude location filter for jobType items
        // scope visibility is controlled by acl and job panel
        if (widget.itemKind == PagItemKind.jobType) {
          if (colController.filterGroupType == PagFilterGroupType.location) {
            return "mark_to_exclude";
          }
        }

        return "label";
      },
    );
    queryMap['filter_value_info'] = filterValueInfo;

    if (widget.listController.isNotEmpty) {
      queryMap['list_info'] = widget.listController.toJson();
    }

    queryMap.addAll(widget.additionalQuery);

    if (widget.itemKind == PagItemKind.jobType) {
      queryMap['acl_filter_operation'] = 'create';
    }

    // AclTarget aclTarget = getAclTargetFromItemType(widget.itemType);

    try {
      result = await fetchItemList2(
        widget.appConfig,
        queryMap,
        MdlPagSvcClaim2(
          username: widget.loggedInUser.username,
          userId: widget.loggedInUser.id,
          roleId: widget.loggedInUser.selectedRole?.id,
          roleName: widget.loggedInUser.selectedRole?.name,
          roleLabel: widget.loggedInUser.selectedRole?.label,
          userScope: widget.loggedInUser.selectedScope.toScopeMap(),
          permRequestList: [
            {
              'res_label': widget.aclResLabel ?? itemTypeStr,
              'operation': widget.aclListOperation.name,
            }
          ],
        ),
        loggedInUser: widget.loggedInUser,
      );

      if (result['error'] != null) {
        throw Exception(result['error']);
      }

      var itemList = result['item_list'];
      if (itemList == null) {
        throw Exception('Failed to get item list');
      }

      if (widget.isSingleItemMode) {
        if (itemList.length > 1) {
          _errorText = 'More than one items found';
          result = {'error': _errorText};
        }
      }

      _isLoaded = true;

      return result;
    } catch (e) {
      dev.log(e.toString());

      widget.onResult({'error': 'Error getting item list'});
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _enableSearch = _enableSearchButton();
        });
      }
    }
  }

  void _genAlignedFromTo(DateTime? from, DateTime? to) {
    if (from == null || to == null) return;

    _selectedFromDate = DateTime(from.year, from.month, from.day);
    // _selectedToDate = DateTime(to.year, to.month, to.day, 23, 59, 59);
    // _selectedToDate = _selectedToDate!.add(const Duration(seconds: 1));
    _selectedToDate = DateTime(to.year, to.month, to.day, 0, 0, 0);
  }

  // get value list to populate input dropdown
  Future<dynamic> _getFilterValueList(
      MdlListColController listColController) async {
    Map<String, dynamic> queryMap = {
      'scope': widget.loggedInUser.selectedScope.toScopeMap(),
      'item_kind': widget.itemKind.value,
      'item_type': itemTypeStr,
    };
    try {
      var result = await getFilterValueList(
        widget.appConfig,
        widget.loggedInUser,
        queryMap,
        MdlPagSvcClaim(
          username: widget.loggedInUser.username,
          userId: widget.loggedInUser.id,
          scope: '',
          target: '',
          operation: '',
        ),
      );
      if (result['filter_value_list'] == null) {
        throw Exception('Failed to get filter value list');
      }

      listColController.valueList?.clear();
      for (var item in result['filter_value_list']) {
        listColController.valueList?.add(item);
      }
      if (listColController.valueList!.length == 1 &&
          (widget.autoCascadeScopeFilter ||
              listColController.filterGroupType !=
                  PagFilterGroupType.location)) {
        Map<String, dynamic> value = listColController.valueList![0];
        listColController.filterValue = value;
      } else if (!widget.autoCascadeScopeFilter &&
          listColController.filterGroupType == PagFilterGroupType.location) {
        _clearAutoSelectedScopeFilter(listColController);
      }
    } catch (e) {
      dev.log('Error getting filter value list: $e');
      // rethrow;
    } finally {
      if (mounted) {
        setState(() {
          _filterListPulled = true;
          _enableSearch = _enableSearchButton();
        });
      }
    }

    return null;
  }

  bool _enableSearchButton() {
    if (widget.enableSearch == false) {
      return false;
    }

    if (widget.identifySingleItem) {
      return widget.listController.isIdentifierSet();
    }

    if (_isSearching) {
      return false;
    }

    if (widget.listContextType == PagListContextType.usage) {
      if (_selectedFromDate == null || _selectedToDate == null) {
        return false;
      }
    }

    // search in list controller, if any col controller has contextRequiredOnLsList,
    // then check if the context is in the list, if so, then check if the filterValue is set, if not, then disable search
    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      if (colController.contextRequiredOnLsList != null &&
          colController.contextRequiredOnLsList!.isNotEmpty) {
        for (String context in colController.contextRequiredOnLsList!) {
          if (context == widget.listContextType.name) {
            if (colController.filterValue == null) {
              return false;
            }
          }
        }
      }
    }

    return true;
  }

  void _clearSearch() {
    setState(() {
      _listController.clearFilter();

      // if (widget.fixedItemName != null) {
      //   _itemName = widget.fixedItemName;
      // }
      // if (widget.fixedItemLabel != null) {
      //   _itemLabel = widget.fixedItemLabel;
      // }
      _selectedFromDate = null;
      _selectedToDate = null;

      _isLoaded = false;
      _currentPage = 1;
      _errorText = '';
      _numberOfRecordsController.clear();

      _onClearSiteGroup();

      // set initial filter values if any
      String initialValue = '';
      for (var colController in widget.listController.listColControllerList) {
        for (var entry in widget.initialFilterMap.entries) {
          if (entry.key == colController.colKey) {
            initialValue = entry.value.toString();
            colController.filterValue = {
              'value': initialValue,
              'label': initialValue
            };
            break;
          }
        }
      }

      _enableSearch = _enableSearchButton();
    });

    widget.onClearSearch?.call();
    widget.onModified?.call();
  }

  void _clearResult() {
    widget.onModified?.call();
  }

  void _saveCustomize() {
    if (_usesServerPinPreference) {
      _pinPreferenceSaveTimer?.cancel();
      _pinPreferenceSaveTimer =
          Timer(const Duration(milliseconds: 350), _saveServerPinPreference);
      widget.onCustomizeSet?.call();
      return;
    }

    Map<String, dynamic> colCustomize = {};

    for (MdlListColController item
        in widget.listController.listColControllerList) {
      colCustomize['${listName}_${item.colKey}_pinned'] = item.pinned;
    }

    saveToSharedPref(listName, colCustomize);
    widget.onCustomizeSet?.call();
  }

  void _loadCustomize() {
    dynamic listCustmize = readFromSharedPref(listName);
    Map<String, dynamic> colCustomize = json.decode(listCustmize ?? '{}');

    for (var item in widget.listController.listColControllerList) {
      String key = '${listName}_${item.colKey}';
      if (colCustomize['${key}_pinned'] != null) {
        item.pinned = colCustomize['${key}_pinned'] ?? false;
      }
    }
  }

  bool get _usesServerPinPreference =>
      widget.useServerPinPreference &&
      widget.projectId != null &&
      widget.aclResLabel != null &&
      widget.aclResLabel!.trim().isNotEmpty;

  String get _finderPinPrefKey => getFinderPinPrefKey(
        aclResLabel: widget.aclResLabel!,
        itemKind: widget.itemKind,
        itemType: widget.itemType,
        listContextType: widget.listContextType,
      );

  Map<String, bool> _currentPinValues() {
    return {
      for (final column in widget.listController.listColControllerList)
        column.colKey: column.pinned,
    };
  }

  Future<void> _loadServerPinPreference() async {
    final loadSequence = ++_pinPreferenceLoadSequence;
    final controller = widget.listController;
    final defaults = getFinderPinDefaults(controller);
    for (final column in controller.listColControllerList) {
      column.pinned = defaults[column.colKey] ?? false;
    }
    _isLoadingPinPreference = true;
    try {
      final preference = await getFinderPinPreference(
        appConfig: widget.appConfig,
        user: widget.loggedInUser,
        projectId: widget.projectId!,
        prefKey: _finderPinPrefKey,
      );
      if (!mounted ||
          loadSequence != _pinPreferenceLoadSequence ||
          !identical(controller, widget.listController)) {
        return;
      }
      for (final column in controller.listColControllerList) {
        if (preference.filterPinned.containsKey(column.colKey)) {
          column.pinned = preference.filterPinned[column.colKey]!;
        }
      }
      _pinPreferenceRevision = preference.revision;
    } catch (error) {
      dev.log('Failed to load finder pin preference: $error');
    } finally {
      if (mounted &&
          loadSequence == _pinPreferenceLoadSequence &&
          identical(controller, widget.listController)) {
        setState(() => _isLoadingPinPreference = false);
      }
    }
  }

  Future<void> _saveServerPinPreference() async {
    if (!_usesServerPinPreference) return;
    if (_isSavingPinPreference) {
      _pinPreferenceSavePending = true;
      return;
    }
    _isSavingPinPreference = true;
    try {
      do {
        _pinPreferenceSavePending = false;
        final filterPinned = _currentPinValues();
        try {
          final saved = await setFinderPinPreference(
            appConfig: widget.appConfig,
            user: widget.loggedInUser,
            projectId: widget.projectId!,
            prefKey: _finderPinPrefKey,
            filterPinned: filterPinned,
            expectedRevision: _pinPreferenceRevision,
          );
          _pinPreferenceRevision = saved.revision;
        } catch (error) {
          if (!error.toString().contains('Preference revision conflict')) {
            rethrow;
          }
          final latest = await getFinderPinPreference(
            appConfig: widget.appConfig,
            user: widget.loggedInUser,
            projectId: widget.projectId!,
            prefKey: _finderPinPrefKey,
          );
          _pinPreferenceRevision = latest.revision;
          _pinPreferenceSavePending = true;
        }
      } while (_pinPreferenceSavePending && mounted);
    } catch (error) {
      dev.log('Failed to save finder pin preference: $error');
    } finally {
      _isSavingPinPreference = false;
    }
  }

  void _iniScopesPreload() {
    MdlPagScopeProfile scopeProfile =
        widget.prevailingScopeProfile ?? widget.loggedInUser.selectedScope;
    // get loc profiles form logged in user
    // _selectedSiteGroupProfile =
    //     widget.loggedInUser.selectedScope.siteGroupProfile;
    // _selectedSiteProfile = widget.loggedInUser.selectedScope.siteProfile;
    // _selectedBuildingProfile =
    //     widget.loggedInUser.selectedScope.buildingProfile;
    // _selectedLocationGroupProfile =
    //     widget.loggedInUser.selectedScope.locationGroupProfile;
    _selectedSiteGroupProfile = scopeProfile.siteGroupProfile;
    _selectedSiteProfile = scopeProfile.siteProfile;
    _selectedBuildingProfile = scopeProfile.buildingProfile;
    _selectedLocationGroupProfile = scopeProfile.locationGroupProfile;

    // get filter list col controllers from list controller
    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      if (colController.colKey == 'site_group_label') {
        _selectedSiteGroupColController = colController;
        _selectedSiteGroupColController!.filterWidgetController =
            siteGroupController;
      }
      if (colController.colKey == 'site_label') {
        _selectedSiteColController = colController;
        _selectedSiteColController!.filterWidgetController = siteController;
      }
      if (colController.colKey == 'building_label') {
        _selectedBuildingColController = colController;
        _selectedBuildingColController!.filterWidgetController =
            buildingController;
      }
      if (colController.colKey == 'location_group_label') {
        _selectedLocationGroupColController = colController;
        _selectedLocationGroupColController!.filterWidgetController =
            locationGroupController;
      }
    }

    if (_selectedSiteGroupProfile == null) {
      _selectedSiteColController?.clearFilter();
      _selectedBuildingColController?.clearFilter();
      _selectedLocationGroupColController?.clearFilter();
    }
    if (_selectedSiteProfile == null) {
      _selectedBuildingColController?.clearFilter();
      _selectedLocationGroupColController?.clearFilter();
    }
    if (_selectedBuildingProfile == null) {
      _selectedLocationGroupColController?.clearFilter();
    }

    // _updateBind(scopeProfile);
    // bind filter col controllers with loc profile
    // during wich value list will be populated with children loc profiles
    scopeProfile.projectProfile?.bindFilterColController(
        _selectedSiteGroupColController,
        defaultSiteGroupProfile: scopeProfile.siteGroupProfile,
        limitToDefault: true);
    _selectedSiteGroupProfile?.bindFilterColController(
        _selectedSiteColController,
        defaultSiteProfile: scopeProfile.siteProfile,
        limitToDefault: true);
    _selectedSiteProfile?.bindFilterColController(
        _selectedBuildingColController,
        defaultBuildingProfile: scopeProfile.buildingProfile,
        limitToDefault: true);
    _selectedBuildingProfile?.bindFilterColController(
        _selectedLocationGroupColController,
        defaultLocationGroupProfile: scopeProfile.locationGroupProfile,
        limitToDefault: true);
    if (!widget.autoCascadeScopeFilter) {
      if (_selectedSiteGroupProfile == null) {
        _clearAutoSelectedScopeFilter(_selectedSiteGroupColController);
      }
      if (_selectedSiteProfile == null) {
        _clearAutoSelectedScopeFilter(_selectedSiteColController);
      }
      if (_selectedBuildingProfile == null) {
        _clearAutoSelectedScopeFilter(_selectedBuildingColController);
      }
      if (_selectedLocationGroupProfile == null) {
        _clearAutoSelectedScopeFilter(_selectedLocationGroupColController);
      }
    }
  }

  void _updateBind(MdlPagScopeProfile scopeProfile) {
    // bind filter col controllers with loc profile
    // during wich value list will be populated with children loc profiles
    scopeProfile.projectProfile?.bindFilterColController(
        _selectedSiteGroupColController,
        defaultSiteGroupProfile: scopeProfile.siteGroupProfile,
        limitToDefault: true);
    _selectedSiteGroupProfile?.bindFilterColController(
        _selectedSiteColController,
        defaultSiteProfile: scopeProfile.siteProfile,
        limitToDefault: true);
    _selectedSiteProfile?.bindFilterColController(
        _selectedBuildingColController,
        defaultBuildingProfile: scopeProfile.buildingProfile,
        limitToDefault: true);
    _selectedBuildingProfile?.bindFilterColController(
        _selectedLocationGroupColController,
        defaultLocationGroupProfile: scopeProfile.locationGroupProfile,
        limitToDefault: true);
    // _selectedLocationGroupProfile?.bindFilterColController(
    //   _selectedLocationGroupColController,
    // );
  }

  void _onUpdateSiteGroup(MdlPagSiteGroupProfile? selectedSiteGroup) {
    _selectedSiteGroupProfile = widget
        .loggedInUser.selectedScope.projectProfile!
        .getSiteGroupProfileById(selectedSiteGroup?.id.toString());
    _selectedSiteGroupProfile
        ?.bindFilterColController(_selectedSiteColController);
    _selectedSiteColController?.resetFilter();
    if (!widget.autoCascadeScopeFilter) {
      _clearAutoSelectedScopeFilter(_selectedSiteColController);
      _selectedSiteProfile = null;
      _selectedBuildingProfile = null;
      _selectedLocationGroupProfile = null;
      _selectedBuildingColController?.clearFilter();
      _selectedLocationGroupColController?.clearFilter();
      return;
    }
    _selectedSiteProfile = _selectedSiteGroupProfile?.getDefaultSiteProfile();
    _onUpdateSite(_selectedSiteProfile);
  }

  void _onUpdateSite(MdlPagSiteProfile? selectedSite) {
    _selectedSiteProfile = _selectedSiteGroupProfile
        ?.getSiteProfileById(selectedSite?.id.toString());
    _selectedSiteProfile
        ?.bindFilterColController(_selectedBuildingColController);
    _selectedBuildingColController?.resetFilter();
    if (!widget.autoCascadeScopeFilter) {
      _clearAutoSelectedScopeFilter(_selectedBuildingColController);
      _selectedBuildingProfile = null;
      _selectedLocationGroupProfile = null;
      _selectedLocationGroupColController?.clearFilter();
      return;
    }
    _selectedBuildingProfile =
        _selectedSiteProfile?.getDefaultBuildingProfile();
    _onUpdateBuilding(_selectedBuildingProfile);
  }

  void _onUpdateBuilding(MdlPagBuildingProfile? selectedBuilding) {
    _selectedBuildingProfile = _selectedSiteProfile
        ?.getBuildingProfileById(selectedBuilding?.id.toString());
    _selectedBuildingProfile
        ?.bindFilterColController(_selectedLocationGroupColController);
    _selectedLocationGroupColController?.resetFilter();
    if (!widget.autoCascadeScopeFilter) {
      _clearAutoSelectedScopeFilter(_selectedLocationGroupColController);
      _selectedLocationGroupProfile = null;
      return;
    }
    _selectedLocationGroupProfile =
        _selectedBuildingProfile?.getDefaultLocationGroupProfile();
    _onUpdateLocationGroup(_selectedLocationGroupProfile);
  }

  void _onUpdateLocationGroup(
      MdlPagLocationGroupProfile? selectedLocationGroup) {
    _selectedLocationGroupProfile = _selectedBuildingProfile
        ?.getLocationGroupProfileById(selectedLocationGroup?.id.toString());
    _selectedLocationGroupProfile?.filterColController?.filterValue =
        selectedLocationGroup?.toJson();
    _selectedLocationGroupProfile?.filterColController?.filterWidgetController
        ?.text = selectedLocationGroup?.label ?? '';
  }

  void _clearAutoSelectedScopeFilter(MdlListColController? scopeColController) {
    scopeColController?.filterValue = null;
    scopeColController?.filterWidgetController?.clear();
    scopeColController?.filterResetKey = UniqueKey();
  }

  // void _onUpdateSiteGroup(MdlPagSiteGroupProfile? selectedSiteGroup) {
  //   _selectedSiteGroupProfile = widget
  //       .loggedInUser.selectedScope.projectProfile!
  //       .getSiteGroupProfileById(selectedSiteGroup?.id.toString());
  //   dev.log(
  //       '_selectedSiteGroupProfile.name: ${_selectedSiteGroupProfile?.name}');
  //   if (_selectedSiteGroupProfile == null) {
  //     _selectedSiteProfile = null;
  //     _selectedBuildingProfile = null;
  //     _selectedLocationGroupProfile = null;
  //     _selectedSiteColController?.clearFilter();
  //   } else {
  //     _selectedSiteGroupProfile
  //         ?.bindFilterColController(_selectedSiteColController);
  //     _selectedSiteColController?.resetFilter();
  //     _selectedSiteProfile = _selectedSiteGroupProfile?.getDefaultSiteProfile();
  //   }
  //   _onUpdateSite(_selectedSiteProfile);
  // }

  // void _onUpdateSite(MdlPagSiteProfile? selectedSite) {
  //   _selectedSiteProfile = _selectedSiteGroupProfile
  //       ?.getSiteProfileById(selectedSite?.id.toString());
  //   dev.log('_selectedSiteProfile.name: ${_selectedSiteProfile?.name}');
  //   if (_selectedSiteProfile == null) {
  //     _selectedBuildingProfile = null;
  //     _selectedLocationGroupProfile = null;
  //     _selectedBuildingColController?.clearFilter();
  //   } else {
  //     _selectedSiteProfile
  //         ?.bindFilterColController(_selectedBuildingColController);
  //     _selectedBuildingColController?.resetFilter();
  //     _selectedBuildingProfile =
  //         _selectedSiteProfile?.getDefaultBuildingProfile();
  //   }
  //   _onUpdateBuilding(_selectedBuildingProfile);
  // }

  // void _onUpdateBuilding(MdlPagBuildingProfile? selectedBuilding) {
  //   _selectedBuildingProfile = _selectedSiteProfile
  //       ?.getBuildingProfileById(selectedBuilding?.id.toString());
  //   dev.log('_selectedBuildingProfile.name: ${_selectedBuildingProfile?.name}');
  //   if (_selectedBuildingProfile == null) {
  //     _selectedLocationGroupProfile = null;
  //     _selectedLocationGroupColController?.clearFilter();
  //   } else {
  //     _selectedBuildingProfile
  //         ?.bindFilterColController(_selectedLocationGroupColController);
  //     _selectedLocationGroupColController?.resetFilter();
  //     _selectedLocationGroupProfile =
  //         _selectedBuildingProfile?.getDefaultLocationGroupProfile();
  //   }
  //   _onUpdateLocationGroup(_selectedLocationGroupProfile);
  // }

  // void _onUpdateLocationGroup(
  //     MdlPagLocationGroupProfile? selectedLocationGroup) {
  //   _selectedLocationGroupProfile = _selectedBuildingProfile
  //       ?.getLocationGroupProfileById(selectedLocationGroup?.id.toString());
  //   dev.log(
  //       '_selectedLocationGroupProfile.name: ${_selectedLocationGroupProfile?.name}');
  //   if (_selectedLocationGroupProfile == null) {
  //     _selectedLocationGroupColController?.clearFilter();
  //   } else {
  //     // _selectedLocationGroupProfile?.filterColController?.filterValue =
  //     //     selectedLocationGroup?.toJson();
  //     // _selectedLocationGroupProfile?.filterColController?.filterWidgetController
  //     //     ?.text = selectedLocationGroup?.label ?? '';
  //     _selectedLocationGroupProfile
  //         ?.bindFilterColController(_selectedLocationGroupColController);
  //     _selectedLocationGroupColController?.resetFilter();
  //     _selectedLocationGroupProfile =
  //         _selectedBuildingProfile?.getDefaultLocationGroupProfile();
  //   }
  // }

  void _onClearSiteGroup() {
    _selectedSiteGroupProfile = null;
    _selectedSiteProfile = null;
    _selectedBuildingProfile = null;
    _selectedLocationGroupProfile = null;
    _selectedSiteGroupColController?.resetFilter();
    _selectedSiteColController?.clearFilter();
    _selectedBuildingColController?.clearFilter();
    _selectedLocationGroupColController?.clearFilter();
  }

  void _onClearSite() {
    _selectedSiteProfile = null;
    _selectedBuildingProfile = null;
    _selectedLocationGroupProfile = null;
    _selectedSiteColController?.resetFilter();
    _selectedBuildingColController?.clearFilter();
    _selectedLocationGroupColController?.clearFilter();
  }

  void _onClearBuilding() {
    _selectedBuildingProfile = null;
    _selectedLocationGroupProfile = null;
    _selectedBuildingColController?.resetFilter();
    _selectedLocationGroupColController?.clearFilter();
  }

  void _onClearLocationGroup() {
    _selectedLocationGroupProfile = null;
    _selectedLocationGroupColController?.resetFilter();
  }

  void _resetTimeRangPicker({bool resetDateRange = false}) {
    // setState(() {
    if (resetDateRange) {
      _selectedToDate = null;
      _selectedFromDate = null;
      _timePickerKey = UniqueKey();
      _customDateRangeSelected = false;
      _pickedMonth = null;
      _isMTD = false;
    }
    widget.onModified?.call();
    // });
  }

  @override
  void initState() {
    super.initState();

    _isCompactMode = widget.isCompactMode;

    assert(widget.itemType is PagDeviceCat ||
        widget.itemType is PagScopeType ||
        widget.itemType is PagItemKind ||
        widget.itemType is PagFinanceType ||
        widget.itemType is PagOrgType ||
        widget.itemType is PagTariff ||
        widget.itemType is PagAclType ||
        widget.itemType == null);

    // if (widget.itemType is PagDeviceCat) {
    //   itemTypeStr = (widget.itemType as PagDeviceCat).value.toLowerCase();
    // } else if (widget.itemType is PagScopeType) {
    //   itemTypeStr = (widget.itemType as PagScopeType).value.toLowerCase();
    // } else if (widget.itemType is PagItemKind) {
    //   itemTypeStr = (widget.itemType as PagItemKind).name.toLowerCase();
    // } else if (widget.itemType is PagFinanceType) {
    //   itemTypeStr = (widget.itemType as PagFinanceType).value;
    // } else if (widget.itemType is PagOrgType) {
    //   itemTypeStr = (widget.itemType as PagOrgType).name.toLowerCase();
    // } else if (widget.itemType is PagTariff) {
    //   itemTypeStr = (widget.itemType as PagTariff).value.toLowerCase();
    // } else {
    //   itemTypeStr = 'unknown_item_type';
    // }
    itemTypeStr = getItemTypeValue(widget.itemType);

    listName = '${widget.itemKind.name}_$itemTypeStr';

    _listController = widget.listController;

    _selectedRowsPerPage = widget.initialNoR ?? _defaultNorCap;
    //if the initialNoR is not in the list, add it then sort it
    if (!_rowsPerPage.contains(_selectedRowsPerPage)) {
      _rowsPerPage.add(_selectedRowsPerPage);
      _rowsPerPage.sort();
    }

    _iniScopesPreload();
    // final result = iniScopesPreload(
    //   widget.prevailingScopeProfile ?? widget.loggedInUser.selectedScope,
    //   widget.listController.listColControllerList,
    //   siteGroupController,
    //   siteController,
    //   buildingController,
    //   locationGroupController,
    // );

    // _selectedSiteGroupProfile = result.siteGroupProfile;
    // _selectedSiteProfile = result.siteProfile;
    // _selectedBuildingProfile = result.buildingProfile;
    // _selectedLocationGroupProfile = result.locationGroupProfile;

    // _selectedSiteGroupColController = result.siteGroupColController;
    // _selectedSiteColController = result.siteColController;
    // _selectedBuildingColController = result.buildingColController;
    // _selectedLocationGroupColController = result.locationGroupColController;

    _enableSearch = _enableSearchButton();

    if (widget.iniShowPanel != null) {
      _showPanel = widget.iniShowPanel!;
    } else {
      dynamic showPanel =
          readFromSharedPref('${widget.sectionName}_${widget.panelName}_viz');
      if (showPanel != null && showPanel is bool) {
        _showPanel = showPanel;
      } else {
        _showPanel = true;
      }
    }

    if (_usesServerPinPreference) {
      _loadServerPinPreference();
    } else {
      _loadCustomize();
    }

    _lastLoadingTime = DateTime.now();

    // set initial filter values if any
    String initialValue = '';
    for (var colController in widget.listController.listColControllerList) {
      for (var entry in widget.initialFilterMap.entries) {
        if (entry.key == colController.colKey) {
          initialValue = entry.value.toString();
          colController.filterValue = {
            'value': initialValue,
            'label': initialValue
          };
          break;
        }
      }
    }

    // find filter count
    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      if (colController.includeColKeyAsFilter) {
        _filterCount++;
      }
    }

    if (widget.loadOnInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;

        final itemFindResult = await _getItemList();
        if (!mounted || itemFindResult == null) return;

        widget.onResult(itemFindResult);
      });
    }
  }

  @override
  void didUpdateWidget(covariant WgtPagItemFinderFlexi oldWidget) {
    super.didUpdateWidget(oldWidget);
    final preferenceIdentityChanged = oldWidget.projectId != widget.projectId ||
        oldWidget.aclResLabel != widget.aclResLabel ||
        oldWidget.itemKind != widget.itemKind ||
        oldWidget.itemType != widget.itemType ||
        oldWidget.listContextType != widget.listContextType ||
        !identical(oldWidget.listController, widget.listController);
    if (_usesServerPinPreference && preferenceIdentityChanged) {
      _pinPreferenceSaveTimer?.cancel();
      _pinPreferenceRevision = 0;
      _loadServerPinPreference();
    }
  }

  @override
  void dispose() {
    _pinPreferenceSaveTimer?.cancel();
    _numberOfRecordsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingPinPreference) {
      return const SizedBox(
        height: 130,
        child: Center(child: WgtPagWait()),
      );
    }

    _enableSearch = _enableSearchButton();

    _isPhone = context.isPhone;
    _dropDownListTextStyle = TextStyle(
        fontSize: 15, color: Theme.of(context).textTheme.bodyMedium?.color);
    _dropDownListHintStyle =
        TextStyle(fontSize: 15, color: Theme.of(context).hintColor);
    _dropDownUnderline =
        Container(height: 1, color: Theme.of(context).hintColor.withAlpha(75));

    double width = widget.width ?? MediaQuery.of(context).size.width;
    width = width + widget.widthOffset;

    blockDecoration = BoxDecoration(
      border: Border.all(
          color: Theme.of(context).hintColor.withAlpha(75), width: 1),
      borderRadius: BorderRadius.circular(5),
    );

    _isCompactMode = widget.isCompactMode || width < 800;

    if (!_isCompactMode) {
      width = width - 20;
    }

    return completedWidget(width);
  }

  Widget completedWidget(double width) {
    return widget.isScopeProvider
        ? getScopeProvider()
        : _isCompactMode
            ? getCompactFinder(width)
            : Padding(
                padding: widget.sidePadding, child: getItemPickerWide(width));
  }

  Widget getScopeProvider() {
    return Container(
      width: widget.width,
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 5),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        // color: Theme.of(context).colorScheme.background,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
            color: Theme.of(context).hintColor /*.withOpacity(0.3)*/, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          getOptions(),
          getFilterCore(),
        ],
      ),
    );
  }

  Widget getCompactFinder(double width) {
    if (_showPanel) {
      return Container(
        width: (widget.width ?? width - 20) - 4, // Allow for the horizontal margin.
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 5),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          // color: Theme.of(context).colorScheme.background,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
              color: Theme.of(context).hintColor /*.withOpacity(0.3)*/,
              width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (_filterCount > 0) getOptions(),
            getFilterCore(),
            getSearchButton(),
          ],
        ),
      );
    } else {
      return getCollapsedBar(
        context: context,
        saveToSharedPref: saveToSharedPref,
        color: Theme.of(context).colorScheme.primary,
        width: widget.width,
        height: 38,
        sectionName: widget.sectionName,
        panelTitle: widget.panelTitle,
        panelName: widget.panelName,
        onTap: () {
          setState(() {
            _showPanel = true;
            widget.onShowPanel?.call(true);
          });
        },
      );
    }
  }

  // Widget getItemPickerNarrow() {
  //   return _showPanel
  //       ? Container(
  //           width: widget.width,
  //           padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 5),
  //           decoration: BoxDecoration(
  //             // color: Theme.of(context).colorScheme.background,
  //             borderRadius: BorderRadius.circular(5),
  //             border: Border.all(
  //                 color: Theme.of(context).hintColor /*.withOpacity(0.3)*/,
  //                 width: 1),
  //           ),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               // getItemPropertySelector(330),
  //               verticalSpaceTiny,
  //               // getScopeSelector(),
  //               if (widget.timeRangePickerWidget != null) verticalSpaceTiny,
  //               if (widget.timeRangePickerWidget != null)
  //                 Row(children: [widget.timeRangePickerWidget!]),

  //               getFilterCore(isCompactMode: true),
  //               verticalSpaceSmall,
  //               Row(children: [
  //                 getOptions(),
  //                 getSearchButton(),
  //               ]),
  //             ],
  //           ),
  //         )
  //       : getCollapsedBar(
  //           context: context,
  //           saveToSharedPref: saveToSharedPref,
  //           color: Theme.of(context).colorScheme.primary,
  //           width: widget.width,
  //           height: 38,
  //           sectionName: widget.sectionName,
  //           panelTitle: widget.panelTitle,
  //           panelName: widget.panelName,
  //           onTap: () {
  //             setState(() {
  //               _showPanel = true;
  //               widget.onShowPanel?.call(true);
  //             });
  //           },
  //         );
  // }

  Widget getItemPickerWide(double width) {
    bool showHint = !_isFullPanel;
    // if any pinned, don't show hint
    for (var colController in widget.listController.listColControllerList) {
      if (colController.pinned) {
        showHint = false;
        break;
      }
    }
    return Container(
      width: width - 130,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Theme.of(context).hintColor, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 5),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              getOptions(),
              horizontalSpaceTiny,
              getFilterCore(),
              horizontalSpaceTiny,
              getSearchButton(),
            ],
          ),
          !showHint
              ? Container()
              : Text(
                  widget.hint ?? '',
                  style: TextStyle(
                    color: Theme.of(context).hintColor.withAlpha(55),
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ],
      ),
    );
  }

  Widget getFilterCore() {
    if (_isCompactMode) {
      String? singleIdFilterKey = getSingleIdFilterKey();

      return Column(children: [
        getItemIdFilterGroup(
            singleIdFilterKey: singleIdFilterKey, inputWidth: 210),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: getItemSpecFilterGroup(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: getItemStatusFilterGroup(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: getItemLocationFilterGroup(dropdownWidth: 210),
        ),
      ]);
    }

    return Column(
      children: [
        Wrap(
          children: [
            if (widget.listContextType != PagListContextType.infoTp)
              getItemIdFilterGroup(),
            if (widget.listContextType != PagListContextType.infoTp)
              getItemSpecFilterGroup(),
            if (widget.listContextType != PagListContextType.infoTp)
              getItemLocationFilterGroup(),
            if (widget.listContextType != PagListContextType.infoTp)
              getItemStatusFilterGroup(),
            getItemJoinFilterGroup(),
          ],
        ),
        getItemTimeRangeFilterGroup(),
      ],
    );
  }

  String? getSingleIdFilterKey() {
    final itemType = widget.itemType;
    if (itemType is PagDeviceCat) {
      if (widget.loggedInUser.selectedScope.projectProfile?.name == 'sp_pdm') {
        return widget.listContextType == PagListContextType.linkAssetOp
            ? pdmLinkSearchKeys[itemType]
            : pdmDeviceIdentityKeys[itemType];
      }
      switch (itemType) {
        case PagDeviceCat.meter:
          return 'meter_sn';
        case PagDeviceCat.gateway:
          return 'iccid';
        case PagDeviceCat.motherboard:
          return 'sn';
        case PagDeviceCat.mcu:
          return 'motherboard_sn';
        case PagDeviceCat.sim:
          return 'iccid';
        default:
          return null;
      }
    }
    return null;
  }

  Widget getItemIdFilterGroup(
      {String? singleIdFilterKey, double inputWidth = 160}) {
    List<Widget> list = getItemIdGroupList(
        singleIdFilter: singleIdFilterKey, inputWidth: inputWidth);

    if (list.isEmpty) {
      if (_isCompactMode) return const SizedBox.shrink();
      return SizedBox(width: widget.width ?? 308);
    }

    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...list],
      ),
    );
  }

  Widget getItemSpecFilterGroup() {
    List<Widget> list = getItemSpecGroupList();
    if (list.isEmpty) {
      return Container();
    }
    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...list],
      ),
    );
  }

  Widget getItemStatusFilterGroup() {
    List<Widget> list = getItemStatusGroupList();
    if (list.isEmpty) {
      return Container();
    }
    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...list],
      ),
    );
  }

  Widget getItemLocationFilterGroup({double dropdownWidth = 250}) {
    List<Widget> list = getItemLocationGroupList(dropdownWidth: dropdownWidth);
    if (list.isEmpty) {
      return Container();
    }
    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...list],
      ),
    );
  }

  Widget getItemTimeRangeFilterGroup() {
    bool showTimeRangePicker = widget.showTimeRangePicker;
    if (widget.listContextType == PagListContextType.usage) {
      showTimeRangePicker = true;
    }
    if (!showTimeRangePicker) return Container();
    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_isFullPanel)
            getPin(
              customKey: 'time_range',
              pinned: true,
              allowUnpin: false,
            ),
          if (_isFullPanel) horizontalSpaceTiny,
          Text(
            'Time Range',
            style: TextStyle(
              color: Theme.of(context).hintColor,
              fontSize: 16,
            ),
          ),
          horizontalSpaceSmall,
          StatefulBuilder(builder: (context, setState) {
            return WgtPagDateRangePickerMonthly(
              // key: _timePickerKey,
              maxDurationDays: widget.maxDurationDays,
              iniEndDateTime: _selectedToDate,
              iniStartDateTime: _selectedFromDate,
              customRangeSelected: _customDateRangeSelected,
              monthPicked: _pickedMonth,
              populateDefaultRange: false,
              onRangeSet: (startDate, endDate) async {
                if (startDate == null || endDate == null) return;
                _resetTimeRangPicker(resetDateRange: true);
                setState(() {
                  _selectedFromDate = startDate;
                  _selectedToDate = endDate;

                  _customDateRangeSelected = true;
                  _isMTD = false;
                  _pickedMonth = null;

                  // _timePickerKey = UniqueKey();
                  _enableSearch = _enableSearchButton();
                });
                // widget.onModified?.call();
              },
              onMonthPicked: (selected) {
                _resetTimeRangPicker(resetDateRange: true);
                setState(() {
                  // _timePickerKey = UniqueKey();
                  _pickedMonth = selected;
                  _selectedFromDate =
                      DateTime(selected.year, selected.month, 1);
                  _selectedToDate =
                      DateTime(selected.year, selected.month + 1, 1);
                  // _customRange = false;
                  DateTime localNow = getTargetLocalDatetimeNow(
                      widget.loggedInUser.selectedScope.getProjectTimezone());
                  _isMTD = false;
                  if (localNow.year == selected.year &&
                      localNow.month == selected.month) {
                    _isMTD = true;
                  }
                  _enableSearch = _enableSearchButton();
                });
                // widget.onModified?.call();
              },
            );
          }),
        ],
      ),
    );
  }

  Widget getItemJoinFilterGroup() {
    List<Widget> list = getItemFilterGroupList();
    if (list.isEmpty) {
      return Container();
    }

    // bool isReadOnly = false;
    // if (widget.listContextType == PagListContextType.infoTp) {
    //   isReadOnly = true;
    // }

    return Container(
      decoration: blockDecoration,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...list],
      ),
    );
  }

  List<Widget> getItemFilterGroupList() {
    List<Widget> list = [];
    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      if (colController.showFilter == false) continue;

      if (!_isFullPanel && !colController.pinned && !widget.isCompactMode) {
        continue;
      }

      if (_isCompactMode && !colController.isCompactFilter) {
        continue;
      }

      if (colController.filterGroupType == PagFilterGroupType.join) {
        String? initialValue;
        for (var entry in widget.initialFilterMap.entries) {
          if (entry.key == colController.colKey) {
            initialValue = entry.value.toString();
            // colController.filterValue = {
            //   'value': initialValue,
            //   'label': initialValue
            // };
            break;
          }
        }

        UniqueKey? resetKey = colController.filterResetKey;
        list.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 3),
            child: SizedBox(
              height: 56,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  if (_isFullPanel) getPin(listColController: colController),
                  if (_isFullPanel) horizontalSpaceTiny,
                  WgtPagFinderFieldInput(
                    // key: resetKey,
                    appConfig: widget.appConfig,
                    // listController: _listController,
                    width: 160,
                    labelText: colController.filterLabel,
                    hintText: colController.filterLabel,
                    resetKey: resetKey,
                    initialValue: initialValue,
                    isInitialValueMutable: widget.isInitialValueMutable,
                    onChanged: (value) {
                      colController.filterValue = {
                        'value': value,
                        'label': value
                      };
                      if (value.isNotEmpty && !_enableSearch) {
                        setState(() {
                          _enableSearch = _enableSearchButton();
                        });
                      }
                    },
                    onEditingComplete: () async {
                      if (!_enableSearch) {
                        return;
                      }
                      widget.onModified?.call();
                      if (colController.filterValue == null) {
                        return null;
                      }
                      if (colController.filterValue!['label'].trim().isEmpty) {
                        return null;
                      }
                      Map<String, dynamic> itemFindResult =
                          await _getItemList();
                      widget.onResult(itemFindResult);
                    },
                    onClear: () {
                      colController.filterValue = null;
                      widget.onModified?.call();
                    },
                    onModified: widget.onModified,
                    onUpdateEnableSearchButton: _enableSearchButton,
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return list;
  }

  List<Widget> getItemIdGroupList(
      {String? singleIdFilter, double inputWidth = 160}) {
    List<Widget> list = [];
    for (var colController in widget.listController.listColControllerList) {
      if (singleIdFilter != null && colController.colKey != singleIdFilter) {
        continue;
      }

      if (colController.showFilter == false) continue;

      if (!_isFullPanel && !colController.pinned && !_isCompactMode) {
        continue;
      }

      final isLinkSearchField = widget.listContextType == PagListContextType.linkAssetOp &&
          widget.loggedInUser.selectedScope.projectProfile?.name == 'sp_pdm' &&
          colController.colKey == singleIdFilter;
      if (_isCompactMode && !colController.isCompactFilter && !isLinkSearchField) {
        continue;
      }

      String? initialValue;
      for (var entry in widget.initialFilterMap.entries) {
        if (entry.key == colController.colKey) {
          initialValue = entry.value.toString();
          // colController.filterValue = {
          //   'value': initialValue,
          //   'label': initialValue
          // };
          break;
        }
      }

      if (colController.filterGroupType == PagFilterGroupType.identity) {
        if (widget.initialFilterMap.isNotEmpty && initialValue == null) {
          // continue;
          for (var entry in widget.initialFilterMap.entries) {
            if (entry.key == colController.colKey) {
              continue;
            }
          }
        }
        UniqueKey? resetKey = colController.filterResetKey;
        bool showScanner = colController.showScanner && _isCompactMode;
        list.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 55),
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  if (_isFullPanel) getPin(listColController: colController),
                  if (_isFullPanel) horizontalSpaceTiny,
                  WgtPagFinderFieldInput(
                    // key: resetKey,
                    appConfig: widget.appConfig,
                    // listController: _listController,
                    width: inputWidth,
                    labelText: colController.filterLabel,
                    hintText: colController.filterLabel,
                    resetKey: resetKey,
                    initialValue: initialValue,
                    isInitialValueMutable: widget.isInitialValueMutable,
                    onChanged: (value) {
                      colController.filterValue = {
                        'value': value,
                        'label': value
                      };
                      if (value.isNotEmpty && !_enableSearch) {
                        setState(() {
                          _enableSearch = _enableSearchButton();
                        });
                      }
                    },
                    onEditingComplete: () async {
                      if (!_enableSearch) {
                        return;
                      }
                      widget.onModified?.call();
                      if (colController.filterValue == null) {
                        return null;
                      }
                      if (colController.filterValue!['label'].trim().isEmpty) {
                        return null;
                      }
                      Map<String, dynamic> itemFindResult =
                          await _getItemList();
                      widget.onResult(itemFindResult);
                    },
                    onClear: () {
                      colController.filterValue = null;
                      widget.onModified?.call();
                    },
                    onModified: widget.onModified,
                    onUpdateEnableSearchButton: _enableSearchButton,
                    // scanner: _showScanner || showScanner
                    //     ? getScanner(colController)
                    //     : null,
                  ),
                  if (showScanner) getScanner(colController),
                ],
              ),
            ),
          ),
        );
      }
    }

    return list;
  }

  List<Widget> getItemSpecGroupList() {
    if (widget.initialFilterMap.isNotEmpty) {
      if (widget.initialFilterGroupType != PagFilterGroupType.spec) {
        return [];
      }
    }

    List<Widget> list = [];
    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      if (colController.showFilter == false) continue;
      // need to pull the filter value list regardless of the panel status
      // because the value list is needed to populate for the info edit panel
      // if (!_isFullPanel && !colController.pinned) continue;

      if (_isCompactMode && !colController.isCompactFilter) {
        continue;
      }

      if (colController.filterGroupType == PagFilterGroupType.spec) {
        Widget wdiget;
        if (colController.filterWidgetType == PagFilterWidgetType.INPUT) {
          wdiget = Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 3),
            child: SizedBox(
              height: 56,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  if (_isFullPanel) getPin(listColController: colController),
                  if (_isFullPanel) horizontalSpaceTiny,
                  WgtPagFinderFieldInput(
                    appConfig: widget.appConfig,
                    width: 160,
                    labelText: colController.filterLabel,
                    hintText: colController.filterLabel,
                    initialValue:
                        colController.filterValue?['label']?.toString(),
                    isInitialValueMutable: widget.isInitialValueMutable,
                    onChanged: (value) {
                      colController.filterValue = {
                        'value': value,
                        'label': value
                      };
                      if (value.isNotEmpty && !_enableSearch) {
                        setState(() {
                          _enableSearch = _enableSearchButton();
                        });
                      }
                    },
                    onEditingComplete: () async {
                      if (!_enableSearch) {
                        return;
                      }
                      widget.onModified?.call();
                      if (colController.filterValue == null) {
                        return null;
                      }
                      if (colController.filterValue!['label'].trim().isEmpty) {
                        return null;
                      }
                      Map<String, dynamic> itemFindResult =
                          await _getItemList();
                      widget.onResult(itemFindResult);
                    },
                    onClear: () {
                      colController.filterValue = null;
                      widget.onModified?.call();
                    },
                    onModified: widget.onModified,
                    onUpdateEnableSearchButton: _enableSearchButton,
                  ),
                ],
              ),
            ),
          );
        } else {
          wdiget = (colController.valueList!.isNotEmpty || _filterListPulled)
              ? getDropDownButton(colController, _isFullPanel)
              : FutureBuilder(
                  future: _getFilterValueList(colController),
                  builder: (context, AsyncSnapshot<void> snapshot) {
                    switch (snapshot.connectionState) {
                      case ConnectionState.waiting:
                        dev.log('item spec group list waiting...');

                        return const WgtPagWait(size: 34);
                      default:
                        if (snapshot.hasError) {
                          dev.log(snapshot.error.toString());

                          return getErrorTextPrompt(
                              context: context, errorText: 'list error');
                        } else {
                          return getDropDownButton(colController, _isFullPanel);
                        }
                    }
                  },
                );
        }
        if (_isFullPanel || colController.pinned) {
          list.add(wdiget);
        }
      }
    }

    return list;
  }

  List<Widget> getItemLocationGroupList({double dropdownWidth = 250}) {
    List<Widget> list = [];

    for (MdlListColController colController
        in widget.listController.listColControllerList) {
      // show scope filters by default
      if (colController.showFilter == false) {
        if (!colController.colKey.contains('_label')) {
          continue;
        }
      }

      if (!_isFullPanel && !colController.pinned) continue;

      if (_isCompactMode && !colController.isCompactFilter) {
        continue;
      }

      if (colController.filterGroupType == PagFilterGroupType.location) {
        // skip location filter
        if (colController.colKey == 'location_label') {
          continue;
        }
        list.add(
          Padding(
            padding: const EdgeInsets.only(left: 5, right: 5, bottom: 3),
            child: Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                if (_isFullPanel && !widget.isCompactMode)
                  getPin(listColController: colController),
                if (_isFullPanel && !widget.isCompactMode) horizontalSpaceTiny,
                getScopeLevelInputDropdown(colController, _isFullPanel,
                    dropdownWidth: dropdownWidth)
              ],
            ),
          ),
        );
      }
    }

    return list;
  }

  List<Widget> getItemStatusGroupList() {
    List<Widget> list = [];
    for (MdlListColController item
        in widget.listController.listColControllerList) {
      if (item.showFilter == false) continue;
      // need to pull the filter value list regardless of the panel status
      // because the value list is needed to populate for the info edit panel
      // if (!_isFullPanel && !item.pinned) continue;

      if (_isCompactMode && !item.isCompactFilter) {
        continue;
      }

      if (item.filterGroupType == PagFilterGroupType.status) {
        //dropdown
        Widget wdiget = (item.valueList!.isEmpty)
            ? FutureBuilder(
                future: _getFilterValueList(item),
                builder: (context, AsyncSnapshot<void> snapshot) {
                  switch (snapshot.connectionState) {
                    case ConnectionState.waiting:
                      dev.log('item status group list waiting...');

                      return const WgtPagWait(size: 34);
                    default:
                      if (snapshot.hasError) {
                        dev.log(snapshot.error.toString());

                        return getErrorTextPrompt(
                            context: context, errorText: 'list error');
                      } else {
                        return getDropDownButton(item, _isFullPanel);
                      }
                  }
                },
              )
            : getDropDownButton(item, _isFullPanel);
        if (_isFullPanel || item.pinned) {
          list.add(wdiget);
        }
      }
    }

    return list;
  }

  Widget getScopeLevelInputDropdown(
      MdlListColController colController, bool isFull,
      {double dropdownWidth = 250}) {
    List<Map<String, dynamic>> items = [];
    for (var item in colController.valueList ?? []) {
      items.add(item);
    }
    // TextEditingController controller = TextEditingController();
    return Padding(
      padding: const EdgeInsets.only(left: 5, right: 5, bottom: 5),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          WgtInputDropdown(
            // key:UniqueKey(), // prevent reuse of the same widget (and its state)
            hint: colController.filterLabel,
            items: items,
            // if null the widget will use its own controller
            // but if want to control the value from outside the dropdown widget,
            // you can pass a controller
            controller: colController.filterWidgetController,
            initialValue: colController.filterValue,
            isInitialValueMutable: colController.valueList!.length > 1,
            height: 50,
            width: dropdownWidth,
            onSelected: (Map<String, dynamic>? item) async {
              colController.filterValue = item;
              if (colController.colKey == 'site_group_label') {
                MdlPagSiteGroupProfile? selectedSiteGroup = widget
                    .loggedInUser.selectedScope.projectProfile!
                    .getSiteGroupProfileById(item?['value']);
                _onUpdateSiteGroup(selectedSiteGroup);
              } else if (colController.colKey == 'site_label') {
                MdlPagSiteProfile? selectedSite = _selectedSiteGroupProfile!
                    .getSiteProfileById(item?['value']);
                _selectedSiteProfile = _selectedSiteGroupProfile!
                    .getSiteProfileById(item?['value']);
                _onUpdateSite(selectedSite);
              } else if (colController.colKey == 'building_label') {
                MdlPagBuildingProfile? selectedBuilding = _selectedSiteProfile!
                    .getBuildingProfileById(item?['value']);
                _onUpdateBuilding(selectedBuilding);
              } else if (colController.colKey == 'location_group_label') {
                _onUpdateLocationGroup(_selectedBuildingProfile!
                    .getLocationGroupProfileById(item?['value']));
              }
              widget.onScopeChanged?.call(
                _selectedSiteGroupProfile,
                _selectedSiteProfile,
                _selectedBuildingProfile,
                _selectedLocationGroupProfile,
              );
              setState(() {});
            },
            onClear: () {
              setState(() {
                if (colController.colKey == 'site_group_label') {
                  _onClearSiteGroup();
                } else if (colController.colKey == 'site_label') {
                  _onClearSite();
                } else if (colController.colKey == 'building_label') {
                  _onClearBuilding();
                } else if (colController.colKey == 'location_group_label') {
                  _onClearLocationGroup();
                }

                _clearResult();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget getDropDownButton(MdlListColController colController, bool isFull) {
    final bool enableEdit =
        widget.isInitialValueMutable ||
        !widget.initialFilterMap.containsKey(colController.colKey);
    List<Map<String, dynamic>> list = colController.valueList ?? [];
    final useTaskTypeSelector =
        widget.itemKind == PagItemKind.jobType &&
        colController.colKey == 'task_type';

    void onSelected(String? value) {
      if (value != null && value == colController.filterValue?['value']) {
        return;
      }
      setState(() {
        colController.filterValue = value == null ? null : {'value': value};
        _enableSearch = _enableSearchButton();
      });
      widget.onModified?.call();
    }

    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 8, bottom: 5),
      child: SizedBox(
        height: 55,
        child: Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            if (isFull) getPin(listColController: colController),
            if (isFull) horizontalSpaceSmall,
            if (useTaskTypeSelector)
              WgtDropdownSelector(
                key: ValueKey((
                  colController.colKey,
                  colController.filterResetKey,
                  colController.filterValue?['value'],
                )),
                width: 250,
                height: 55,
                hint: colController.filterLabel,
                items: list.map((item) => item['value'] as String).toList()
                  ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                initialValue: colController.filterValue?['value'],
                isInitialValueMutable: enableEdit,
                onSelected: onSelected,
              )
            else
              DropdownButton<String>(
                key: UniqueKey(), // prevent reuse of the same widget (and its state)
                hint: Padding(
                  padding: const EdgeInsets.only(bottom: 3.0),
                  child: Text(
                    colController.filterLabel,
                    style: _dropDownListHintStyle,
                  ),
                ),
                value: colController.filterValue?['value'],
                // isDense: true,
                // itemHeight: 55,
                focusColor: Theme.of(context).hoverColor,
                underline: _dropDownUnderline,
                icon: const Icon(Icons.arrow_drop_down),
                iconSize: 21,
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
                onChanged: !enableEdit ? null : onSelected,
                items: list.map<DropdownMenuItem<String>>((
                  Map<String, dynamic> value,
                ) {
                  return DropdownMenuItem<String>(
                    value: value['value'],
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 3.0),
                      child: Text(
                        value['label'],
                        style: _dropDownListTextStyle,
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget getOptions({showPanelModeButton = true}) {
    return _isCompactMode
        ? Column(
            children: [
              getClearButton(),
              verticalSpaceSmall,
              if (showPanelModeButton) getPanelModeButton(),
              verticalSpaceTiny,
            ],
          )
        : Row(
            children: [
              getClearButton(),
              horizontalSpaceRegular,
              if (showPanelModeButton) getPanelModeButton(),
            ],
          );
  }

  Widget getRowsPerPage() {
    return widget.identifySingleItem || widget.getCountOnly
        ? Container()
        : Tooltip(
            message: 'Records per page',
            waitDuration: const Duration(milliseconds: 300),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.view_list,
                    size: 21, color: Theme.of(context).hintColor),
                horizontalSpaceSmall,
                DropdownButton<int>(
                  value: _selectedRowsPerPage,
                  focusColor: Theme.of(context).hoverColor,
                  underline: _dropDownUnderline,
                  // dropdownColor: Theme.of(context).colorScheme.background,
                  icon: const Icon(Icons.arrow_drop_down),
                  iconSize: 21,
                  style: TextStyle(color: Theme.of(context).hintColor),
                  onChanged: (int? value) {
                    setState(() {
                      _selectedRowsPerPage = value!;
                    });
                  },
                  items: _rowsPerPage.map<DropdownMenuItem<int>>((int value) {
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3.0),
                        child: Text(value.toString(),
                            style: _dropDownListTextStyle),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
  }

  Widget getPanelModeButton() {
    return IconButton(
      iconSize: 21,
      icon: Icon(_isFullPanel ? Icons.unfold_less : Icons.unfold_more,
          color: Theme.of(context).colorScheme.primary),
      onPressed: () {
        setState(() {
          _isFullPanel = !_isFullPanel;
          dev.log('Toggle panel mode to: $_isFullPanel');
        });
      },
    );
  }

  Widget getClearButton() {
    return IconButton(
      iconSize: 21,
      tooltip: 'Clear search',
      icon: Icon(Icons.restart_alt, color: Theme.of(context).colorScheme.error),
      onPressed: () {
        _clearSearch();
        _iniScopesPreload();
        // final result = iniScopesPreload(
        //   widget.prevailingScopeProfile ?? widget.loggedInUser.selectedScope,
        //   widget.listController.listColControllerList,
        //   siteGroupController,
        //   siteController,
        //   buildingController,
        //   locationGroupController,
        // );

        setState(() {
          //   _selectedSiteGroupProfile = result.siteGroupProfile;
          //   _selectedSiteProfile = result.siteProfile;
          //   _selectedBuildingProfile = result.buildingProfile;
          //   _selectedLocationGroupProfile = result.locationGroupProfile;

          //   _selectedSiteGroupColController = result.siteGroupColController;
          //   _selectedSiteColController = result.siteColController;
          //   _selectedBuildingColController = result.buildingColController;
          //   _selectedLocationGroupColController =
          //       result.locationGroupColController;
        });
      },
    );
  }

  Widget getSearchButton() {
    return IconButton(
      iconSize: 25,
      tooltip: 'Search',
      icon: Icon(Icons.search,
          color: _enableSearch
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).hintColor.withAlpha(75)),
      onPressed: _enableSearch
          ? () async {
              final itemFindResult = await _getItemList();
              if (itemFindResult == null) {
                _errorText = 'Error fetching item list';
              } else {
                widget.onResult(itemFindResult);
              }
            }
          : null,
    );
  }

  Widget getPin({
    MdlListColController? listColController,
    String? customKey,
    bool? pinned,
    bool? allowUnpin,
  }) {
    if (widget.isCompactMode) {
      return Container();
    }
    String key = customKey ?? listColController!.colKey;
    bool iniPinned = pinned ?? listColController!.pinned;

    return WgtCustomPin(
      name: '${listName}_$key',
      initialPinned: iniPinned,
      onUpdatePinned: (bool pinned) {
        if (allowUnpin != null && !allowUnpin) {
          return;
        }
        listColController!.pinned = pinned;
        _saveCustomize();
      },
    );
  }

  Widget getCollapseButton() {
    return InkWell(
      child: Icon(Symbols.expand_circle_up,
          size: 21, color: Theme.of(context).colorScheme.primary),
      onTap: () {
        setState(() {
          _showPanel = false;
          widget.onShowPanel?.call(false);
        });
      },
    );
  }

  Widget getScanner(
    MdlListColController colController, {
    double? iconSize,
    Color? iconColor,
  }) {
    return InkWell(
      child: Icon(
        // type == 'qr' ? Symbols.qr_code_scanner : Symbols.barcode_scanner,
        Symbols.crop_free,
        color: iconColor ?? Theme.of(context).colorScheme.primary,
        size: iconSize ?? 21,
      ),
      onTap: () {
        xtShowModelBottomSheet(
          context,
          WgtCodeScanner2(
            onDetect: (String code) async {
              if (!_enableSearch) {
                return;
              }
              colController.filterValue = {'value': code, 'label': code};
              if (code.isNotEmpty && !_enableSearch) {
                setState(() {
                  _enableSearch = _enableSearchButton();
                });
              }
              widget.onModified?.call();
              if (colController.filterValue == null) {
                return;
              }
              if (colController.filterValue!['label'].trim().isEmpty) {
                return;
              }
              // Map<String, dynamic> itemFindResult = await _getItemList();
              // widget.onResult(itemFindResult);

              // Timer(const Duration(milliseconds: 500), () {
              Navigator.of(context).pop();
              // });
            },
            validator: colController.validator ?? _defaultItemIdValidator,
          ),
          onClosed: () async {
            Map<String, dynamic> itemFindResult = await _getItemList();
            widget.onResult(itemFindResult);
          },
        );
      },
    );
  }
}
