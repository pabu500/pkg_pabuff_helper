import 'package:buff_helper/pag_helper/comm/comm_pag_item.dart';
import 'package:buff_helper/pag_helper/comm/comm_pref.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_card_list.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';

import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../def_helper/dh_pag_item.dart';
import '../../def_helper/dh_list.dart';
import '../../model/mdl_pag_app_config.dart';
import 'tenant_bill_columns.dart';
import 'wgt_pag_edit_commit_list.dart';
import 'dart:developer' as dev;

enum ListPaneMode { list, pane }

class WgtListPane extends StatefulWidget {
  const WgtListPane({
    super.key,
    required this.appConfig,
    required this.itemKind,
    required this.initialItemList,
    required this.totalItemCount,
    required this.queryMap,
    required this.listController,
    this.listContextType,
    this.getPaneWidget,
    this.getSwitcher,
    required this.sectionName,
    this.enablePaneModeSwitcher = false,
    this.listPrefix = 'item',
    this.initialListPaneMode = ListPaneMode.list,
    this.paneHeight,
    this.itemType,
    this.displayMode = 'table',
    this.onResult,
    this.aclResLabel,
    this.aclListOperation = AclOperation.read,
    this.allowColumnCustomization = true,
    this.projectId,
    this.rowLeadingBuilder,
    this.onSearching,
  });

  final MdlPagAppConfig appConfig;
  final PagItemKind itemKind;
  final List<Map<String, dynamic>> initialItemList;
  final Map<String, dynamic> queryMap;
  final MdlPagListController listController;
  final PagListContextType? listContextType;
  final Widget Function(Map<String, dynamic>, List<Map<String, dynamic>>)?
      getPaneWidget;
  final Widget Function(
    Map<String, dynamic>,
    List<Map<String, dynamic>>,
    Function onPressed,
  )? getSwitcher;
  final String sectionName;
  final ListPaneMode? initialListPaneMode;
  final int totalItemCount;
  final bool enablePaneModeSwitcher;
  final String listPrefix;
  final double? paneHeight;
  final dynamic itemType;

  final String displayMode;
  final Function(Map<String, dynamic>)? onResult;
  final String? aclResLabel;
  final AclOperation aclListOperation;
  final bool allowColumnCustomization;
  final int? projectId;
  final Widget Function(Map<String, dynamic>)? rowLeadingBuilder;
  final VoidCallback? onSearching;

  @override
  State<WgtListPane> createState() => _WgtListPaneState();
}

class _WgtListPaneState extends State<WgtListPane> {
  MdlPagUser? loggedInUser;

  late ListPaneMode _listPaneMode;
  MdlListColController? _switcherCol;

  double _listWidth = 0;
  List<String> _colKeyShowList = [];
  bool _isFetchingItemList = false;
  String _errorText = '';
  late final List<Map<String, dynamic>> _entityItems = [];

  Map<String, dynamic> _queryMap = {};
  int _currentPage = 1;
  int _maxRowsPerPage = 20;
  late int _totalItemCount;
  String? _sortBy;
  String? _sortOrder;
  UniqueKey? _refreshKey;
  UniqueKey? _listKey;

  bool _isLoadingColumnPref = true;
  int _columnPrefRevision = 0;
  Map<String, bool> _defaultColumnVisibility = {};
  int? _columnPrefUserId;
  int? _columnPrefProjectId;

  Future<void> _loadColumnPref() async {
    final controller = widget.listController;
    final prefKey = widget.sectionName;
    final prefUser = loggedInUser;
    final userId = prefUser?.id;
    final projectId =
        widget.projectId ?? prefUser?.selectedScope.projectProfile?.id;
    _columnPrefUserId = userId;
    _columnPrefProjectId = projectId;
    if (!widget.allowColumnCustomization) {
      _isLoadingColumnPref = false;
      return;
    }
    _defaultColumnVisibility = getListColumnDefaults(controller);
    for (final column in controller.listColControllerList) {
      if (_defaultColumnVisibility.containsKey(column.colKey)) {
        column.showColumn = _defaultColumnVisibility[column.colKey]!;
      }
    }
    if (prefKey.isEmpty || prefUser == null || projectId == null) {
      if (mounted) setState(() => _isLoadingColumnPref = false);
      return;
    }
    try {
      final pref = await getListColumnPreference(
        appConfig: widget.appConfig,
        user: prefUser,
        projectId: projectId,
        prefKey: prefKey,
      );
      if (!mounted ||
          !identical(controller, widget.listController) ||
          prefKey != widget.sectionName ||
          userId != _columnPrefUserId ||
          projectId != _columnPrefProjectId) {
        return;
      }
      for (final column in controller.listColControllerList) {
        if (canUserOverrideListColumnVisibility(
              column,
              _defaultColumnVisibility,
            ) &&
            pref.columnVisibility.containsKey(column.colKey)) {
          column.showColumn = pref.columnVisibility[column.colKey]!;
        }
      }
      _columnPrefRevision = pref.revision;
    } catch (error) {
      dev.log('Failed to load list column preference: $error');
    } finally {
      if (mounted &&
          identical(controller, widget.listController) &&
          prefKey == widget.sectionName &&
          userId == _columnPrefUserId &&
          projectId == _columnPrefProjectId) {
        setState(() => _isLoadingColumnPref = false);
      }
    }
  }

  Future<dynamic> _getItemList() async {
    if (_queryMap.isEmpty) {
      dev.log('queryMap is empty');

      return null;
    }

    widget.onSearching?.call();
    setState(() {
      _isFetchingItemList = true;
      _errorText = '';
    });

    _entityItems.clear();

    Map<String, dynamic> itemFindResult = {};
    _queryMap['current_page'] = '$_currentPage';
    _queryMap['sort_by'] = _sortBy ?? '';
    _queryMap['sort_order'] = _sortOrder;

    _queryMap['scope'] = loggedInUser!.selectedScope.toScopeMap();

    try {
      // NOTE: use get_item_list2 (same endpoint as the initial/first page
      // fetch in wgt_ls_item_flexi) so that every page carries the full
      // svc claim (user_id / role_id / user_scope / perm_request_list).
      // The legacy get_item_list endpoint does not inject the claim into the
      // request map, which breaks server side ACL filtering (e.g. jobType)
      // and returns an empty list from page 2 onwards.
      itemFindResult = await fetchItemList2(
        widget.appConfig,
        _queryMap,
        MdlPagSvcClaim2(
          userId: loggedInUser!.id,
          username: loggedInUser!.username,
          roleId: loggedInUser!.selectedRole?.id,
          roleName: loggedInUser!.selectedRole?.name,
          roleLabel: loggedInUser!.selectedRole?.label,
          userScope: loggedInUser!.selectedScope.toScopeMap(),
          permRequestList: [
            {
              'res_label': widget.aclResLabel ??
                  getItemTypeValue(widget.listController.itemTypeEnum),
              'operation': widget.aclListOperation.name,
            }
          ],
        ),
        loggedInUser: loggedInUser,
      );

      List<Map<String, dynamic>> itemList = itemFindResult['item_list'];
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
      });
    } catch (e) {
      dev.log(e.toString());
    } finally {
      setState(() {
        _isFetchingItemList = false;
        _refreshKey = UniqueKey();
      });
    }
  }

  // void _onSwitcherPressed() {
  //   setState(() {
  //     _listPaneMode = _listPaneMode == ListPaneMode.list
  //         ? ListPaneMode.pane
  //         : ListPaneMode.list;
  //   });
  // }

  void _updateDisplayMode(
      Map<String, dynamic> item, List<Map<String, dynamic>> fullList) {
    bool isItemSelected = item['is_selected'] ?? false;
    if (isItemSelected) {
      return;
      // item['is_selected'] = false;
    } else {
      for (Map<String, dynamic> listItem in fullList) {
        listItem['is_selected'] = false;
      }
      item['is_selected'] = true;
    }

    for (Map<String, dynamic> listItem in fullList) {
      if (listItem['is_selected']) {
        _setPaneMode();
        return;
      }
    }
    // setState(() {
    //   _listPaneMode = ListPaneMode.list;
    // });
  }

  void _setPaneMode() {
    _colKeyShowList.clear();
    double listWidth = 0;
    //get the list of columns with type as IDENTITY to show
    for (MdlListColController col
        in widget.listController.listColControllerList) {
      bool isShowCol =
          col.filterGroupType == PagFilterGroupType.identity && col.showColumn;
      bool isSwitcherCol =
          col.colKey == 'info' && col.colWidgetType == PagColWidgetType.CUSTOM;
      bool isPaneListCol = col.isPaneKey;
      if (/*isShowCol ||*/ isSwitcherCol || isPaneListCol) {
        _colKeyShowList.add(col.colKey);
        listWidth += col.colWidth;
      }

      if (isSwitcherCol) {
        _switcherCol = col;
      }
    }

    if (_colKeyShowList.isEmpty) {
      if (mounted) {
        showSnackBar(context,
            'At least 1 item identity columns must be shown to enable pane mode');
      }
      setState(() {
        _listPaneMode = ListPaneMode.list;
      });
      return;
    }

    setState(() {
      _listPaneMode = ListPaneMode.pane;
      _listWidth = listWidth + 77;
      //set col title to empty if it is switcher col
      _switcherCol?.colTitle = '';
    });
  }

  void _setListMode() {
    //clear all selected items
    for (Map<String, dynamic> item in _entityItems) {
      item['is_selected'] = false;
    }
    setState(() {
      _listPaneMode = ListPaneMode.list;
      _switcherCol?.colTitle = 'Info';
    });
  }

  @override
  void initState() {
    super.initState();
    loggedInUser =
        Provider.of<PagUserProvider>(context, listen: false).currentUser;

    _entityItems.clear();
    _entityItems.addAll(widget.initialItemList);

    _totalItemCount = widget.totalItemCount;

    _queryMap = widget.queryMap;
    if (isTenantBillList(widget.appConfig.portalType, widget.itemKind,
        widget.listContextType)) {
      final pageSize = int.tryParse(_queryMap['max_rows_per_page']?.toString() ?? '');
      if (pageSize != null && pageSize > 0) _maxRowsPerPage = pageSize;
    }
    _currentPage =
        int.tryParse(_queryMap['current_page']?.toString() ?? '') ?? 1;
    _sortBy = _queryMap['sort_by']?.toString();
    _sortOrder = _queryMap['sort_order']?.toString();

    if (_entityItems.isNotEmpty) {
      assert(_totalItemCount != 0);
    }

    _listPaneMode = widget.initialListPaneMode!;

    if (widget.enablePaneModeSwitcher) {
      //insert switcher to list controller
      //remove existing switcher with colKey 'info'
      widget.listController.listColControllerList.removeWhere((col) =>
          (col.colKey == 'info') &&
          col.colWidgetType == PagColWidgetType.CUSTOM);
      MdlListColController switcherCol = MdlListColController(
          colKey: 'info',
          colTitle: _listPaneMode == ListPaneMode.list ? 'Info' : '',
          includeColKeyAsFilter: false,
          showColumn: true,
          colWidth: 45,
          colWidgetType: PagColWidgetType.CUSTOM,
          getCustomWidget: (item, fullList) {
            return widget.getSwitcher?.call(item, fullList, _updateDisplayMode);
          });
      widget.listController.listColControllerList.insert(0, switcherCol);
    }

    _loadColumnPref();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentUser = Provider.of<PagUserProvider>(context).currentUser;
    final currentProjectId =
        widget.projectId ?? currentUser?.selectedScope.projectProfile?.id;
    if (currentUser?.id != _columnPrefUserId ||
        currentProjectId != _columnPrefProjectId) {
      loggedInUser = currentUser;
      _isLoadingColumnPref = true;
      _columnPrefRevision = 0;
      _loadColumnPref();
    }
  }

  @override
  void didUpdateWidget(covariant WgtListPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.listController, widget.listController) ||
        oldWidget.sectionName != widget.sectionName ||
        oldWidget.projectId != widget.projectId ||
        oldWidget.allowColumnCustomization != widget.allowColumnCustomization ||
        oldWidget.appConfig.portalType != widget.appConfig.portalType) {
      _isLoadingColumnPref = true;
      _columnPrefRevision = 0;
      _loadColumnPref();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingColumnPref) {
      return const SizedBox(
        height: 130,
        child: Center(child: WgtPagWait()),
      );
    }
    return _listPaneMode == ListPaneMode.list
        ? getList(ListPaneMode.list)
        : getListPane();
  }

  Widget getList(ListPaneMode listPaneMode) {
    return SizedBox(
      height: (_listPaneMode == ListPaneMode.pane) ? widget.paneHeight : null,
      child: widget.displayMode == 'card'
          ? getCardList(listPaneMode)
          : WgtPagEditCommitList(
              key: _refreshKey,
              appConfig: widget.appConfig,
              itemKind: widget.itemKind,
              isFetching: _isFetchingItemList,
              loggedInUser: loggedInUser,
              listController: widget.listController,
              listContextType: widget.listContextType,
              listItems: _entityItems,
              rowLeadingBuilder: widget.rowLeadingBuilder,
              itemType: widget.itemType,
              selectShowColumn: widget.allowColumnCustomization,
              sectionName: widget.sectionName,
              defaultColumnVisibility: _defaultColumnVisibility,
              columnPrefRevision: _columnPrefRevision,
              columnPrefProjectId: _columnPrefProjectId,
              listPrefix: widget.listPrefix,
              showIndex: true,
              queryMap: _queryMap,
              currentPage: _currentPage,
              maxRowsPerPage: _maxRowsPerPage,
              totalCount: _totalItemCount,
              narrowPaginationBar: listPaneMode == ListPaneMode.pane,
              colKeyShowList: _colKeyShowList,
              onColCustomizeSet: listPaneMode == ListPaneMode.pane
                  ? () {
                      _setPaneMode();
                    }
                  : null,
              onColumnPrefRevisionChanged: (revision) {
                setState(() => _columnPrefRevision = revision);
              },
              onPreviousPage: () async {
                setState(() {
                  _currentPage--;
                });
                await _getItemList();
              },
              onNextPage: () async {
                setState(() {
                  _currentPage++;
                });
                await _getItemList();
              },
              onClickPage: (page) async {
                setState(() {
                  _currentPage = page;
                });
                await _getItemList();
              },
              onSort: (sortBy, sortOrder) async {
                setState(() {
                  _sortBy = sortBy;
                  _sortOrder = sortOrder;
                });
                await _getItemList();
              },
              onRequestRefresh: () {
                setState(() {
                  _refreshKey = UniqueKey();
                });
              },
            ),
    );
  }

  Widget getListPane() {
    //find the selected item
    Map<String, dynamic> selectedItem = {};
    for (Map<String, dynamic> item in _entityItems) {
      if (item['is_selected'] ?? false) {
        selectedItem = item;
        break;
      }
    }

    // if (selectedItem.isEmpty) {
    //   return Container();
    // }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.paneHeight,
          width: _listWidth < 80 ? 80 : _listWidth,
          child: Stack(
            children: [
              getList(ListPaneMode.pane),
              Positioned(
                top: 13,
                right: 45,
                child: InkWell(
                  onTap: () {
                    //   _listPaneMode = ListPaneMode.list;
                    //   _switcherCol?.colTitle = 'Info';
                    // });
                    _setListMode();
                  },
                  child: Icon(
                    Symbols.left_panel_open,
                    color: Theme.of(context).hintColor.withAlpha(100),
                  ),
                ),
              ),
            ],
          ),
        ),
        horizontalSpaceSmall,
        widget.getPaneWidget?.call(selectedItem, _entityItems) ?? Container(),
      ],
    );
  }

  Widget getCardList(ListPaneMode listPaneMode) {
    return WgtCardList(
      appConfig: widget.appConfig,
      loggedInUser: loggedInUser!,
      listPrefix: widget.listPrefix,
      itemType: widget.itemType,
      itemList: _entityItems,
      currentPage: _currentPage,
      maxRowsPerPage: _maxRowsPerPage,
      totalCount: _totalItemCount,
      listController: widget.listController,
      onPreviousPage: () async {
        setState(() {
          _currentPage--;
        });
        await _getItemList();
      },
      onNextPage: () async {
        setState(() {
          _currentPage++;
        });
        await _getItemList();
      },
      onClickPage: (page) async {
        setState(() {
          _currentPage = page;
        });
        await _getItemList();
      },
    );
  }
}
