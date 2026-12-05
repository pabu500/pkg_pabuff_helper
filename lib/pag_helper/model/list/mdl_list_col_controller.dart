import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:material_ui/material_ui.dart';

import '../../def_helper/dh_scope.dart';
import '../../def_helper/dh_pag_acl.dart';

enum PagFilterWidgetType { INPUT, SELECT, DATE, DATETIME, INPUT_SELECT }

enum PagColWidgetType { TEXT, CHECKBOX, TAG, CUSTOM, TAG_LIST }

enum PagFilterGroupType {
  identity,
  types,
  location,
  datetime,
  status,
  spec,
  other,
  join,
}

enum PagFilterDataType { string, number, boolean, date, datetime }

class MdlListColController {
  late final String colKey;
  String? joinKey;
  String? asIsKey;
  bool includeColKeyAsFilter;
  bool includeColKeyAsGroupBy;
  String stringAgg;
  bool isMutable;
  bool isDisplayNameKey;
  String colTitle;
  String filterLabel;
  double colWidth;
  bool _showColumn;
  bool showEditPanel;
  bool showOnCard;
  bool showTimestampAsDate;
  bool showTime;
  int rowOnCard;
  int rowOrder = 1;
  bool showSort;
  String sortOrder;
  bool _hidden;
  List<String> hiddenAtPortalType;
  PagPortalType? currentPortalType;
  static const Object _absentSearchCast = Object();
  Object? _searchCast = _absentSearchCast;

  PagFilterWidgetType filterWidgetType;
  PagFilterGroupType filterGroupType;
  PagFilterDataType filterDataType;
  UniqueKey? filterResetKey;
  Map<String, dynamic>? filterValue;
  String? getListEpt;
  PagColWidgetType colWidgetType;
  // PagEditorWidgetType editorWidgetType;
  bool isDetailKey;
  bool isUnique;
  bool isClickCopy;
  bool isPaneKey;
  String colType;
  Color? colColor;
  Color? successColor;
  Color? errorColor;
  List<Map<String, dynamic>>? valueList;
  Function(Map<String, dynamic> row, String colKey)? getTag;
  bool pinned = false;
  Widget? Function(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> fullList,
  )?
  getCustomWidget;
  TextEditingController? filterWidgetController;
  PagScopeType? scopeType;
  String? align;
  EdgeInsets padding;
  bool useComma;
  int? decimal;
  String? Function(String)? validator;
  List<String>? contextExcludeList;
  List<String>? contextIncludeList;
  List<String>? contextRequiredOnLsList;
  List<PagScopeType> visibleAtScopeList;
  PagScopeType? currentScopeType;
  // bool requiredOnOnb;
  // bool requiredOnFormCreate;
  bool showInputOnFormCreate;
  bool showFilter;
  // List<Map<String, dynamic>>? opInfoList;
  Map<String, dynamic>? opInfo;
  bool isCompactFilter;
  bool showScanner;
  bool noSel;

  MdlListColController({
    required this.colKey,
    this.joinKey,
    this.asIsKey,
    this.includeColKeyAsFilter = true,
    this.includeColKeyAsGroupBy = true,
    this.stringAgg = '',
    this.isMutable = true,
    this.isDisplayNameKey = false,
    this.colTitle = '',
    this.filterLabel = '',
    this.colWidth = 0.0,
    this.showEditPanel = true,
    this.showOnCard = false,
    this.rowOnCard = 1,
    this.rowOrder = 1,
    this.showSort = false,
    this.sortOrder = 'desc',
    bool hidden = false,
    this.hiddenAtPortalType = const [],
    this.currentPortalType,
    this.filterWidgetType = PagFilterWidgetType.INPUT,
    this.showTimestampAsDate = false,
    this.showTime = true,
    this.filterGroupType = PagFilterGroupType.other,
    this.filterDataType = PagFilterDataType.string,
    this.getListEpt,
    this.filterResetKey,
    this.colWidgetType = PagColWidgetType.TEXT,
    // this.editorWidgetType = PagEditorWidgetType.INPUT,
    this.isUnique = false,
    this.isDetailKey = false,
    this.isClickCopy = false,
    this.isPaneKey = false,
    this.colType = 'string',
    this.colColor,
    this.successColor,
    this.errorColor,
    this.valueList,
    this.getTag,
    this.pinned = false,
    this.noSel = false,
    this.getCustomWidget,
    this.scopeType,
    this.align,
    this.padding = EdgeInsets.zero,
    this.decimal,
    this.useComma = false,
    this.validator,
    this.contextExcludeList,
    this.contextIncludeList,
    this.contextRequiredOnLsList,
    this.visibleAtScopeList = const [],
    this.currentScopeType,
    // this.requiredOnOnb = false,
    // this.requiredOnFormCreate = false,
    this.showInputOnFormCreate = false,
    this.showFilter = false,
    // this.opInfoList,
    this.opInfo,
    this.isCompactFilter = false,
    this.showScanner = false,
    bool showColumn = true,
  }) : _showColumn = showColumn,
       _hidden = hidden;

  bool get isHiddenAtPortal =>
      currentPortalType != null &&
      hiddenAtPortalType.contains(currentPortalType!.value);

  bool get hidden => _hidden || isHiddenAtPortal;
  set hidden(bool value) => _hidden = value;

  // Enforce portal restrictions even when saved preferences set visibility.
  bool get showColumn => _showColumn && !isHiddenAtPortal;
  set showColumn(bool value) => _showColumn = value;

  String formatDisplayValue(dynamic value) {
    final text = value?.toString() ?? '';
    if (filterGroupType == PagFilterGroupType.datetime &&
        (showTimestampAsDate || !showTime)) {
      final dateTime = value is DateTime ? value : DateTime.tryParse(text);
      if (dateTime != null) {
        return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
      }
    }
    return text;
  }

  //getter isJoinKey
  bool get isJoinKey => joinKey != null;

  // bool get showColumn => _showColumn && isVisibleAtScope(currentScopeType);

  // set showColumn(bool value) => _showColumn = value;

  // bool isVisibleAtScope(PagScopeType? currentScopeType) {
  //   return visibleAtScopeList.isEmpty ||
  //       (currentScopeType != null &&
  //           visibleAtScopeList.contains(currentScopeType));
  // }

  void prePopulateFilterValue() {
    if (valueList?.length == 1) {
      filterValue = valueList?.first;
    }
  }

  void resetFilter({Map<String, dynamic>? defaultFilterValue}) {
    filterValue = defaultFilterValue;
    filterWidgetController?.clear();
    filterResetKey = UniqueKey();
    prePopulateFilterValue();
  }

  void clearFilter() {
    valueList = [];
    filterValue = null;
    filterWidgetController?.clear();
    filterResetKey = UniqueKey();
  }

  bool requiredForOp(String op) {
    if (opInfo == null) {
      return false;
    }

    String? opType = opInfo?['op'];
    bool isValueRequired = opInfo?['is_value_required'] == 'true';

    return opType == op && isValueRequired;
  }

  factory MdlListColController.fromJson(
    Map<String, dynamic> json, {
    PagListContextType? listContextType,
    PagScopeType? currentScopeType,
    PagPortalType? currentPortalType,
  }) {
    String? colKey = json['colKey'] ?? json['col_key'] ?? json['fieldKey'];
    if (colKey == null) {
      throw Exception('col_key is missing');
    }

    dynamic isIncludeColKeyAsFilter =
        json['include_col_key_as_filter'] ?? 'true';
    if (isIncludeColKeyAsFilter is String) {
      isIncludeColKeyAsFilter = isIncludeColKeyAsFilter.toLowerCase() == 'true';
    }

    dynamic isIncludeColKeyAsGroupBy =
        json['include_col_key_as_group_by'] ?? 'true';
    if (isIncludeColKeyAsGroupBy is String) {
      isIncludeColKeyAsGroupBy =
          isIncludeColKeyAsGroupBy.toLowerCase() != 'false';
    }

    String stringAgg = json['string_agg'] ?? '';

    String isMutableStr = json['is_mutable'] ?? 'true';
    bool isMutable = isMutableStr.toLowerCase() == 'true';

    String isDisplayNameKeyStr = json['is_display_name_key'] ?? 'false';
    bool isDisplayNameKey = isDisplayNameKeyStr.toLowerCase() == 'true';

    String colTitle =
        json['colTitle'] ?? json['col_title'] ?? json['title'] ?? colKey;

    String filterLabel =
        json['filterLabel'] ??
        json['filter_label_flexi'] ??
        json['filter_label'] ??
        json['label'] ??
        colTitle;

    double width = 0.0;
    if (json['colWidth'] != null ||
        json['width'] != null ||
        json['col_width'] != 0.0) {
      dynamic widthValueStr =
          json['col_width'] ?? json['colWidth'] ?? json['width'];
      if (widthValueStr is double) {
        width = widthValueStr;
      } else if (widthValueStr is String) {
        width = double.parse(widthValueStr);
      }
    }

    String? colType;
    if (json['colType'] != null || json['col_type'] != null) {
      colType = json['col_type'] ?? json['colType'];
    }

    List<PagScopeType> visibleAtScopeList = [];
    final dynamic visibleAtScopeListValue = json['visible_at_scope_list'];
    if (visibleAtScopeListValue is List) {
      visibleAtScopeList = visibleAtScopeListValue
          .map((value) => PagScopeType.byValue(value.toString()))
          .toList();
    }
    bool isVisibleAtScope = true;
    if (visibleAtScopeList.isNotEmpty &&
        !visibleAtScopeList.contains(currentScopeType)) {
      isVisibleAtScope = false;
    }

    final hiddenAtPortalTypeValue = json['hidden_at_portal_type'];
    final hiddenAtPortalType = hiddenAtPortalTypeValue is List
        ? hiddenAtPortalTypeValue.map((value) => value.toString()).toList()
        : <String>[];
    final isHiddenAtPortal =
        currentPortalType != null &&
        hiddenAtPortalType.contains(currentPortalType.value);

    bool showColumn = isVisibleAtScope;
    bool showEditPanel = true;
    if (json['show'] != null) {
      dynamic showValue = json['show'];
      if (showValue is bool) {
        showColumn = showColumn && showValue;
      } else if (showValue is String) {
        showColumn = showColumn && showValue.toLowerCase() == 'true';
      }
    }

    showEditPanel = showColumn;

    if (json['show_edit_panel'] != null) {
      dynamic showEditPanelValue = json['show_edit_panel'];
      if (showEditPanelValue is bool) {
        showEditPanel = showEditPanelValue;
      } else if (showEditPanelValue is String) {
        showEditPanel = showEditPanelValue.toLowerCase() == 'true';
      }
    }

    bool permHidden = false;
    if (json['hidden'] != null) {
      dynamic custHiddenValue = json['hidden'];
      if (custHiddenValue is bool) {
        permHidden = custHiddenValue;
      } else if (custHiddenValue is String) {
        permHidden = custHiddenValue.toLowerCase() == 'true';
      }
    }

    if (permHidden || isHiddenAtPortal) {
      showEditPanel = false;
    }

    bool showSort = false;
    if (json['show_sort'] != null) {
      dynamic showSortValue = json['show_sort'];
      if (showSortValue is bool) {
        showSort = showSortValue;
      } else if (showSortValue is String) {
        showSort = showSortValue.toLowerCase() == 'true';
      }
    }

    String sortOrder = json['sort_order'] ?? 'desc';

    PagFilterWidgetType filterWidgetType = PagFilterWidgetType.INPUT;
    try {
      String? filterWidgetTypeStr = json['filter_widget_type'];
      if (filterWidgetTypeStr != null) {
        filterWidgetType = PagFilterWidgetType.values.byName(
          filterWidgetTypeStr.toUpperCase(),
        );
      }
    } catch (e) {
      dev.log('Error in parsing filter_widget_type: $e');

      rethrow;
    }

    PagFilterGroupType filterGroupType = PagFilterGroupType.other;
    try {
      if (json['filter_group_type'] != null) {
        String filterGroupTypeStr = json['filter_group_type'];
        filterGroupType = PagFilterGroupType.values.byName(filterGroupTypeStr);
      }
    } catch (e) {
      dev.log('Error in parsing filter_group_type: $e');

      rethrow;
    }

    String? getListEpt = json['getListEpt'] ?? json['get_list_ept'];

    PagColWidgetType colWidgetType = PagColWidgetType.TEXT;
    if (json['col_widget_type'] != null) {
      String colTypeStr = json['col_widget_type'];
      colWidgetType = PagColWidgetType.values.byName(colTypeStr.toUpperCase());
    }

    // PagEditorWidgetType editorWidgetType = PagEditorWidgetType.INPUT;
    // if (json['editorWidgetType'] != null) {
    //   String editorWidgetTypeStr = json['editorWidgetType'];
    //   editorWidgetType =
    //       PagEditorWidgetType.values.byName(editorWidgetTypeStr.toUpperCase());
    // }

    PagFilterDataType filterDataType = PagFilterDataType.string;
    if (json['filter_data_type'] != null) {
      String filterDataTypeStr = json['filter_data_type'];
      filterDataType = PagFilterDataType.values.byName(
        filterDataTypeStr.toLowerCase(),
      );
    }

    bool isUnique = false;
    if (json['is_unique'] != null) {
      dynamic isUniqueValue = json['is_unique'];
      if (isUniqueValue is bool) {
        isUnique = isUniqueValue;
      } else if (isUniqueValue is String) {
        isUnique = isUniqueValue.toLowerCase() == 'true';
      }
    }

    bool isDetailKey = false;
    if (json['is_detail_key'] != null) {
      dynamic isDetailKeyValue = json['is_detail_key'];
      if (isDetailKeyValue is bool) {
        isDetailKey = isDetailKeyValue;
      } else if (isDetailKeyValue is String) {
        isDetailKey = isDetailKeyValue.toLowerCase() == 'true';
      }
    }

    bool isClickCopy = false;
    if (json['is_click_copy'] != null) {
      dynamic isClickCopyValue = json['is_click_copy'];
      if (isClickCopyValue is bool) {
        isClickCopy = isClickCopyValue;
      } else if (isClickCopyValue is String) {
        isClickCopy = isClickCopyValue.toLowerCase() == 'true';
      }
    }

    List<Map<String, dynamic>> valueList = [];
    if (json['value_list'] != null) {
      dynamic valueListValue = json['value_list'];
      if (valueListValue is List) {
        valueList = List<Map<String, dynamic>>.from(valueListValue);
      }
    }

    List<String> contextExcludeList = [];
    if (json['context_exclude'] != null) {
      dynamic contextExcludeListValue = json['context_exclude'];
      if (contextExcludeListValue is List) {
        contextExcludeList = List<String>.from(
          contextExcludeListValue.map((e) => e.toString()),
        );
      }
    }

    List<String> contextIncludeList = [];
    if (json['context_include'] != null) {
      dynamic contextIncludeListValue = json['context_include'];
      if (contextIncludeListValue is List) {
        contextIncludeList = List<String>.from(
          contextIncludeListValue.map((e) => e.toString()),
        );
      }
    }

    if (listContextType != null) {
      if (contextExcludeList.contains(listContextType.value)) {
        showColumn = false;
      }
      if (contextIncludeList.isNotEmpty) {
        if (!contextIncludeList.contains(listContextType.value)) {
          showColumn = false;
        }
      }
    }

    List<String> contextRequiredOnLsList = [];
    if (json['context_required_on_ls'] != null) {
      dynamic contextRequiredOnLsListValue = json['context_required_on_ls'];
      if (contextRequiredOnLsListValue is List) {
        contextRequiredOnLsList = List<String>.from(
          contextRequiredOnLsListValue.map((e) => e.toString()),
        );
      }
    }

    Widget Function(
      Map<String, dynamic> row,
      List<Map<String, dynamic>> fullList,
    )?
    getCustomWidget;
    if (json['get_custom_widget'] != null) {
      dynamic customWidgetValue = json['get_custom_widget'];
      if (customWidgetValue is Function) {
        getCustomWidget =
            customWidgetValue
                as Widget Function(
                  Map<String, dynamic> row,
                  List<Map<String, dynamic>> fullList,
                );
      }
    }

    bool isPaneKey = false;
    if (json['is_pane_key'] != null) {
      dynamic isPaneKeyValue = json['is_pane_key'];
      if (isPaneKeyValue is bool) {
        isPaneKey = isPaneKeyValue;
      } else if (isPaneKeyValue is String) {
        isPaneKey = isPaneKeyValue.toLowerCase() == 'true';
      }
    }

    PagScopeType? scopeType;
    if (filterGroupType == PagFilterGroupType.location) {
      String scopeKey = colKey.replaceFirst('_label', '');
      scopeType = PagScopeType.byValue(scopeKey);
    }

    String? align;
    if (json['align'] != null) {
      dynamic alignValue = json['align'];
      if (alignValue is String) {
        align = alignValue;
      }
    }

    EdgeInsets padding = EdgeInsets.zero;
    dynamic paddingValue = json['padding'] ?? json['margin'];
    if (paddingValue is List && paddingValue.length == 4) {
      List<double?> values = paddingValue.map((value) {
        if (value is num) {
          return value.toDouble();
        }
        return double.tryParse(value.toString());
      }).toList();

      if (values.every((value) => value != null)) {
        padding = EdgeInsets.fromLTRB(
          values[0]!,
          values[1]!,
          values[2]!,
          values[3]!,
        );
      }
    }

    int? decimal;
    if (json['decimal'] != null) {
      dynamic decimalValue = json['decimal'];
      if (decimalValue is int) {
        decimal = decimalValue;
      } else if (decimalValue is String) {
        decimal = int.tryParse(decimalValue);
      }
    }

    bool showFilter = showColumn;
    if (json['show_filter'] != null) {
      dynamic showFilterValue = json['show_filter'];
      if (showFilterValue is bool) {
        showFilter = showFilterValue;
      } else if (showFilterValue is String) {
        showFilter = showFilterValue.toLowerCase() == 'true';
      }
    }

    bool showOnCard = false;
    if (json['show_on_card'] != null) {
      dynamic showOnCardValue = json['show_on_card'];
      if (showOnCardValue is bool) {
        showOnCard = showOnCardValue;
      } else if (showOnCardValue is String) {
        showOnCard = showOnCardValue.toLowerCase() == 'true';
      }
    }

    int rowOnCard = 1;
    if (json['row_on_card'] != null) {
      dynamic rowOnCardValue = json['row_on_card'];
      if (rowOnCardValue is int) {
        rowOnCard = rowOnCardValue;
      } else if (rowOnCardValue is String) {
        rowOnCard = int.tryParse(rowOnCardValue) ?? 1;
      }
    }

    bool showTimestampAsDate = false;
    if (json['show_timestamp_as_date'] != null) {
      dynamic showTimestampAsDateValue = json['show_timestamp_as_date'];
      if (showTimestampAsDateValue is bool) {
        showTimestampAsDate = showTimestampAsDateValue;
      } else if (showTimestampAsDateValue is String) {
        showTimestampAsDate = showTimestampAsDateValue.toLowerCase() == 'true';
      }
    }

    bool showTime = true;
    final showTimeValue = json['show_time'];
    if (showTimeValue is bool) {
      showTime = showTimeValue;
    } else if (showTimeValue is String) {
      showTime = showTimeValue.toLowerCase() == 'true';
    }

    int rowOrder = 0;
    if (json['row_order'] != null) {
      dynamic rowOrderValue = json['row_order'];
      if (rowOrderValue is int) {
        rowOrder = rowOrderValue;
      } else if (rowOrderValue is String) {
        rowOrder = int.tryParse(rowOrderValue) ?? 0;
      }
    }

    // List<Map<String, dynamic>>? opInfoList;
    // if (json['op_info_list'] != null) {
    //   dynamic opsInfoListValue = json['op_info_list'];
    //   if (opsInfoListValue is List) {
    //     opInfoList = List<Map<String, dynamic>>.from(opsInfoListValue);
    //   }
    // }

    // NOTE: op info is the result of filitering opInfoList by selectedOpType,
    // so we only need to store the filtered opInfo
    Map<String, dynamic>? opInfo;
    if (json['op_info'] != null) {
      dynamic opInfoValue = json['op_info'];
      if (opInfoValue is Map<String, dynamic>) {
        opInfo = opInfoValue;
      }
    }

    // bool requiredOnOnb = false;
    // if (json['required_on_onb'] != null) {
    //   dynamic requiredOnOnbValue = json['required_on_onb'];
    //   if (requiredOnOnbValue is bool) {
    //     requiredOnOnb = requiredOnOnbValue;
    //   } else if (requiredOnOnbValue is String) {
    //     requiredOnOnb = requiredOnOnbValue.toLowerCase() == 'true';
    //   }
    // }
    // bool requiredOnFormCreate = false;
    bool showInputOnFormCreate = false;
    if (json['op_info_list'] != null) {
      final dynamic opInfoListValue = json['op_info_list'];
      if (opInfoListValue is List) {
        final List<Map<String, dynamic>> opInfoList =
            List<Map<String, dynamic>>.from(opInfoListValue);
        for (final opInfo in opInfoList) {
          if (opInfo['op'] == 'form_create') {
            // requiredOnFormCreate = opInfo['is_value_required'] == 'true';
            // when there's opInfo for form_create,
            // we will show the input on form
            showInputOnFormCreate = true;
            break;
          }
        }
      }
    } else if (opInfo != null) {
      if (opInfo['op'] == 'form_create') {
        // requiredOnFormCreate = opInfo?['is_value_required'] == 'true';
        showInputOnFormCreate = true;
      }
    }

    bool isCompactFilter = false;
    if (json['compact_filter'] != null) {
      dynamic isCompactFilterValue = json['compact_filter'];
      if (isCompactFilterValue is bool) {
        isCompactFilter = isCompactFilterValue;
      } else if (isCompactFilterValue is String) {
        isCompactFilter = isCompactFilterValue.toLowerCase() == 'true';
      }
    }

    bool pinned = false;
    if (json['pinned'] != null) {
      final pinnedValue = json['pinned'];
      if (pinnedValue is bool) {
        pinned = pinnedValue;
      } else if (pinnedValue is String) {
        pinned = pinnedValue.toLowerCase() == 'true';
      }
    }

    bool showScanner = false;
    if (json['show_scanner'] != null) {
      dynamic showScannerValue = json['show_scanner'];
      if (showScannerValue is bool) {
        showScanner = showScannerValue;
      } else if (showScannerValue is String) {
        showScanner = showScannerValue.toLowerCase() == 'true';
      }
    }

    bool noSel = false;
    if (json['no_sel'] != null) {
      dynamic noSelValue = json['no_sel'];
      if (noSelValue is bool) {
        noSel = noSelValue;
      } else if (noSelValue is String) {
        noSel = noSelValue.toLowerCase() == 'true';
      }
    }

    final column = MdlListColController(
      colKey: colKey,
      joinKey: json['join_key'],
      asIsKey: json['as_is_key'],
      colTitle: colTitle,
      colType: colType ?? 'string',
      includeColKeyAsFilter: isIncludeColKeyAsFilter,
      includeColKeyAsGroupBy: isIncludeColKeyAsGroupBy,
      stringAgg: stringAgg,
      isMutable: isMutable,
      isDisplayNameKey: isDisplayNameKey,
      filterLabel: filterLabel,
      colWidth: width,
      showColumn: showColumn,
      showEditPanel: showEditPanel,
      showOnCard: showOnCard && !isHiddenAtPortal,
      rowOnCard: rowOnCard,
      showSort: showSort,
      sortOrder: sortOrder,
      hidden: permHidden,
      hiddenAtPortalType: hiddenAtPortalType,
      currentPortalType: currentPortalType,
      filterWidgetType: filterWidgetType,
      filterGroupType: filterGroupType,
      filterDataType: filterDataType,
      getListEpt: getListEpt,
      colWidgetType: colWidgetType,
      // editorWidgetType: editorWidgetType,
      isUnique: isUnique,
      isDetailKey: isDetailKey,
      isClickCopy: isClickCopy,
      valueList: valueList,
      getCustomWidget: getCustomWidget,
      isPaneKey: isPaneKey,
      scopeType: scopeType,
      align: align,
      padding: padding,
      decimal: decimal,
      contextExcludeList: contextExcludeList,
      contextIncludeList: contextIncludeList,
      contextRequiredOnLsList: contextRequiredOnLsList,
      visibleAtScopeList: visibleAtScopeList,
      currentScopeType: currentScopeType,
      // requiredOnOnb: requiredOnOnb,
      // requiredOnFormCreate: requiredOnFormCreate,
      showInputOnFormCreate: showInputOnFormCreate,
      showFilter: showFilter && !isHiddenAtPortal,
      showTimestampAsDate: showTimestampAsDate,
      showTime: showTime,
      rowOrder: rowOrder,
      isCompactFilter: isCompactFilter,
      pinned: pinned,
      showScanner: showScanner,
      // opInfoList: opInfoList,
      opInfo: opInfo,
      noSel: noSel,
    );
    if (json.containsKey('search_cast')) {
      column._searchCast = json['search_cast'];
    }
    return column;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['col_key'] = colKey;
    data['join_key'] = joinKey;
    data['as_is_key'] = asIsKey;
    // need be to handle both bool and string
    data['include_col_key_as_filter'] = includeColKeyAsFilter.toString();
    data['include_col_key_as_group_by'] = includeColKeyAsGroupBy.toString();
    data['string_agg'] = stringAgg;
    data['is_mutable'] = isMutable.toString();
    data['is_display_name_key'] = isDisplayNameKey.toString();
    data['col_title'] = colTitle;
    data['col_type'] = colType;
    data['filter_label'] = filterLabel;
    data['col_width'] = colWidth;
    data['show_column'] = showColumn.toString();
    data['show_edit_panel'] = showEditPanel.toString();
    data['show_on_card'] = showOnCard.toString();
    data['row_on_card'] = rowOnCard;
    data['show_sort'] = showSort.toString();
    // data['custHidden'] = hidden.toString();
    data['hidden'] = _hidden.toString();
    data['hidden_at_portal_type'] = hiddenAtPortalType;
    data['col_widget_type'] = colWidgetType.name;
    data['filter_widget_type'] = filterWidgetType.name;
    if (!identical(_searchCast, _absentSearchCast)) {
      data['search_cast'] = _searchCast;
    }
    // data['editorWidgetType'] = editorWidgetType.name;
    data['filter_group_type'] = filterGroupType.name;
    data['align'] = align;
    data['padding'] = [
      padding.left.toString(),
      padding.top.toString(),
      padding.right.toString(),
      padding.bottom.toString(),
    ];
    data['decimal'] = decimal;
    data['context_exclude'] = contextExcludeList;
    data['context_include'] = contextIncludeList;
    data['context_required_on_ls'] = contextRequiredOnLsList;
    data['visible_at_scope_list'] = visibleAtScopeList
        .map((scopeType) => scopeType.value)
        .toList();
    data['filter_data_type'] = filterDataType.name;
    // data['required_on_onb'] = requiredOnOnb.toString();
    // data['required_on_form_create'] = requiredOnFormCreate.toString();
    data['show_input_on_form_create'] = showInputOnFormCreate.toString();
    data['show_filter'] = showFilter.toString();
    data['show_timestamp_as_date'] = showTimestampAsDate.toString();
    data['show_time'] = showTime.toString();
    data['row_order'] = rowOrder;
    // data['op_info_list'] = opInfoList;
    data['op_info'] = opInfo;
    data['is_compact_filter'] = isCompactFilter.toString();
    data['pinned'] = pinned.toString();
    data['show_scanner'] = showScanner.toString();
    data['no_sel'] = noSel.toString();

    return data;
  }
}
