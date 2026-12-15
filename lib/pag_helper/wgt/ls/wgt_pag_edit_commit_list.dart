import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_finance.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_tariff_package.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_bill.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:buff_helper/xt_ui/wdgt/list/evs2_list_text.dart';
import 'package:buff_helper/xt_ui/wdgt/list/get_pagenation_bar.dart';
import 'package:buff_helper/xt_ui/wdgt/list/wgt_list_pane_switch_icon.dart';
import 'package:buff_helper/xt_ui/wdgt/list/wgt_list_sort_icon.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_popup_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:flutter/services.dart';

import '../../def_helper/dh_device.dart';
import '../../def_helper/dh_meter_group.dart';
import '../../def_helper/dh_pag_tariff.dart';
import '../../def_helper/dh_pag_tenant.dart';
import '../../def_helper/dh_list.dart';
import '../wgt_list_column_customize2.dart';
import '../wgt_list_column_customize.dart';
import '../../../xt_ui/wdgt/file/wgt_save_table.dart';
import 'tenant_bill_columns.dart';

class WgtPagEditCommitList extends StatefulWidget {
  const WgtPagEditCommitList({
    super.key,
    required this.listController,
    required this.listItems,
    required this.listPrefix,
    required this.itemKind,
    this.width,
    this.height,
    this.sectionName = '',
    this.defaultColumnVisibility = const {},
    this.columnPrefRevision = 0,
    this.columnPrefProjectId,
    this.onColumnPrefRevisionChanged,
    this.appConfig,
    this.loggedInUser,
    this.listContextType,
    this.selectShowColumn = false,
    this.showCommit = true,
    this.doCommit,
    this.compareValue,
    this.altCompareValue,
    this.disabled,
    this.showHeader = true,
    this.showIndex = true,
    this.maxRowsPerPage,
    this.totalCount,
    this.currentPage,
    this.onPreviousPage,
    this.onNextPage,
    this.onClickPage,
    this.onSort,
    this.queryMap = const {},
    this.narrowPaginationBar = false,
    this.currentItemId = '',
    this.displayMode = 'list',
    this.onToggleListPaneMode,
    this.multiSelection = false,
    this.itemExt = 36,
    this.aclScopeStr,
    this.onRequestRefresh,
    this.fieldUpdateModified = const [],
    this.colKeyShowList = const [],
    this.onColCustomizeSet,
    this.isFetching = false,
    this.itemType,
    this.rowLeadingBuilder,
  });

  final MdlPagAppConfig? appConfig;
  final MdlPagUser? loggedInUser;
  final String listPrefix;
  final PagItemKind itemKind;
  final double? width;
  final double? height;
  final String sectionName;
  final Map<String, bool> defaultColumnVisibility;
  final int columnPrefRevision;
  final int? columnPrefProjectId;
  final ValueChanged<int>? onColumnPrefRevisionChanged;
  // final List<Map<String, dynamic>> listConfig;
  final MdlPagListController listController;
  final PagListContextType? listContextType;
  final List<Map<String, dynamic>> listItems;
  final bool selectShowColumn;
  final Function? doCommit;
  final bool showCommit;
  final double? compareValue;
  final double? altCompareValue;
  final bool? disabled;
  final bool showHeader;
  final bool showIndex;
  final int? maxRowsPerPage;
  final int? totalCount;
  final int? currentPage;
  final Function? onPreviousPage;
  final Function? onNextPage;
  final Function? onClickPage;
  final Function? onSort;
  final Map<String, dynamic> queryMap;
  final bool narrowPaginationBar;
  final String currentItemId;
  final String displayMode;
  final Function(String, String)? onToggleListPaneMode;
  final bool multiSelection;
  final double itemExt;
  final String? aclScopeStr;
  final Function? onRequestRefresh;
  //for list of functions to be called when to set the modified flag for list fields
  final List<Function(bool)>? fieldUpdateModified;
  final List<String> colKeyShowList;
  final Function? onColCustomizeSet;
  final bool isFetching;
  final Widget Function(Map<String, dynamic>)? rowLeadingBuilder;
  final dynamic itemType;

  @override
  State<WgtPagEditCommitList> createState() => _WgtPagEditCommitListState();
}

class _WgtPagEditCommitListState extends State<WgtPagEditCommitList> {
  bool get _tenantBills => isTenantBillList(
    widget.appConfig?.portalType,
    widget.itemKind,
    widget.listContextType,
  );

  late List<MdlListColController> _displayColumns;

  static const double _minIndexWidth = 21;
  static const double _indexHorizontalPadding = 8;

  TextStyle get _indexTextStyle =>
      TextStyle(fontSize: 13.5, color: Theme.of(context).hintColor);

  double get _indexWidth {
    int maxIndex = _rows.length;
    if (widget.maxRowsPerPage != null &&
        widget.currentPage != null &&
        widget.currentPage! > 1) {
      maxIndex =
          (widget.currentPage! - 1) * widget.maxRowsPerPage! + _rows.length;
    }

    final textWidth = getStringDisplaySize2(
      context,
      maxIndex.toString(),
      _indexTextStyle,
    ).width;
    final requiredWidth = textWidth + _indexHorizontalPadding;
    return requiredWidth < _minIndexWidth ? _minIndexWidth : requiredWidth;
  }

  bool _modified = false;
  // late double _lastColWidth;
  // late List<Map<String, dynamic>> _listConfig;
  final List<Map<String, dynamic>> _rows = [];
  final List<Map<String, dynamic>> _postCommitRows = [];
  final List<Map<String, dynamic>> _modifiedRows = [];
  late double _width;
  late double _listHeight;
  UniqueKey? _listKey;

  late final TextStyle _listItemStyle = TextStyle(
    fontSize: 13.5,
    color: Theme.of(context).hintColor,
  );

  UniqueKey? _headerRefreshKey;

  int _widgetIndex = -1;
  final _modifiedColor = Colors.amber.shade900;

  late String _currentMode;

  void regFieldUpdateModified(Function(bool) updateFieldModified) {
    widget.fieldUpdateModified?.add(updateFieldModified);
  }

  List<List<dynamic>> _getCsvList() {
    List<List<dynamic>> table = [];
    //add header
    List<dynamic> header = [];
    for (var item in widget.listController.listColControllerList) {
      // if (item.show) {
      header.add(item.colTitle);
      // }
    }
    table.add(header);

    for (var i = 0; i < _postCommitRows.length; i++) {
      Map<String, dynamic> rowToSave = {};
      for (var item in widget.listController.listColControllerList) {
        rowToSave[item.colKey] = _postCommitRows[i][item.colKey] ?? '';
      }
      table.add(rowToSave.values.toList());
    }
    return table;
  }

  void flagModified(bool modified) {
    setState(() {
      _modified = modified;
    });
  }

  void clearModifiedFlag() {
    setState(() {
      _modified = false;
      _modifiedRows.clear();
    });
  }

  List<Map<String, dynamic>> getModifiedList() {
    //clean up the list so only the modified rows are sent to the server
    _modifiedRows.removeWhere((element) => element.length == 1);

    //update the _postCommitRows with the modified rows
    for (Map<String, dynamic> modifiedRow in _modifiedRows) {
      for (Map<String, dynamic> postCommitRow in _postCommitRows) {
        if (postCommitRow['id'] == modifiedRow['id']) {
          //replace with the modified row
          postCommitRow.addAll(modifiedRow);
        }
      }
    }
    return _modifiedRows;
  }

  void _sortList(String key, bool ascending) {
    bool inlineSort = widget.rowLeadingBuilder == null;
    if (widget.maxRowsPerPage != null &&
        widget.totalCount != null &&
        widget.currentPage != null &&
        widget.totalCount! > widget.maxRowsPerPage!) {
      inlineSort = false;
    }
    if (inlineSort) {
      //if list items are all empty, then do not sort
      bool allEmpty = true;
      for (Map<String, dynamic> row in _rows) {
        if (row[key] != null && row[key] != '') {
          allEmpty = false;
          break;
        }
      }
      if (allEmpty) {
        dev.log('all empty, no sort');

        return;
      }

      setState(() {
        _rows.sort((a, b) {
          if (ascending) {
            return (a[key] ?? '').compareTo(b[key] ?? '');
          } else {
            return (b[key] ?? '').compareTo(a[key] ?? '');
          }
        });
        _listKey = UniqueKey();
      });
    } else {
      widget.onSort?.call(key, ascending ? 'asc' : 'desc');
    }
  }

  void _loadRows() {
    _rows.clear();
    _rows.addAll(widget.listItems);
    _postCommitRows.clear();
    _postCommitRows.addAll(_rows);
  }

  @override
  void initState() {
    super.initState();

    _currentMode = widget.displayMode;
    _rows.addAll(widget.listItems);
    _postCommitRows.addAll(_rows);
  }

  double _columnWidth(MdlListColController column) {
    // The portal shows ISO dates without the time portion.
    if (_tenantBills &&
        (column.colKey == 'from_timestamp' ||
            column.colKey == 'to_timestamp')) {
      return 110;
    }
    return column.colWidth;
  }

  double getListWidth() {
    if (widget.width != null) {
      return widget.width!;
    }
    double width = 120 + (widget.rowLeadingBuilder == null ? 0 : 44);
    // for (Map<String, dynamic> item in _listConfig) {
    //   if (item['show'] ?? true) {
    //     width += item['width'];
    //   }
    // }
    for (var item in _displayColumns) {
      if (item.showColumn && !item.hidden) {
        width += _columnWidth(item);
      }
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.listController.listColControllerList;
    _displayColumns = _tenantBills ? tenantBillColumns(columns) : columns;
    if (_tenantBills) {
      if (MediaQuery.sizeOf(context).width < 600)
        return _buildTenantBillCards();
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: _buildTable(),
      );
    }
    return _buildTable();
  }

  Widget _tenantBillField(
    MdlListColController column,
    Map<String, dynamic> row,
    double width,
  ) {
    final value = row[column.colKey];
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(column.colTitle, style: Theme.of(context).textTheme.labelSmall),
          if (column.colWidgetType == PagColWidgetType.CUSTOM)
            ?column.getCustomWidget?.call(row, _rows)
          else if (column.colWidgetType == PagColWidgetType.TAG)
            getTag2(
              row: row,
              configItem: column.toJson(),
              tagText: value?.toString() ?? '',
              width: width,
            )
          else
            SelectableText(tenantBillText(column, value)),
        ],
      ),
    );
  }

  Widget _buildTenantBillCards() {
    if (widget.isFetching) return const Center(child: WgtPagWait());
    return Column(
      children: [
        for (final row in _rows)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 12.0;
                  final count = (constraints.maxWidth / 144).floor().clamp(
                    1,
                    5,
                  );
                  final width =
                      (constraints.maxWidth - (count - 1) * gap) / count;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final column in _displayColumns)
                        _tenantBillField(column, row, width),
                    ],
                  );
                },
              ),
            ),
          ),
        Row(
          children: [
            WgtSaveTable(
              getList: _getCsvList,
              fileName: makeReportName(widget.listPrefix, null, null, null),
            ),
            PopupMenuButton<MdlListColController>(
              tooltip: 'Sort bills',
              icon: const Icon(Icons.sort),
              itemBuilder: (context) => [
                for (final column in _displayColumns)
                  if (column.showSort)
                    PopupMenuItem(value: column, child: Text(column.colTitle)),
              ],
              onSelected: (column) => _sortColumn(
                column,
                column.sortOrder == 'asc' ? 'desc' : 'asc',
              ),
            ),
            Expanded(
              child: getPagenationBar(
                context,
                _rows.length,
                widget.maxRowsPerPage,
                widget.totalCount,
                widget.currentPage,
                widget.onPreviousPage,
                widget.onNextPage,
                widget.onClickPage,
                narrow: true,
                getCsv: _getCsvList,
                onLoaded: _loadRows,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _sortColumn(MdlListColController item, String sortOrder) {
    for (final column in widget.listController.listColControllerList) {
      column.sortOrder = '';
    }
    item.sortOrder = sortOrder;
    if (sortOrder.isNotEmpty) _sortList(item.colKey, sortOrder == 'asc');
  }

  Widget _buildTable() {
    double itemExt = widget.itemExt;

    _width = widget.width ?? getListWidth();
    _listHeight = widget.height ?? widget.listItems.length * itemExt + itemExt;

    dev.log('list width: $_width list height: $_listHeight');

    bool showPagination =
        widget.totalCount != null &&
        widget.currentPage != null &&
        widget.totalCount! > 0;

    if (showPagination) {
      _listHeight += 60;
    }
    double height = _listHeight > (widget.height ?? 830)
        ? (widget.height ?? 900)
        : _listHeight < 120
        ? 120
        : _listHeight;
    return Container(
      height: height,
      width: _width,
      decoration: panelBoxDecor(Theme.of(context).hintColor),
      child: widget.isFetching
          ? const Center(child: WgtPagWait())
          : ListView.builder(
              key: _listKey,
              shrinkWrap: false,
              // padding: EdgeInsets.all(0),
              itemExtent: itemExt,
              //1 for header, 1 for footer, 1 for footer padding
              itemCount: _rows.length + 3,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildListHeader();
                } else if (index == _rows.length + 1) {
                  //footer
                  // _loadRows();

                  return ListTile(
                    title: showPagination
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: getPagenationBar(
                              context,
                              _rows.length,
                              widget.maxRowsPerPage, //_rows.length,
                              widget.totalCount,
                              widget.currentPage,
                              widget.onPreviousPage,
                              widget.onNextPage,
                              widget.onClickPage,
                              narrow: widget.narrowPaginationBar,
                              rows: _rows,
                              getCsv: _getCsvList,
                              listPrefix: widget.listPrefix,
                              onLoaded: () {
                                // setState(() {
                                _loadRows();
                                // });
                              },
                            ),
                          )
                        : Container(),
                  );
                } else if (index == _rows.length + 2) {
                  //footer padding
                  return Container(height: 10);
                } else {
                  // return Container();
                  Map<String, dynamic> row = _rows[index - 1];
                  Map<String, dynamic> modifiedRow = {'id': row['id']};
                  //check if row with id exists in _modifiedRows
                  //if it does, then use that row
                  //otherwise, add a new row with just the id
                  bool rowExists = false;
                  if (_modifiedRows.isNotEmpty) {
                    for (Map<String, dynamic> modRow in _modifiedRows) {
                      if (modRow['id'] == row['id']) {
                        rowExists = true;
                        modifiedRow = modRow;
                      }
                    }
                  }
                  if (!rowExists) {
                    _modifiedRows.add(modifiedRow);
                  }

                  return Transform.translate(
                    offset: Offset(0, itemExt - 30),
                    child: _buildListItem(
                      index,
                      row,
                      modifiedRow,
                      _postCommitRows,
                    ),
                  );

                  return _buildListItem(
                    index,
                    row,
                    modifiedRow,
                    _postCommitRows,
                  );
                }
              },
            ),
    );
  }

  Widget _buildListHeader() {
    dev.log('build list header');

    TextStyle listHeaderStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 15,
      color: Theme.of(context).hintColor,
    );

    //build list header from widget.listConfig
    List<Widget> listHeader = [];
    if (widget.rowLeadingBuilder != null) {
      listHeader.add(const SizedBox(width: 44));
    }
    // if (widget.showIndex != null && widget.showIndex!) {
    // if (widget.showCommit || _modified) {
    listHeader.add(
      SizedBox(
        width: _indexWidth,
        child:
            // widget.showCommit && _modified
            //     ? CommitModifiedTable(
            //         getList: getModifiedList,
            //         doCommit: (list, byUser) async =>
            //             await widget.doCommit(list, byUser),
            //         updateItemModified: widget.fieldUpdateModified,
            //         clearListModifiedFlag: clearModifiedFlag,
            //       )
            // :
            widget.selectShowColumn ? getCustomize() : Container(),
      ),
    );

    for (var item in _displayColumns) {
      if (widget.colKeyShowList.isNotEmpty &&
          !widget.colKeyShowList.contains(item.colKey)) {
        continue;
      }
      if (item.hidden) {
        continue;
      }
      // the space for checkbox column title is taken by save table icon
      if (widget.multiSelection &&
          item.colWidgetType == PagColWidgetType.CHECKBOX) {
        continue;
      }
      if (!item.showColumn) {
        continue;
      }

      // final contextExludeList = item.contextExcludeList ?? [];
      // if (widget.listContextType != null &&
      //     contextExludeList.contains(widget.listContextType!.name)) {
      //   continue;
      // }

      List<Widget> suffix = [];
      if (item.showSort) {
        suffix.add(
          WgtListSortIcon(
            sortOrder: item.sortOrder,
            onSort: (sortOrder) => _sortColumn(item, sortOrder),
          ),
        );
      }

      if (item.isDetailKey) {
        if (_currentMode == 'pane') {
          suffix.add(Expanded(child: Container()));
        }
        suffix.add(
          WgtListPaneIcon(
            mode: _currentMode,
            onToggleMode: (mode) {
              if (widget.onToggleListPaneMode != null) {
                widget.onToggleListPaneMode!(mode, item.colKey);
              }
            },
          ),
        );
      }
      listHeader.add(
        Evs2ListText(
          originalFullText: item.colTitle,
          width: _columnWidth(item),
          style: listHeaderStyle,
          suffix: suffix,
        ),
      );
    }

    dev.log('header count ${listHeader.length}');

    return ListTile(
      key: _headerRefreshKey,
      dense: true,
      // visualDensity: VisualDensity(vertical: -4),
      title: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).hintColor, width: 0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [...listHeader],
        ),
      ),
    );
  }

  Widget _buildListItem(
    int index,
    Map<String, dynamic> row,
    Map<String, dynamic> modifiedRow,
    List<Map<String, dynamic>>? fullList,
  ) {
    List<Widget> listItem = [];
    if (widget.rowLeadingBuilder != null) {
      listItem.add(SizedBox(width: 44, child: widget.rowLeadingBuilder!(row)));
    }
    String indexLabel = index.toString();
    if (widget.maxRowsPerPage != null &&
        widget.totalCount != null &&
        widget.currentPage != null &&
        widget.currentPage! > 1) {
      indexLabel = ((widget.currentPage! - 1) * widget.maxRowsPerPage! + index)
          .toString();
    }
    widget.showIndex
        ? listItem.add(
            Evs2ListText(
              // originalFullText: index.toString(),
              originalFullText: indexLabel,
              width: _indexWidth,
              style: _indexTextStyle,
            ),
          )
        : Container();
    // for (Map<String, dynamic> configItem in _listConfig) {
    for (var ctrlItem in _displayColumns) {
      if (!ctrlItem.showColumn) {
        continue;
      }
      if (ctrlItem.hidden) {
        continue;
      }
      if (widget.colKeyShowList.isNotEmpty &&
          !widget.colKeyShowList.contains(ctrlItem.colKey)) {
        continue;
      }

      TextStyle listItemStyle = TextStyle(
        fontSize: 13.5,
        color: Theme.of(context).hintColor,
      );

      bool unique = ctrlItem.isUnique;
      List<String> listValues = [];
      if (unique) {
        for (Map<String, dynamic> row in fullList!) {
          listValues.add(row[ctrlItem.colKey] ?? '');
        }
      }

      // bool showAltIcon = false;
      // if (ctrlItem['altIconIf'] != null) {
      //   showAltIcon = ctrlItem['altIconIf'](row, widget.altCompareValue);
      // }
      // bool showIcon = true;
      // if (ctrlItem['showIconIf'] != null) {
      //   showIcon = ctrlItem['showIconIf'](row, widget.compareValue);
      // }
      // String? iconTooltip;
      // if (ctrlItem['getIconTooltip'] != null) {
      //   iconTooltip = ctrlItem['getIconTooltip'](row, widget.compareValue);
      // }

      // //check if item is disabled
      bool disabled = false;
      // if (ctrlItem['disableIf'] != null) {
      //   disabled = ctrlItem['disableIf'](row, widget.compareValue);
      // }
      // int dataIndex = index;
      // if (widget.showHeader) {
      //   dataIndex = index - 1;
      // }

      //check width
      double width = _columnWidth(ctrlItem);
      //check item editable
      // NOTE: col editable not set here
      // bool itemEditable = false;
      // if (row[ctrlItem.colKey] != null) {
      //   if (row['${ctrlItem.colKey}_editable'] != null) {
      //     itemEditable = row['${ctrlItem.colKey}_editable'];
      //   }
      // }

      //check col editable
      // bool colEditable = false;
      // if (ctrlItem['editable'] != null) {
      //   colEditable = ctrlItem['editable'];
      // } else if (ctrlItem['editableIf'] != null) {
      //   colEditable = ctrlItem['editableIf'](row[ctrlItem.colKey]);
      // }

      if (row[ctrlItem.colKey] != null) {
        //col colors
        if (ctrlItem.colColor != null) {
          listItemStyle = _listItemStyle.copyWith(
            color: ctrlItem.colColor,
            fontWeight: FontWeight.w500,
          );
        }

        // if (ctrlItem['style'] != null) {
        //   _listItemStyle = ctrlItem['style'];
        // }

        // if (ctrlItem['getStyle'] != null) {
        //   _listItemStyle =
        //       ctrlItem['getStyle'](row[ctrlItem.colKey]) ?? _listItemStyle;
        // }

        // item colors
        // is determined in the following order:
        // 1. error color
        // 2. item color
        // 3. modified color
        // 4. success color
        // 5. col editable color
        if (ctrlItem.errorColor != null &&
            (row[ctrlItem.colKey] as String).contains(
              'error',
            ) /*&& row['error'].keys.first == item['fieldKey']*/ ) {
          listItemStyle = _listItemStyle.copyWith(
            color: ctrlItem.errorColor,
            fontWeight: FontWeight.w500,
          );
        } else if (row['${ctrlItem.colKey}_color'] != null) {
          listItemStyle = _listItemStyle.copyWith(
            color: row['${ctrlItem.colKey}_color'],
            fontWeight: FontWeight.w500,
          );
        } else if (row['${ctrlItem.colKey}_modified'] != null) {
          listItemStyle = _listItemStyle.copyWith(
            color: _modifiedColor,
            fontWeight: FontWeight.w500,
          );
        } else if (ctrlItem.successColor != null &&
            (row[ctrlItem.colKey] as String).contains('success')) {
          listItemStyle = _listItemStyle.copyWith(
            color: ctrlItem.successColor,
            fontWeight: FontWeight.w500,
          );
        }
        // else if (colEditable) {
        //   _listItemStyle = _listItemStyle.copyWith(
        //       color: Theme.of(context).colorScheme.onSurface,
        //       fontWeight: FontWeight.w500);
        // }
      }

      String originalFullText = '';
      if (row[ctrlItem.colKey] != null) {
        originalFullText = _tenantBills
            ? tenantBillText(ctrlItem, row[ctrlItem.colKey])
            : ctrlItem.formatDisplayValue(row[ctrlItem.colKey]);
        // if (ctrlItem['prefix'] != null) {
        //   originalFullText = ctrlItem['prefix'] + originalFullText;
        // }
      }
      // if (ctrlItem['getDisplayString'] != null) {
      //   originalFullText =
      //       ctrlItem['getDisplayString'](row[ctrlItem.colKey]) ?? '';
      // }
      if (ctrlItem.useComma || ctrlItem.decimal != null) {
        originalFullText = getCommaNumberStr(
          double.tryParse(originalFullText),
          decimal: ctrlItem.decimal ?? 2,
        );
        originalFullText += ' ';
      }

      bool showTag = true;
      String tagText = '';
      String? tagTooltip;
      Color? tagColor;

      if (ctrlItem.getTag != null) {
        Map<String, dynamic> tagInfo = ctrlItem.getTag!(row, ctrlItem.colKey);
        if (tagInfo.isNotEmpty) {
          showTag = true;
          tagText = tagInfo['tag'];
          tagColor = tagInfo['color'];
          tagTooltip = tagInfo['tooltip'];
        }
      }

      listItem.add(
        ctrlItem.colWidgetType == PagColWidgetType.TEXT
            ? Tooltip(
                message: originalFullText,
                waitDuration: const Duration(milliseconds: 500),
                child: getCellText(
                  originalFullText: originalFullText,
                  width: width,
                  style: listItemStyle,
                  padding: ctrlItem.padding,
                  clickCopy: true,
                  alignment: ctrlItem.align == 'right'
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  // fieldKey: ctrlItem.colKey,
                  // modifiedRow: modifiedRow,
                  // flagModified: flagModified,
                  // unique: unique,
                  // listValues: listValues,
                  // nonSelectable: ctrlItem.isClickCopy,
                  // clickCopy: ctrlItem.isClickCopy,
                ),
                // Evs2ListText(
                //   parentListWgt: null,
                //   originalFullText: originalFullText,
                //   width: width,
                //   clickEditable: false,
                //   style: _listItemStyle,
                //   fieldKey: ctrlItem.colKey,
                //   modifiedRow: modifiedRow,
                //   flagModified: flagModified,
                //   // validator: ctrlItem['validator'],
                //   // colValidator: ctrlItem['uniqueValidator'],
                //   unique: unique,
                //   listValues: listValues,
                //   nonSelectable: ctrlItem.isClickCopy,
                //   clickCopy: ctrlItem.isClickCopy,
                // ),
              )
            : ctrlItem.colWidgetType == PagColWidgetType.TAG && showTag
            ? SizedBox(
                width: width,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    getTag2(
                      row: row,
                      configItem: ctrlItem.toJson(),
                      width: width,
                      tagColor: tagColor,
                      tagText: tagText.isNotEmpty
                          ? tagText
                          : row[ctrlItem.colKey] ?? '',
                      tagTooltip: tagTooltip,
                    ),
                  ],
                ),
              )
            : ctrlItem.colWidgetType == PagColWidgetType.TAG_LIST
            ? getTagList(
                row: row,
                configItem: ctrlItem.toJson(),
                width: width,
                tagColor: tagColor,
                tagText: row[ctrlItem.colKey] ?? '',
                tagTooltip: tagTooltip,
              )
            // :
            // ctrlItem.colWidgetType == PagColWidgetType.CHECKBOX
            //     ? Tooltip(
            //         message: '',
            //         // disabled ? ctrlItem['disabledTooltip'] ?? '' : '',
            //         waitDuration: const Duration(milliseconds: 500),
            //         child: SizedBox(
            //           width: width,
            //           child: Checkbox(
            //             // checkColor: Theme.of(context).hintColor,
            //             // activeColor: Theme.of(context).colorScheme.secondary,
            //             value: ctrlItem['getVal']?.call(row) ??
            //                 row[ctrlItem.colKey] ??
            //                 false,
            //             onChanged: disabled
            //                 ? null
            //                 : (value) {
            //                     ctrlItem['onChanged'](value, row);
            //                   },
            //           ),
            //         ),
            //       )
            // :
            // ctrlItem['useWidget'] == 'iconButton'
            //     ? Padding(
            //         padding: const EdgeInsets.only(bottom: 8.0),
            //         child: SizedBox(
            //           width: width,
            //           height: 18,
            //           child: Align(
            //             alignment: Alignment.centerLeft,
            //             child: showAltIcon
            //                 ? Tooltip(
            //                     message: ctrlItem['altIconTooltip'],
            //                     child: Icon(
            //                       ctrlItem['altIcon'],
            //                       color: Theme.of(context).hintColor,
            //                     ),
            //                   )
            //                 : InkWell(
            //                     onTap: ctrlItem['onTap'] == null
            //                         ? ctrlItem['onTap']
            //                         : () => ctrlItem['onTap'](
            //                             context,
            //                             row,
            //                             fullList!,
            //                             widget.queryMap),
            //                     onHover: (val) {
            //                       setState(() {
            //                         if (val) {
            //                           _widgetIndex = index;
            //                         } else {
            //                           _widgetIndex = -1;
            //                         }
            //                       });
            //                     },
            //                     child: showIcon
            //                         ? Tooltip(
            //                             waitDuration: const Duration(
            //                                 milliseconds: 500),
            //                             message:
            //                                 ctrlItem['iconTooltip'] ??
            //                                     iconTooltip ??
            //                                     '',
            //                             child: Icon(
            //                               ctrlItem['iconData'] ??
            //                                   Icons.edit,
            //                               color:
            //                                   ctrlItem['iconColor'] ??
            //                                       Theme.of(context)
            //                                           .colorScheme
            //                                           .primary
            //                                           .withOpacity(0.5),
            //                               size: ctrlItem['iconSize'],
            //                             ),
            //                           )
            //                         : Container(),
            //                   ),
            //           ),
            //         ),
            //       )
            // :
            // ctrlItem['useWidget'] == 'dropdown'
            //     ? DropdownButton(
            //         isExpanded: true,
            //         value: row[ctrlItem.colKey],
            //         items: ctrlItem['dropdownItems']
            //             .map<DropdownMenuItem<dynamic>>((item) {
            //           return DropdownMenuItem(
            //             value: item['value'],
            //             child: Text(item['label']),
            //           );
            //         }).toList(),
            //         onChanged: disabled
            //             ? null
            //             : (value) {
            //                 ctrlItem['onChanged'](value, row);
            //               },
            //       )
            // :
            // ctrlItem['useWidget'] == 'singleKey'
            //     ? ctrlItem['onTap'] == null
            //         ? Container()
            //         : InkWell(
            //             onTap: () {
            //               ctrlItem['onTap'](row);
            //             },
            //             child: Tooltip(
            //               message:
            //                   ctrlItem['detailTooltip'] ?? '',
            //               waitDuration:
            //                   const Duration(milliseconds: 500),
            //               child: Evs2ListText(
            //                 nonSelectable: true,
            //                 // parentListWgt: widget,
            //                 originalFullText: originalFullText,
            //                 width: width,
            //                 style: row[ctrlItem.colKey] ==
            //                         widget.currentItemId
            //                     ? TextStyle(
            //                         backgroundColor:
            //                             Theme.of(context)
            //                                 .colorScheme
            //                                 .primary,
            //                         fontSize: 15,
            //                         color: Colors.white,
            //                         fontWeight: FontWeight.w500,
            //                       )
            //                     : _listItemStyle.copyWith(
            //                         color: Theme.of(context)
            //                             .colorScheme
            //                             .primary,
            //                         fontWeight: FontWeight.w500,
            //                       ),
            //               ),
            //             ),
            //           )
            : Container(
                width: width /*+ 10*/,
                alignment: Alignment.centerLeft,
                child: ctrlItem.colWidgetType == PagColWidgetType.CUSTOM
                    ? Container(
                        decoration: (row['is_selected'] ?? false)
                            ? BoxDecoration(
                                border: Border.all(
                                  color: Theme.of(context).highlightColor,
                                  // Theme.of(context).colorScheme.primary,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(3),
                              )
                            : null,
                        child: ctrlItem.getCustomWidget?.call(row, _rows),
                      )
                    : Container(),
              ),
      );
    }

    return ListTile(
      // contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 0),
      // minVerticalPadding: 2,
      // hoverColor: _widgetIndex == index ? Colors.red : null,
      tileColor: _widgetIndex == index
          ? Theme.of(context).hintColor.withAlpha(25)
          : null,
      title: Container(
        // width: _width,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).hintColor, width: 0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          // crossAxisAlignment: CrossAxisAlignment.center,
          children: listItem,
        ),
      ),
    );
  }

  Widget getCellText({
    required String originalFullText,
    required double width,
    required TextStyle style,
    EdgeInsets padding = EdgeInsets.zero,
    Alignment alignment = Alignment.centerLeft,
    bool clickCopy = false,
    // required String fieldKey,
    // required Map<String, dynamic> modifiedRow,
    // required Function(bool) flagModified,
    // required bool unique,
    // required List<String> listValues,
    // required bool nonSelectable,
    // required bool clickCopy,
  }) {
    // String displayText = convertToDisplayString(originalFullText, width, style);

    return SizedBox(
      width: width,
      child: Padding(
        padding: padding,
        child: Align(
          alignment: alignment,
          child:
              // SelectableText.rich(
              //   TextSpan(
              //     text: displayText,
              //     style: style,
              //   ),
              // ),
              InkWell(
                onTap: !clickCopy
                    ? null
                    : () {
                        Clipboard.setData(
                          ClipboardData(text: originalFullText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                      },
                child: Text(
                  originalFullText,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ),
      ),
    );
  }

  Widget getCustomize() {
    // return
    // WgtListColumnCustomize(
    //   listConfig: _listConfig,
    //   onChanged: () {},
    //   onReset: () {},
    // );
    final useServerPreference =
        widget.sectionName.isNotEmpty &&
        widget.appConfig != null &&
        widget.loggedInUser != null &&
        widget.columnPrefProjectId != null;
    final customizeWidget = useServerPreference
        ? WgtPagListColumnCustomize2(
            appConfig: widget.appConfig!,
            loggedInUser: widget.loggedInUser!,
            projectId: widget.columnPrefProjectId!,
            prefKey: widget.sectionName,
            listController: widget.listController,
            listHeight: 220,
            defaultColumnVisibility: widget.defaultColumnVisibility,
            revision: widget.columnPrefRevision,
            onSet: (revision) {
              setState(() {
                _headerRefreshKey = UniqueKey();
                _listKey = UniqueKey();
                widget.onColCustomizeSet?.call();
              });
              widget.onColumnPrefRevisionChanged?.call(revision);
            },
          )
        : WgtPagListColumnCustomize(
            sectionName: widget.sectionName,
            listController: widget.listController,
            listHeight: 220,
            onChanged: (_) {},
            onSet: () {
              setState(() {
                _headerRefreshKey = UniqueKey();
                _listKey = UniqueKey();
                widget.onColCustomizeSet?.call();
              });
            },
          );
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: 'Customize columns',
        waitDuration: const Duration(milliseconds: 500),
        child: WgtPopupButton(
          width: 15,
          height: 15,
          popupWidth: 180,
          popupHeight: 285,
          direction: 'right',
          popupChild: customizeWidget,
          // getColumnSelection(),
          child: Icon(
            Icons.settings,
            size: 13,
            color: Theme.of(context).hintColor,
          ),
        ),
      ),
    );
  }

  Widget getColumnSelection() {
    List<Widget> columnSelection = [];
    // for (Map<String, dynamic> configItem in _listConfig) {
    for (MdlListColController configItem
        in widget.listController.listColControllerList) {
      // if (configItem['show'] == false) {
      //   continue;
      // }
      columnSelection.add(
        Row(
          children: [
            Transform.scale(
              scale: 0.8,
              child: Checkbox(
                value: configItem.showColumn,
                onChanged: (value) {
                  setState(() {
                    configItem.showColumn = value!;
                  });
                },
              ),
            ),
            Text(
              configItem.colTitle,
              style: TextStyle(
                fontSize: 13.5,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      );
    }
    return SingleChildScrollView(child: Column(children: columnSelection));
  }

  Widget getTagList({
    required Map<String, dynamic> row,
    required Map<String, dynamic> configItem,
    required String tagText,
    Color? tagColor,
    String? tagTooltip,
    required double width,
  }) {
    List<String> tagList = tagText.split(',');
    List<Widget> tagWidgets = [];
    for (String tag in tagList) {
      tagWidgets.add(
        getTag2(
          row: row,
          configItem: configItem,
          tagText: tag,
          tagColor: tagColor,
          tagTooltip: tagTooltip,
          width: width,
        ),
      );
    }
    return SizedBox(
      width: width,
      child: Row(mainAxisSize: MainAxisSize.min, children: tagWidgets),
    );
  }

  Widget getTag2({
    required Map<String, dynamic> row,
    required Map<String, dynamic> configItem,
    required String tagText,
    Color? tagColor,
    String? tagTooltip,
    required double width,
  }) {
    String tagLabel = '';
    Color tagColor = Colors.grey;
    if (configItem['col_key'] == 'portal_type_str' ||
        configItem['col_key'] == 'portal_type') {
      PagPortalType portalType = PagPortalType.byValue(tagText);
      tagLabel = portalType.tag;
      tagColor = portalType.color;
    } else if (configItem['col_key'] == 'service_type') {
      if (widget.itemKind == PagItemKind.meterGroup ||
          widget.itemType == PagDeviceCat.meterGroup) {
        MeterGroupServiceType meterGroupServiceType =
            MeterGroupServiceType.byValue(tagText);
        tagLabel = meterGroupServiceType.tag;
        tagColor = meterGroupServiceType.color.withAlpha(130);
      }
    } else if (configItem['col_key'] == 'assignment_type') {
      if (widget.itemKind == PagItemKind.meterGroup ||
          widget.itemType == PagDeviceCat.meterGroup) {
        EmsMeterGroupAssignmentType assignmentType =
            EmsMeterGroupAssignmentType.byValue(tagText);
        tagLabel = assignmentType.tag;
        tagColor = assignmentType.color.withAlpha(130);
      }
    } else if (configItem['col_key'] == 'soa_type' ||
        configItem['col_key'] == 'payment_soa_type') {
      final soaType = PaymentSoaType.byValue(tagText);
      if (soaType == PaymentSoaType.creditAdjustment)
        tagTooltip = soaType.label;
      tagLabel = soaType.tag;
      tagColor = soaType.color.withAlpha(130);
    } else if (configItem['col_key'] == 'lc_status') {
      if (widget.itemType is PagDeviceCat) {
        PagDeviceLsStatus deviceLsStatus = PagDeviceLsStatus.byValue(tagText);
        tagLabel = deviceLsStatus.tag;
        tagColor = deviceLsStatus.color.withAlpha(130);
      } else if (widget.itemType is PagFinanceType) {
        PagPaymentLcStatus financeLcStatus = PagPaymentLcStatus.byValue(
          tagText,
        );
        tagLabel = financeLcStatus.tag;
        tagColor = financeLcStatus.color.withAlpha(130);
      } else if (widget.itemType == PagItemKind.bill) {
        PagBillingLcStatus billingLcStatus = PagBillingLcStatus.byValue(
          tagText,
        );
        tagLabel = billingLcStatus.tag ?? '';
        tagColor =
            billingLcStatus.color?.withAlpha(130) ?? Colors.grey.withAlpha(130);
      } else if (widget.itemType == PagItemKind.tenant) {
        PagTenantLcStatus tenantLcStatus = PagTenantLcStatus.byValue(tagText);
        tagLabel = tenantLcStatus.tag;
        tagColor = tenantLcStatus.color.withAlpha(130);
      }
    } else if (widget.itemType == PagItemKind.role) {
      if (configItem['col_key'] == 'type') {
        PagRoleType roleStatus = PagRoleType.byValue(tagText);
        tagLabel = roleStatus.tag;
        tagColor = roleStatus.color.withAlpha(130);
      }
    } else if (widget.itemType == PagItemKind.bill) {
      if (configItem['col_key'] == 'payment_status') {
        PagBillPaymentStatus billPaymentStatus = PagBillPaymentStatus.byValue(
          tagText,
        );
        tagLabel = billPaymentStatus.tag ?? '';
        tagColor =
            billPaymentStatus.color?.withAlpha(130) ??
            Colors.grey.withAlpha(130);
      } else if (configItem['col_key'] == 'due_status') {
        PagBillDueStatus billDueStatus = PagBillDueStatus.byValue(tagText);
        tagLabel = billDueStatus.tag ?? '';
        tagColor =
            billDueStatus.color?.withAlpha(130) ?? Colors.grey.withAlpha(130);
      } else if (configItem['col_key'] == 'gen_type') {
        if (widget.itemType == PagItemKind.bill) {
          PagBillGenType billingGenType = PagBillGenType.byValue(tagText);
          tagLabel = billingGenType.tag ?? '';
          tagColor =
              billingGenType.color?.withAlpha(130) ??
              Colors.grey.withAlpha(130);
        }
      }
    } else if (widget.itemType == PagTariff.tariffPackage) {
      if (configItem['col_key'] == 'interest_start_date_type') {
        PagInterestStartDateType? interestStartDateType =
            PagInterestStartDateType.byValue(tagText);
        tagLabel = interestStartDateType?.tag ?? '';
        tagColor =
            interestStartDateType?.color.withAlpha(130) ??
            Colors.grey.withAlpha(130);
      } else if (configItem['col_key'] == 'interest_duration') {
        PagInterestDurationType? interestDurationType =
            PagInterestDurationType.byValue(tagText);
        tagLabel = interestDurationType?.tag ?? '';
        tagColor =
            interestDurationType?.color.withAlpha(130) ??
            Colors.grey.withAlpha(130);
      }
    } else if (configItem['col_key'] == 'entry_type') {
      final entryType = PagSoaEntryType.byValue(tagText);
      final credit = PaymentSoaType.creditAdjustment;
      final isCredit =
          entryType == PagSoaEntryType.payment &&
          paymentSoaTypeFor(row) == credit;
      tagLabel = isCredit ? credit.tag : entryType.tag;
      tagColor = isCredit ? credit.color : entryType.color;
      if (isCredit) tagTooltip = credit.label;
    } else if (configItem['col_key'] == 'comm_type') {
      PagMeterCommType commType = PagMeterCommType.byValue(tagText);
      tagLabel = commType.tag;
      tagColor = commType.color.withAlpha(130);
    } else if (configItem['col_key'] == 'payment_method' &&
        tagText == 'deposit_contra') {
      tagLabel = 'Deposit Contra';
      tagTooltip = 'Deposit Contra';
      tagColor = PaymentSoaType.creditAdjustment.color.withAlpha(130);
    } else if (configItem['col_key'] == 'payment_method') {
      final credit = PaymentSoaType.creditAdjustment;
      if (tagText == credit.value) {
        tagLabel = credit.tag;
        tagColor = credit.color.withAlpha(130);
        tagTooltip = '${credit.label} (non-cash)';
      } else {
        final paymentMethod = PagPaymentMethod.byValue(tagText);
        tagLabel = paymentMethod.tag;
        tagColor = paymentMethod.color.withAlpha(130);
      }
    } else if (widget.itemType is PagDeviceCat) {
      if (configItem['col_key'] == 'data_type') {
        MeterDataType deviceType = MeterDataType.byValue(tagText);
        tagLabel = deviceType.tag;
        tagColor = deviceType.color.withAlpha(130);
      }
    } else {
      tagLabel = tagText;
    }
    return Tooltip(
      message:
          tagTooltip ??
          configItem['getTooltip']?.call(row[configItem['fieldKey']]) ??
          '',
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        height: 23,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        margin: const EdgeInsets.only(right: 1),
        decoration: BoxDecoration(
          color: tagColor,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          tagLabel,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  Widget getTag({
    required Map<String, dynamic> row,
    required Map<String, dynamic> configItem,
    required String tagText,
    Color? tagColor,
    String? tagTooltip,
    required double width,
  }) {
    return Tooltip(
      message:
          tagTooltip ??
          configItem['getTooltip']?.call(row[configItem['fieldKey']]) ??
          '',
      waitDuration: const Duration(milliseconds: 300),
      child: SizedBox(
        width: width,
        child: Stack(
          children: [
            Container(
              // width: width,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color:
                    tagColor ??
                    configItem['getColor']?.call(row[configItem['fieldKey']]),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                tagText,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
