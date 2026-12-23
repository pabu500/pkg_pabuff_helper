import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/def_helper/dh_pag_tenant.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_meter_group_assignment_item.dart';
import 'package:buff_helper/xt_ui/style/evs2_colors.dart';
import 'package:buff_helper/xt_ui/wdgt/info/get_error_text_prompt.dart';
import 'package:buff_helper/xt_ui/wdgt/wgt_pag_wait.dart';
import 'package:buff_helper/xt_ui/xt_helpers.dart';

import '../../../../up_helper/exceptions.dart';
import '../../../comm/comm_ex.dart';
import '../../../comm/pag_be_api_base.dart';
import '../../../def_helper/dh_meter_group.dart';
import '../../../def_helper/dh_ems_meter_allocation.dart';
import '../../../model/mdl_pag_app_config.dart';
import '../../../model/mdl_pag_app_context.dart';
import '../../wgt_comm_button.dart';
import '../../../../xt_ui/style/xt_colors.dart';
import '../../../../xt_ui/wdgt/show_model_bottom_sheet.dart';
import 'meter_button_styles.dart';
import 'wgt_change_meters.dart';
import 'wgt_meter_history.dart';

class WgtEmsMeterGroupAssignment extends StatefulWidget {
  const WgtEmsMeterGroupAssignment({
    super.key,
    required this.appContext,
    this.manualBillingBuilder,
    required this.appConfig,
    required this.strItemGroupIndex,
    required this.itemName,
    required this.itemLabel,
    required this.itemScope,
    required this.meterType,
    this.itemInfo,
    this.onScopeTreeUpdate,
    this.onUpdate,
  });

  final MdlPagAppContext appContext;
  final Widget Function(MeterRow tenant)? manualBillingBuilder;
  final MdlPagAppConfig appConfig;
  final String strItemGroupIndex;
  final String itemName;
  final String itemLabel;
  final String meterType;
  final Map<String, dynamic>? itemInfo;
  final MdlPagScope itemScope;
  final Function? onScopeTreeUpdate;
  final Function? onUpdate;

  @override
  State<WgtEmsMeterGroupAssignment> createState() =>
      _WgtEmsMeterGroupAssignmentState();
}

class _WgtEmsMeterGroupAssignmentState
    extends State<WgtEmsMeterGroupAssignment> {
  late final MdlPagUser? loggedInUser;

  final double width = 395.0;

  bool _isScopeMatchingListFetching = false;
  bool _isScopeMatchingItemListFetched = false;
  bool _modified = false;
  String _fetchErrorText = '';

  bool _isCommitting = false;
  bool _isCommitted = false;
  String _commitErrorText = '';

  List<Map<String, dynamic>>? _itemGroupScopeMatchingItemList;
  // List<Map<String, dynamic>>? _itemGroupItemList;
  List<Map<String, dynamic>>? _scopeMismatchItemList;

  // String? _selectedMeterIndexStr;
  bool _isFetchingAllAssignmentInfo = false;
  bool _isAllAssignmentInfoFetched = false;
  String _assignmentType = '';
  Map<String, dynamic>? _currentTenantInfo;

  MeterRow? _changeInfo;
  MeterChangeResult? _changeResult;
  bool get _billed => _changeInfo?['billed'] == true;
  List<MeterRow> get _active =>
      List<MeterRow>.from(_changeInfo?['active'] ?? []);
  List<MeterRow> get _ended => List<MeterRow>.from(_changeInfo?['ended'] ?? []);

  Future<MeterRow> _changeRequest([MeterRow? change]) async {
    final user = loggedInUser!;
    final op = change == null ? 'read' : 'update';
    return await ex(
      endpoint: change == null
          ? PagUrlBase.eptChangeMeterInfo
          : PagUrlBase.eptChangeMeters,
      crudType: op,
      opStr: change == null ? 'read meter changes' : 'change meters',
      user: user,
      structuredErrors: true,
      appConfig: widget.appConfig,
      queryMap: {
        'scope': user.selectedScope.toScopeMap(),
        'meter_group_id': widget.strItemGroupIndex,
        if (change != null) 'tenant_id': _currentTenantInfo!['id'].toString(),
        ...?change,
      },
      svcClaim: MdlPagSvcClaim(
        username: user.username,
        userId: user.id,
        roleId: user.selectedRole?.id,
        roleName: user.selectedRole?.name,
        roleLabel: user.selectedRole?.label,
        scope: '',
        target: '',
        operation: op,
      ),
    ).timeout(const Duration(seconds: 60)) as MeterRow;
  }

  Future<void> _changeMeters() async {
    final activeIds = _active.map((m) => m['item_id'].toString()).toSet();
    final result = await showDialog<MeterChangeResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WgtChangeMeters(
        groupName: widget.itemName,
        info: _changeInfo!,
        candidates: [
          for (final m in _itemGroupScopeMatchingItemList!)
            if (!activeIds.contains(m['item_id'].toString()) &&
                m['meter_type']?.toString().toLowerCase() ==
                    widget.meterType.toLowerCase())
              m,
        ],
        submit: _changeRequest,
      ),
    );
    if (!mounted || result == null) return;
    _changeResult = result;
    _reload();
  }

  List<MeterRow> get _history =>
      List<MeterRow>.from(_changeInfo?['history'] ?? []);

  Future<void> _openHistory([MeterRow? meter]) async {
    final entries = _history;
    if (meter != null) {
      final side = meter['ended_at'] == null ? 'added' : 'removed';
      final date = meter['ended_at'] ?? meter['started_at'];
      entries.removeWhere(
        (e) =>
            e[side].toString() != meter['item_id'].toString() ||
            e['effective'] != date,
      );
    }
    if (entries.isEmpty) return;
    final title =
        "${_currentTenantInfo?['label']} / ${widget.itemName} / ${widget.meterType}";
    final event = await showDialog<MeterRow>(
      context: context,
      builder: (_) => MeterHistory(entries: entries, title: title),
    );
    if (!mounted || event == null) return;
    final result = await showDialog<MeterChangeResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UndoMeterChange(
        event: event,
        title: title,
        today: _changeInfo!['today'],
        submit: _changeRequest,
      ),
    );
    if (!mounted || result == null) return;
    _changeResult = result;
    _reload();
  }

  void _reload() {
    setState(() {
      _itemSnFilterController.clear();
      _itemSnFilterStr = '';
      _changeInfo = null;
      _fetchErrorText = '';
      _isScopeMatchingItemListFetched = false;
      _isAllAssignmentInfoFetched = false;
      _itemGroupScopeMatchingItemList = null;
      _scopeMismatchItemList = null;
    });
    _doAutoPopulate();
  }

  Widget _notice() {
    final theme = Theme.of(context);
    final result = _changeResult;
    if (_changeInfo?['can_change'] == false) {
      return const Text(
        'Read only. Meter group update permission is required to change meters.',
      );
    }
    if (result == null) {
      return Text(
        'Meter group assignments are read-only (used by billing). Use Change meters… to replace, remove or add a meter from a date.',
        style: TextStyle(color: theme.hintColor),
        textAlign: TextAlign.center,
      );
    }
    if (result.summary == null) {
      return Text(
        'Save outcome unknown. Check the refreshed assignments before retrying.',
        style: TextStyle(color: theme.colorScheme.error),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      color: xtLightGreen2.withAlpha(32),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Icon(
            Icons.check,
            color: theme.brightness == Brightness.dark
                ? xtLightGreen1
                : xtLightGreen2,
          ),
          Text(result.summary!),
          if (result.mode != null && result.manual) Text(amrGuidance(result.mode!)),
          if (result.manual && widget.manualBillingBuilder != null && result.mode != null)
            OutlinedButton(
              style: MeterButtonStyles.outlined(context),
              onPressed: () => xtShowModelBottomSheet(
                context,
                widget.manualBillingBuilder!(_currentTenantInfo!),
              ),
              child: const Text('Open manual meter billing'),
            )
          else if (result.manual && widget.manualBillingBuilder != null)
            FilledButton(
              style: MeterButtonStyles.primary,
              onPressed: () => xtShowModelBottomSheet(
                context,
                widget.manualBillingBuilder!(_currentTenantInfo!),
              ),
              child: const Text('Open manual meter billing'),
            ),
        ],
      ),
    );
  }

  // The ordinary scope search can lag a write. Use primary rows for membership
  // and history, retaining scope metadata and the existing search candidates.
  List<MeterRow> _displayMeters() {
    if (!_billed) return _itemGroupScopeMatchingItemList!;
    final scope = {
      for (final m in [
        ...?_itemGroupScopeMatchingItemList,
        ...?_scopeMismatchItemList,
      ])
        m['item_id'].toString(): m,
    };
    final rows = <MeterRow>[];
    final ids = <String>{};
    for (final m in [..._active, ..._ended]) {
      final id = m['item_id'].toString();
      ids.add(id);
      rows.add({
        'project_name': widget.itemScope.projectName,
        'project_id': widget.itemScope.projectId,
        ...?scope[id],
        ...m,
        'is_assigned_to_this_meter_group': m['ended_at'] == null,
        'locked_share': m['percentage'],
      });
    }
    return [
      ...rows,
      for (final m in _itemGroupScopeMatchingItemList!)
        if (!ids.contains(m['item_id'].toString())) m,
    ];
  }

  bool get _isAssignmentImmutable {
    final normalizedType = _assignmentType.toLowerCase();
    return normalizedType.endsWith('_onb_1on1') ||
        normalizedType.endsWith('_onb_ind_loc_1on1');
  }

  final TextEditingController _itemSnFilterController = TextEditingController();
  String _itemSnFilterStr = '';

  UniqueKey? _mgAssignmentItemKey;

  Future<void> _doAutoPopulate() async {
    if (_isScopeMatchingListFetching) {
      return;
    }

    Map<String, dynamic> queryMap = {
      'scope': loggedInUser!.selectedScope.toScopeMap(),
      'item_group_id': widget.strItemGroupIndex,
      'service_type': widget.appContext.appContextType == PagAppContextType.ems
          ? MeterGroupServiceType.ems.value
          : widget.appContext.appContextType == PagAppContextType.evs
          ? MeterGroupServiceType.evs.value
          : MeterGroupServiceType.unknown.value,
    };

    _isScopeMatchingListFetching = true;
    try {
      final result = await ex(
        endpoint: PagUrlBase.eptPagGetEmsMeterGroupScopeMeterList,
        crudType: 'read',
        opStr: 'get scope matching meter list',
        appConfig: widget.appConfig,
        queryMap: queryMap,
        svcClaim: MdlPagSvcClaim(
          username: loggedInUser!.username,
          roleId: loggedInUser!.selectedRole?.id,
          roleName: loggedInUser!.selectedRole?.name,
          roleLabel: loggedInUser!.selectedRole?.label,
          userId: loggedInUser!.id,
          scope: '',
          target: '',
          operation: 'read',
        ),
      );
      // list of items that are matching the item group scope
      final itemGroupScopeMatchingItemList =
          result['item_group_scope_matching_item_list'];
      if (itemGroupScopeMatchingItemList == null) {
        throw Exception('item_group_scope_matching_item_list is null');
      }
      final scopeMismatchItemList = result['scope_mismatch_item_list'];
      if (scopeMismatchItemList == null) {
        throw Exception('scope_mismatch_item_list is null');
      }
      _assignmentType =
          result['item_group_assignment_type']?.toString() ?? _assignmentType;
      if (result.containsKey('item_group_tenant_info')) {
        _currentTenantInfo = Map<String, dynamic>.from(
          result['item_group_tenant_info'] ?? {},
        );
      }
      _itemGroupScopeMatchingItemList = List<Map<String, dynamic>>.from(
        itemGroupScopeMatchingItemList,
      );
      _scopeMismatchItemList = List<Map<String, dynamic>>.from(
        scopeMismatchItemList,
      );

      // An empty group's scope response may omit the tenant. The change
      // endpoint checks the group owner and billing links independently.
      final status = _currentTenantInfo?['lc_status']?.toString().trim() ?? '';
      if (widget.appContext.appContextType == PagAppContextType.ems &&
          queryMap['scope']['project_name'] == 'cw_p2' &&
          (status.isEmpty || status == 'normal')) {
        _changeInfo = await _changeRequest();
        if (_billed) _currentTenantInfo = _changeInfo!['tenant'];
      }
      _sortItemGroupScopeMatchingItemList();
      for (Map<String, dynamic> itemInfo in _itemGroupScopeMatchingItemList!) {
        // itemInfo['assigned'] = false;
        String meterType = itemInfo['meter_type'] ?? '';
        bool hasMeterTypeMismatch = meterType != widget.meterType;
        itemInfo['meter_type_mismatch'] = hasMeterTypeMismatch;
      }
    } catch (e) {
      dev.log(e.toString());
      _fetchErrorText = getErrorText(
        e,
        defaultErrorText: 'Error fetching item group data',
      );
      _changeInfo = null;
    } finally {
      if (mounted) {
        setState(() {
          _isScopeMatchingListFetching = false;
          _isScopeMatchingItemListFetched = true;
        });
      }
    }
  }

  // for ems, meter to meter group assignment should involve tenant assignment as well
  Future<void> _getMeterAssignment(Map<String, dynamic> itemInfo) async {
    if (itemInfo['is_fetching'] ?? false) {
      return;
    }

    Map<String, dynamic> queryMap = {
      'scope': loggedInUser!.selectedScope.toScopeMap(),
      'meter_id': itemInfo['item_id'],
    };

    if (!mounted) return;
    setState(() {
      itemInfo['is_fetching'] = true;
      itemInfo.remove('assignment_fetch_error');
    });
    try {
      final result = await ex(
        endpoint: PagUrlBase.eptPagGetMeterTenantAssignment,
        structuredErrors: true,
        crudType: 'read',
        opStr: 'get meter assignment',
        appConfig: widget.appConfig,
        queryMap: queryMap,
        svcClaim: MdlPagSvcClaim(
          username: loggedInUser!.username,
          roleId: loggedInUser!.selectedRole?.id,
          roleName: loggedInUser!.selectedRole?.name,
          roleLabel: loggedInUser!.selectedRole?.label,
          userId: loggedInUser!.id,
          scope: '',
          target: '',
          operation: 'read',
        ),
      );
      final meterTenantAssignmentList = result;
      itemInfo['assignment'] = meterTenantAssignmentList;
      itemInfo['info_fetched'] = true;
    } catch (e) {
      dev.log(e.toString());
      itemInfo['assignment_fetch_error'] = getErrorText(
        e,
        defaultErrorText: 'Unable to load meter assignments. Please try again.',
      );
      rethrow;
    } finally {
      itemInfo['is_fetching'] = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _doCommit() async {
    if (_isCommitting) {
      return;
    }
    // filter out items that are not modified
    final List<Map<String, dynamic>> assignmentList =
        _itemGroupScopeMatchingItemList!
            .where(
              (item) =>
                  item['updated_meter_assignment_to_this_meter_group'] != null,
            )
            // .where((item) => item['percentage_new'] != item['percentage'])
            .toList();
    if ((_scopeMismatchItemList ?? []).isNotEmpty) {
      assignmentList.clear();
      assignmentList.addAll(
        _scopeMismatchItemList!
            .where(
              (item) =>
                  item['updated_meter_assignment_to_this_meter_group'] != null,
            )
            .toList(),
      );
    }
    Map<String, dynamic> queryMap = {
      'scope': loggedInUser!.selectedScope.toScopeMap(),
      'service_type': widget.appContext.appContextType == PagAppContextType.ems
          ? MeterGroupServiceType.ems.value
          : widget.appContext.appContextType == PagAppContextType.evs
          ? MeterGroupServiceType.evs.value
          : MeterGroupServiceType.unknown.value,
      'item_group_id': widget.strItemGroupIndex,
      'item_assignment_list': assignmentList,
    };
    var committed = false;
    setState(() {
      _isCommitting = true;
      _commitErrorText = '';
    });
    try {
      await ex(
        endpoint: PagUrlBase.eptUpdateEmsMeterGroupMeterList,
        user: loggedInUser,
        crudType: 'update',
        opStr: 'commit meter group assignment',
        appConfig: widget.appConfig,
        queryMap: queryMap,
        svcClaim: MdlPagSvcClaim(
          username: loggedInUser!.username,
          roleId: loggedInUser!.selectedRole?.id,
          roleName: loggedInUser!.selectedRole?.name,
          roleLabel: loggedInUser!.selectedRole?.label,
          userId: loggedInUser!.id,
          scope: '',
          target: '',
          operation: 'update',
        ),
      );

      committed = true;
      for (final itemInfo in [
        ...?_itemGroupScopeMatchingItemList,
        ...?_scopeMismatchItemList,
      ]) {
        itemInfo.remove('assignment');
        // itemInfo.remove('assignment_new');
        itemInfo.remove('updated_meter_assignment_to_this_meter_group');
        itemInfo.remove('is_fetching');
        itemInfo.remove('info_fetched');
        itemInfo.remove('assignment_error_message');
        itemInfo.remove('assignment_fetch_error');
      }
    } catch (e) {
      dev.log(e.toString());
      setState(() {
        _commitErrorText = getErrorText(e, defaultErrorText: 'Commit error');
      });
    } finally {
      setState(() {
        _isCommitting = false;
        _isCommitted = committed;
        if (committed) _modified = false;
        // _selectedMeterIndexStr = null;
        _mgAssignmentItemKey = UniqueKey(); // reset the key to force rebuild of the assignment item widget
      });
    }
  }

  bool _checkModified({String assignmentErrorMessage = ''}) {
    final items = (_scopeMismatchItemList ?? []).isNotEmpty
        ? _scopeMismatchItemList!
        : _itemGroupScopeMatchingItemList ?? [];
    var modified = false;
    for (final item in items) {
      final update = item['updated_meter_assignment_to_this_meter_group'];
      if (update == null) continue;
      if ((item['assignment_error_message'] ?? '').isNotEmpty) {
        setState(() => _modified = false);
        return false;
      }
      final assignments = List<Map<String, dynamic>>.from(
        item['assignment'] ?? [],
      );
      final original = assignments
          .where(
            (assignment) =>
                assignment['meter_group_id']?.toString() ==
                widget.strItemGroupIndex,
          )
          .firstOrNull;
      final oldPercentage =
          meterAllocationPercentage(original?['percentage']) ?? 0;
      final newPercentage =
          meterAllocationPercentage(update['percentage']) ?? 0;
      modified = modified || (newPercentage - oldPercentage).abs() > 0.000001;
    }
    setState(() => _modified = modified);
    return modified;
  }

  bool _showItem(MeterRow item) => matchesMeterSerial(item, _itemSnFilterStr);

  Future<void> _checkAllAssignments() async {
    if (_isFetchingAllAssignmentInfo) return;

    setState(() {
      _isFetchingAllAssignmentInfo = true;
      _isAllAssignmentInfoFetched = false;
    });

    for (var itemInfo in _itemGroupScopeMatchingItemList ?? []) {
      if (!mounted) return;
      if (itemInfo['info_fetched'] == true) continue;
      try {
        await _getMeterAssignment(itemInfo);
      } catch (e) {
        dev.log('Error fetching assignment for item ${itemInfo['id']}: $e');
      }
    }

    if (!mounted) return;
    // sort meters assigned to this meter group to the top
    dev.log('Sorting meter group assignments');
    _sortItemGroupScopeMatchingItemList();

    setState(() {
      _isFetchingAllAssignmentInfo = false;
      _isAllAssignmentInfoFetched =
          _itemGroupScopeMatchingItemList?.every(
            (item) => item['info_fetched'] == true,
          ) ??
          false;
    });
  }

  void _sortItemGroupScopeMatchingItemList() {
    _itemGroupScopeMatchingItemList?.sort((a, b) {
      final rankComparison = _getMeterAssignmentSortRank(a)
          .compareTo(_getMeterAssignmentSortRank(b));
      if (rankComparison != 0) {
        return rankComparison;
      }

      final nameA = (a['item_name']?.toString() ?? '').toLowerCase();
      final nameB = (b['item_name']?.toString() ?? '').toLowerCase();
      final nameComparison = nameA.compareTo(nameB);
      if (nameComparison != 0) {
        return nameComparison;
      }

      final meterSnA = a['meter_sn']?.toString() ?? '';
      final meterSnB = b['meter_sn']?.toString() ?? '';
      return meterSnA.compareTo(meterSnB);
    });
  }

  int _getMeterAssignmentSortRank(Map<String, dynamic> item) {
    final assignmentList = item['assignment'];
    final assignedMeterGroupId =
        item['meter_group_id'] ?? item['assigned_item_group_id'];
    final assignedToThisMeterGroup =
        _isTrue(item['is_assigned_to_this_meter_group']) ||
        assignedMeterGroupId?.toString() == widget.strItemGroupIndex ||
        (assignmentList is List &&
            assignmentList.any(
              (assignment) =>
                  assignment is Map &&
                  assignment['meter_group_id']?.toString() ==
                      widget.strItemGroupIndex,
            ));

    if (assignedToThisMeterGroup) {
      return 0;
    }

    final assignedToAnyMeterGroup =
        _isTrue(item['is_assigned_to_meter_group']) ||
        (assignedMeterGroupId?.toString() ?? '').isNotEmpty ||
        (assignmentList is List && assignmentList.isNotEmpty);
    return assignedToAnyMeterGroup ? 2 : 1;
  }

  bool _isTrue(dynamic value) {
    final normalizedValue = value?.toString().toLowerCase();
    return value == true || normalizedValue == 'true' || normalizedValue == '1';
  }

  @override
  void initState() {
    super.initState();

    loggedInUser = Provider.of<PagUserProvider>(
      context,
      listen: false,
    ).currentUser;
    _assignmentType = widget.itemInfo?['assignment_type']?.toString() ?? '';
    if (widget.itemInfo?['tenant_id'] != null ||
        (widget.itemInfo?['tenant_name']?.toString() ?? '').isNotEmpty) {
      _currentTenantInfo = {
        'id': widget.itemInfo?['tenant_id'],
        'name': widget.itemInfo?['tenant_name'],
        'label': widget.itemInfo?['tenant_label'],
        'lc_status': widget.itemInfo?['tenant_lc_status'],
      };
    }
    _doAutoPopulate();
  }

  @override
  void dispose() {
    _itemSnFilterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // height: 500,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Symbols.assignment_ind, color: Colors.transparent),
              getItemGroupInfo(),
              IconButton(
                icon: const Icon(Symbols.close),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
          const Divider(thickness: 0.5),
          verticalSpaceTiny,
          getOpRow(),
          if (_billed) ...[
            verticalSpaceSmall,
            _notice(),
            if (_active.isEmpty && _ended.isNotEmpty)
              Text(
                "No active meters since ${meterDate(_ended.first['ended_at'])}",
              ),
          ],
          verticalSpaceSmall,
          Text(
            'List of meters matching the scope of this meter group:',
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 5.0),
            child: getAssignmentOpList(),
          ),
          if (_history.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: MeterButtonStyles.text(context),
                onPressed: () => _openHistory(),
                icon: const Icon(Icons.history),
                label: Text('Change history (${_history.length})'),
              ),
            ),
        ],
      ),
    );
  }

  Widget getAssignmentOpList() {
    if (_fetchErrorText.isNotEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_changeResult != null)
            Text(
              _changeResult!.summary ??
                  'Save outcome unknown. Refresh assignments before retrying.',
            ),
          getErrorTextPrompt(context: context, errorText: _fetchErrorText),
          OutlinedButton(
            style: MeterButtonStyles.outlined(context),
            onPressed: _reload,
            child: const Text('Refresh assignments'),
          ),
        ],
      );
    }
    if (!_isScopeMatchingItemListFetched) return const WgtPagWait();
    return completedWidget();
  }

  Widget completedWidget() {
    double listHeight = 500;
    if (_scopeMismatchItemList?.isNotEmpty ?? false) {
      listHeight = (_scopeMismatchItemList ?? []).length * 120.0;
    }
    return Container(
      height: _billed
          ? (MediaQuery.sizeOf(context).height - (_history.isEmpty ? 350 : 400))
                .clamp(120.0, 650.0)
          : listHeight + 150,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).hintColor.withAlpha(50)),
        borderRadius: BorderRadius.circular(5),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 5),
      child: !_billed && (_scopeMismatchItemList ?? []).isNotEmpty
          ?
            // resolve scope mismatch item list
            getScopeMismatchItemList(listHeight)
          : getScopeItemList(),
    );
  }

  Widget getScopeMismatchItemList(double listHeight) {
    List<Widget> itemWidgetList = [];
    for (Map<String, dynamic> itemInfo in (_scopeMismatchItemList ?? [])) {
      itemWidgetList.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
          child: WgtMeterGroupAssignmentItem(
            key: _mgAssignmentItemKey,
            appConfig: widget.appConfig,
            loggedInUser: loggedInUser!,
            itemInfo: itemInfo,
            strItemGroupIndex: widget.strItemGroupIndex,
            assignmentReadOnly:
                _isAssignmentImmutable ||
                _currentTenantInfo?['lc_status'] == 'offb',
            currentTenantInfo: _currentTenantInfo,
            meterGroupName: widget.itemName,
            meterGroupLabel: widget.itemLabel,
            getMeterAssignment: _getMeterAssignment,
            onModified: (assignmentErrorMessage) {
              _checkModified(assignmentErrorMessage: assignmentErrorMessage);
            },
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.error,
          width: 5,
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Column(
        children: [
          Text(
            'The following list contains the meter(s) with mismatched scope to the meter group',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 18,
            ),
          ),
          Text(
            'Clear this scope mismatch list before assignment op',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 18,
            ),
          ),
          verticalSpaceSmall,
          SizedBox(
            height: listHeight,
            child: ListView.builder(
              // shrinkWrap: true,
              // itemExtent: 35,
              itemCount: itemWidgetList.length,
              itemBuilder: (context, index) {
                return itemWidgetList[index];
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget getOpRow() {
    bool tooManyRows = false;
    if ((_itemGroupScopeMatchingItemList != null) &&
        _itemGroupScopeMatchingItemList!.length > 20) {
      tooManyRows = true;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Tooltip(
          message: tooManyRows
              ? 'Too many rows to check all assignments, please filter the list first'
              : _isAllAssignmentInfoFetched
              ? 'All assignment info fetched'
              : 'Check assignment info for all meters',
          waitDuration: const Duration(milliseconds: 500),
          child: WgtCommButton(
            label: 'Check All Assignments',
            inComm: _isFetchingAllAssignmentInfo,
            height: 35,
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSecondary,
              fontSize: 15,
            ),
            onPressed:
                (_itemGroupScopeMatchingItemList ?? []).isEmpty ||
                    _isFetchingAllAssignmentInfo ||
                    _isAllAssignmentInfoFetched ||
                    tooManyRows
                ? null
                : () async {
                    await _checkAllAssignments();
                  },
          ),
        ),
        horizontalSpaceSmall,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: SizedBox(
            width: 180,
            height: 39,
            child: TextField(
              controller: _itemSnFilterController,
              readOnly:
                  _isCommitting ||
                  _isCommitted ||
                  {_itemGroupScopeMatchingItemList ?? []}.isEmpty,
              decoration: InputDecoration(
                hintText: 'Meter S/N',
                hintStyle: TextStyle(
                  color: Theme.of(context).hintColor,
                ), // prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  dev.log('Filter string changed to: $value');
                  _itemSnFilterStr = value.trim().toLowerCase();
                });
              },
            ),
          ),
        ),
        horizontalSpaceSmall,
        if (_billed)
          OutlinedButton.icon(
            onPressed:
                _isFetchingAllAssignmentInfo ||
                    _changeInfo?['can_change'] == false
                ? null
                : _changeMeters,
            style: MeterButtonStyles.outlined(context),
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Change meters…'),
          )
        else
          InkWell(
            onTap:
                !_modified ||
                    _isCommitting ||
                    _isCommitted ||
                    ((_scopeMismatchItemList ?? []).isEmpty &&
                        (_itemGroupScopeMatchingItemList ?? []).isEmpty)
                ? null
                : () async {
                    await _doCommit();
                    if (_isCommitted) widget.onUpdate?.call();
                  },
            child: _isCommitted && _commitErrorText.isEmpty
                ? Text(
                    '✓ Committed',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                : _commitErrorText.isNotEmpty
                ? getErrorTextPrompt(
                    context: context,
                    errorText: _commitErrorText,
                  )
                : _isCommitting
                ? const WgtPagWait(size: 21)
                : Icon(
                    Icons.cloud_upload,
                    color: _modified
                        ? commitColor
                        : Theme.of(context).hintColor,
                  ),
          ),
      ],
    );
  }

  Widget getItemGroupInfo() {
    BoxDecoration boxDecoration = BoxDecoration(
      border: Border.all(color: Theme.of(context).hintColor, width: 1.5),
      borderRadius: BorderRadius.circular(5),
    );
    PagTenantLcStatus? lcStatus = PagTenantLcStatus.byValue(
      _currentTenantInfo?['lc_status'] ?? '',
    );
    final assignmentType = EmsMeterGroupAssignmentType.byValue(_assignmentType);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Assignment ',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).hintColor,
              ),
            ),
            Icon(PagItemKind.meterGroup.iconData, size: 21),
            horizontalSpaceTiny,
            Container(
              decoration: boxDecoration.copyWith(
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: SelectableText(
                widget.itemName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            horizontalSpaceSmall,
            SelectableText(
              widget.itemLabel.isNotEmpty ? widget.itemLabel : '-',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            horizontalSpaceSmall,
            getScopeLabel(context, widget.itemScope),
            horizontalSpaceSmall,
            Container(
              // width: 20,
              decoration: boxDecoration,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text(
                widget.meterType,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (_assignmentType.isNotEmpty) ...[
              horizontalSpaceSmall,
              Tooltip(
                message: assignmentType.label,
                child: Container(
                  decoration: boxDecoration.copyWith(
                    border: Border.all(color: assignmentType.color),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  child: Text(
                    assignmentType.tag,
                    style: TextStyle(
                      color: assignmentType.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
            horizontalSpaceSmall,
          ],
        ),
        if ((_currentTenantInfo?['label'] ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5.0),
            child: Row(
              children: [
                Text(
                  'Assigned to ',
                  style: TextStyle(color: Theme.of(context).hintColor),
                ),
                Icon(
                  PagItemKind.tenant.iconData,
                  size: 18,
                  color: Theme.of(context).hintColor,
                ),
                horizontalSpaceTiny,
                SelectableText(
                  '${_currentTenantInfo?['name']}',
                  style: const TextStyle(fontSize: 16),
                ),
                horizontalSpaceTiny,
                SelectableText(
                  '${_currentTenantInfo?['label']}',
                  style: const TextStyle(fontSize: 16),
                ),
                horizontalSpaceTiny,
                PagTenantLcStatus.getTagWidget(lcStatus),
              ],
            ),
          ),
      ],
    );
  }

  Widget getScopeItemList() {
    final meters = _displayMeters();
    if (meters.isEmpty) {
      return const Center(child: Text('No item found for this item group'));
    }
    List<Widget> itemWidgetList = [];
    int index = 0;
    for (Map<String, dynamic> itemInfo in meters) {
      bool showItem = _showItem(itemInfo);
      if (showItem) {
        // dev.log('Item ${itemInfo['meter_sn']} is included in the list');
      }
      itemInfo['index'] = ++index;
      if (!showItem) {
        continue; // Skip this item if it doesn't match the filter
      }
      itemWidgetList.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
          child: WgtMeterGroupAssignmentItem(
            key: _mgAssignmentItemKey,
            appConfig: widget.appConfig,
            loggedInUser: loggedInUser!,
            itemInfo: itemInfo,
            strItemGroupIndex: widget.strItemGroupIndex,
            onHistory: _history.isEmpty ? null : () => _openHistory(itemInfo),
            assignmentReadOnly:
                _billed ||
                _isAssignmentImmutable ||
                _currentTenantInfo?['lc_status'] == 'offb',
            currentTenantInfo: _currentTenantInfo,
            meterGroupName: widget.itemName,
            meterGroupLabel: widget.itemLabel,
            getMeterAssignment: _getMeterAssignment,
            onModified: (assignmentErrorMessage) {
              _checkModified(assignmentErrorMessage: assignmentErrorMessage);
            },
          ),
        ),
      );
    }

    return ListView.builder(
      key: UniqueKey(), // Add a key to force rebuild when the list changes
      // shrinkWrap: true,
      // itemExtent: 35,
      itemCount: itemWidgetList.length,
      itemBuilder: (context, index) {
        return itemWidgetList[index];
      },
    );
  }
}
