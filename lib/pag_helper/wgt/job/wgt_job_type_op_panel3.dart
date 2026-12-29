import 'dart:async';
import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/wgt/datetime/wgt_date_range_picker_monthly.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:buff_helper/xt_ui/wdgt/datetime/wgt_date_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multi_dropdown/multi_dropdown.dart';

import '../../comm/comm_ex.dart';
import '../../comm/pag_be_api_base.dart';
import '../../def_helper/dh_list.dart';
import '../../def_helper/dh_pag_item.dart';
import '../../model/list/mdl_list_col_controller.dart';
import '../../model/mdl_pag_app_config.dart';
import '../../model/scope/mdl_pag_building_profile.dart';
import '../../model/scope/mdl_pag_location_group_profile.dart';
import '../../model/scope/mdl_pag_scope_profile.dart';
import '../../model/scope/mdl_pag_site_group_profile.dart';
import '../../model/scope/mdl_pag_site_profile.dart';
import '../ls/wgt_pag_item_finder_flexi.dart';
import '../wgt_comm_button.dart';

class WgtJobTypeOpPanel3 extends StatefulWidget {
  const WgtJobTypeOpPanel3({
    super.key,
    required this.appConfig,
    required this.loggedInUser,
    required this.itemDisplayName,
    required this.jobTypeName,
    required this.jobTaskType,
    this.jobScopeLabel,
    this.jobTypeScope,
    this.listController,
    this.onClose,
    this.onUpdate,
    this.onScopeTreeUpdate,
  });

  final MdlPagAppConfig appConfig;
  final MdlPagUser loggedInUser;
  final String itemDisplayName;
  final String jobTypeName;
  final String jobTaskType;
  final String? jobScopeLabel;
  final MdlPagScope? jobTypeScope;
  final MdlPagListController? listController;

  final Function? onClose;
  final Function? onUpdate;
  final Function? onScopeTreeUpdate;

  @override
  State<WgtJobTypeOpPanel3> createState() => _WgtJobTypeOpPanel3State();
}

class _WgtJobTypeOpPanel3State extends State<WgtJobTypeOpPanel3> {
  // late MdlPagUser? _loggedInUser;

  final double width = 550;

  String? _itemDisplayName;
  final List<Widget> fields = [];

  // UniqueKey? _timePickerKey;
  DateTime? _selectedFromDate;
  DateTime? _selectedToDate;
  final List<String> _selectedMeterTypeList = [];
  bool _customDateRangeSelected = false;
  bool _isMTD = false;
  DateTime? _monthPicked;

  bool _isPosting = false;
  bool _postDone = false;
  String _postResultErrorText = '';

  bool _mainMeterSelected = true;
  bool _subMeterSelected = true;

  DateTime? _selectedDate1;
  DateTime? _selectedDate2;
  UniqueKey? _date1PickerKey;
  UniqueKey? _date2PickerKey;

  DateTime? _selectedDate3;
  String _giroBalanceCutoff = '';
  bool _useCustomCollectionStartDate = false;
  UniqueKey? _timePickerKeyCollectionStartDate;

  String? _selectedLcStatusStr;

  bool _isOption1 = false;
  bool _isOption2 = false;

  String? _selectedItemTypeStr;

  bool _sendToAll = false;

  String? _selectedItemIdTypeStr;
  String? _selectedItemIdStr;

  UniqueKey? _finderRefreshKey;

  late MdlPagListController _scopeListController;
  MdlPagScopeProfile? _selectedScopeProfile;

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownSeconds = seconds;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _cooldownSeconds = seconds - timer.tick;
        if (_cooldownSeconds <= 0) timer.cancel();
      });
    });
  }

  Future<dynamic> _triggerJob() async {
    if (!_checkEnableSubmit()) return;

    setState(() {
      _isPosting = true;
      _postDone = false;
      _postResultErrorText = '';
    });

    // Keep picker state unchanged so a retry uses the same inclusive end date.
    final toTimestamp = _selectedToDate == null
        ? null
        : DateTime(_selectedToDate!.year, _selectedToDate!.month,
            _selectedToDate!.day + 1);

    try {
      assert(_selectedScopeProfile != null, 'Selected scope profile is null');
      Map<String, dynamic> jobScope =
          // widget.jobTypeScope?.toScopeMap() ??
          //     widget.loggedInUser.selectedScope.toScopeMap();
          _selectedScopeProfile!.toScopeMap();
      jobScope['project_id'] =
          widget.loggedInUser.selectedScope.projectProfile!.id.toString();
      jobScope['project_name'] =
          widget.loggedInUser.selectedScope.projectProfile!.name;

      Map<String, dynamic> jobRequest = {
        'job_type': widget.jobTypeName,
        'job_task_type': widget.jobTaskType,
        'scope_prefix': widget.jobScopeLabel ?? '',
        'send_to_all': _sendToAll ? 'true' : 'false',
        'recipient_email': widget.loggedInUser.email,
        'recipient_name': widget.loggedInUser.username,
        'selected_timestamp': _selectedDate1?.toIso8601String(),
        'selected_timestamp_2': _selectedDate2?.toIso8601String(),
        'selected_timestamp_3': _selectedDate3?.toIso8601String(),
        'from_timestamp': _selectedFromDate?.toIso8601String(),
        'to_timestamp': toTimestamp?.toIso8601String(),
        if ((widget.jobTaskType == 'giro-file' ||
                widget.jobTaskType == 'giro-collection-report') &&
            _giroBalanceCutoff.isNotEmpty)
          'balance_cutoff_timestamp': _giroBalanceCutoff,
        if (widget.jobTaskType == 'reading-report')
          'meter_type_list': List<String>.of(_selectedMeterTypeList),
        'target_lc_status': _selectedLcStatusStr,
        'is_option_1': _isOption1.toString(),
        'is_option_2': _isOption2.toString(),
        'selected_item_type': _selectedItemTypeStr,
        'selected_item_id_type': _selectedItemIdTypeStr,
        'selected_item_id': _selectedItemIdStr,
        'main_sub_str': _mainMeterSelected && _subMeterSelected
            ? 'main,sub'
            : _mainMeterSelected
                ? 'main'
                : 'sub',
      };

      Map<String, dynamic> queryMap = {
        'scope': widget.loggedInUser.selectedScope.toScopeMap(),
        'job_scope': jobScope,
        'job_request': jobRequest,
        'op_list': [],
      };

      var result = await ex(
        endpoint: PagUrlBase.eptPostJob2,
        crudType: 'create',
        opStr: 'post job',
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

      return result;
    } on JobSubmissionCooldown catch (e) {
      if (mounted) _startCooldown(e.seconds);
    } catch (e) {
      dev.log(e.toString());
      _postResultErrorText = 'Error posting task';
    } finally {
      if (mounted) {
        setState(() {
          _postDone = _cooldownSeconds <= 0;
          _isPosting = false;
        });
      }
    }
  }

  void _resetDate({bool resetDateRange = false}) {
    setState(() {
      if (resetDateRange) {
        _selectedToDate = null;
        _selectedFromDate = null;
        // _timePickerKey = UniqueKey();
        _customDateRangeSelected = false;
        _monthPicked = null;
        _isMTD = false;
        _selectedDate1 = null;
        _selectedDate2 = null;
        _date1PickerKey = null;
        _date2PickerKey = null;
      }
    });
  }

  bool _checkEnableSubmit() {
    if (_isPosting || _postDone || _cooldownSeconds > 0) return false;
    switch (widget.jobTaskType) {
      case 'reading-report':
        return _selectedFromDate != null &&
            _selectedToDate != null &&
            !_selectedToDate!.isBefore(_selectedFromDate!) &&
            _selectedMeterTypeList.isNotEmpty;
      case 'usage-report' || 'meter-reading-report-consolidated':
      case 'tenant-usage-report':
        return _selectedFromDate != null && _selectedToDate != null;
      case 'billing-task':
        bool ok = _selectedFromDate != null &&
            _selectedToDate != null &&
            _selectedDate1 != null &&
            _selectedDate2 != null;
        if (_useCustomCollectionStartDate) {
          if (_selectedDate3 == null) {
            ok = false;
          }
        }
        return ok;
      case 'giro-file':
        return _selectedScopeProfile?.siteGroupProfile != null &&
            _selectedDate1 != null &&
            _isGiroBalanceCutoffValid;
      case 'giro-collection-report':
        return _selectedFromDate != null &&
            _selectedToDate != null &&
            _isGiroBalanceCutoffValid;
      case 'billing-report':
        return _selectedFromDate != null && _selectedToDate != null;
      case 'bill-lc-status-update':
        if (_isOption1) {
          return _selectedLcStatusStr != null;
        } else {
          return _selectedFromDate != null &&
              _selectedToDate != null &&
              _selectedLcStatusStr != null;
        }
      case 'payment-lc-status-update':
        return _selectedFromDate != null &&
            _selectedToDate != null &&
            _selectedLcStatusStr != null;
      case 'gen-payment-matching-form':
        return true;
      case 'payment-matching':
        return true;
      case 'item-history':
        return _selectedItemTypeStr != null &&
            _selectedItemIdTypeStr != null &&
            _selectedItemIdStr != null &&
            _selectedFromDate != null &&
            _selectedToDate != null;
      case 'item-list':
        return _selectedItemTypeStr != null;
      case 'collection-report':
        return _selectedFromDate != null && _selectedToDate != null;
      case 'ar-aging-report':
        return _selectedDate1 != null;
      case 'email-blast':
        if (_selectedItemTypeStr == 'billing-notification') {
          return _selectedFromDate != null && _selectedToDate != null;
        } else {
          return false;
        }
      case 'gen-billing-reminder-list':
        return _selectedDate1 != null && _selectedItemTypeStr != null;
      case 'gen-initial-bill':
        // return _selectedFromDate != null && _selectedToDate != null;
        return true;
      case 'user-login-log':
        return _selectedFromDate != null && _selectedToDate != null;
      case 'monthly-3in1-audit-report':
        return _selectedScopeProfile?.siteGroupProfile != null &&
            _selectedFromDate != null &&
            _selectedToDate != null;
      default:
        return false;
    }
  }

  void _resetFinder() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();

    // _loggedInUser =
    //     Provider.of<PagUserProvider>(context, listen: false).currentUser;
    _itemDisplayName = widget.itemDisplayName;

    // initialize the scope list controller
    // by fliter the list controller and remove the non-scope columns
    _scopeListController = MdlPagListController(
      itemTypeEnum: PagItemKind.scope,
      listColControllerList: [],
    );
    for (MdlListColController colController
        in widget.listController?.listColControllerList ?? []) {
      if (colController.filterGroupType == PagFilterGroupType.location) {
        _scopeListController.listColControllerList.add(colController);
      }
    }

    _selectedScopeProfile = widget.loggedInUser.selectedScope
        .getScopeProfileByScope(widget.jobTypeScope);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              children: [
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _itemDisplayName ?? '',
                        style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).hintColor),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                    horizontalSpaceMedium,
                  ],
                ),
              ],
            ),
            const Divider(height: 1),
            verticalSpaceSmall,
            getScopeFilter(),
            verticalSpaceSmall,
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                    color: Theme.of(context).hintColor.withAlpha(50)),
                borderRadius: BorderRadius.circular(5),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
              width: width,
              child: getOptions(),
            ),
            verticalSpaceSmall,
            getTriggerButton(),
            verticalSpaceSmall,
            getResultText(),
            verticalSpaceRegular,
          ],
        ),
      ),
    );
  }

  Widget getScopeFilter() {
    return WgtPagItemFinderFlexi(
      key: _finderRefreshKey, //_listContentRefreshKey,
      // key: UniqueKey(),
      loggedInUser: widget.loggedInUser,
      appConfig: widget.appConfig,
      isScopeProvider: true,
      autoCascadeScopeFilter: false,
      prevailingScopeProfile: _selectedScopeProfile,
      itemKind: PagItemKind.scope,
      itemType: null,
      listContextType: PagListContextType.jobOption,
      listController: _scopeListController,
      onSearching: () {},
      onClearSearch: () {
        _resetFinder();
      },
      onModified: () {
        _resetFinder();
      },
      onScopeChanged: (
        MdlPagSiteGroupProfile? siteGroupProfile,
        MdlPagSiteProfile? userSiteProfile,
        MdlPagBuildingProfile? buildingProfile,
        MdlPagLocationGroupProfile? locationGroupProfile,
      ) {
        dev.log(
            'Scope changed: siteGroup=${siteGroupProfile?.name}, site=${userSiteProfile?.name}, building=${buildingProfile?.name}, locationGroup=${locationGroupProfile?.name}');
        setState(() {
          _selectedScopeProfile = MdlPagScopeProfile(
            siteGroupProfile: siteGroupProfile,
            siteProfile: userSiteProfile,
            buildingProfile: buildingProfile,
            locationGroupProfile: locationGroupProfile,
          );
        });
      },
      onResult: (Map<String, dynamic> itemFindResult) {},
    );
  }

  Widget getOptions() {
    switch (widget.jobTaskType) {
      case 'reading-report':
        return getReadingReportOptions();
      case 'usage-report' || 'meter-reading-report-consolidated':
        return getUsageReportOptions();
      case 'tenant-usage-report':
        return getTenantUsageReportOptions();
      case 'billing-task':
        return getBillingTaskOptions();
      case 'giro-file':
        return getGiroFileOptions();
      case 'billing-report':
        return getBillingReportOptions();
      case 'giro-collection-report':
        return getGiroCollectionReportOptions();
      case 'monthly-3in1-audit-report':
        return getAuditReportOptions();
      case 'bill-lc-status-update':
        return getBillLcStatusUpdateOptions();
      case 'payment-lc-status-update':
        return getPaymentLcStatusUpdateOptions();
      case 'gen-payment-matching-form':
        return getGenPaymentMatchingFormOptions();
      case 'payment-matching':
        return getPaymentMatchingOptions();
      case 'item-history':
        return getItemHistoryOptions();
      case 'item-list':
        return getItemListOptions();
      case 'collection-report':
        return getCollectionReportOptions();
      case 'ar-aging-report':
        return getArAgingReportOptions();
      case 'email-blast':
        return getBlastEmailOptions();
      case 'gen-billing-reminder-list':
        return getGenBillingReminderListOptions();
      case 'gen-initial-bill':
        return getGenInitialBillOptions();
      case 'user-login-log':
        return getUserLoginLogOptions();
      default:
        return const SizedBox();
    }
  }

  Widget getUserLoginLogOptions() {
    return Column(
      children: [
        // const Padding(
        //   padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        //   child: Text(
        //     'Generate tenant portal login activity for all users in the selected project.',
        //     textAlign: TextAlign.center,
        //   ),
        // ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Time Range',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
      ],
    );
  }

  Widget getBillingTaskOptions() {
    DateTime? leftMostDate;
    DateTime? rightMostDate;
    // DateTime? initDate;
    if ((_selectedFromDate == null || _selectedToDate == null)) {
    } else {
      leftMostDate = _selectedToDate!.add(const Duration(days: 1));
      rightMostDate = leftMostDate.add(const Duration(days: 30));
      // initDate = leftMostDate;
    }
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Billing Month',
                style: TextStyle(
                    color: Theme.of(context).hintColor, fontSize: 16)),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
        verticalSpaceSmall,
        (_selectedFromDate == null || _selectedToDate == null)
            ? const SizedBox()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 160,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Bill Date',
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  horizontalSpaceSmall,
                  WgtDatePicker(
                    key: _date1PickerKey,
                    labelFontSize: 15,
                    defaultFirstDate: leftMostDate,
                    defaultLastDate: rightMostDate,
                    initialDate: _selectedDate1,
                    timeZone:
                        widget.loggedInUser.selectedScope.getProjectTimezone(),
                    label: 'Set Bill Date',
                    onDateChanged: (DateTime selectedDate) {
                      setState(() {
                        _selectedDate1 = selectedDate;
                        _date2PickerKey = UniqueKey();
                      });
                    },
                    onDateCleared: () {
                      setState(() {
                        _selectedDate1 = null;
                        _date2PickerKey = UniqueKey();
                      });
                    },
                  ),
                ],
              ),
        verticalSpaceSmall,
        getCollectionStartDate(),
        verticalSpaceSmall,
        (_selectedFromDate == null || _selectedToDate == null)
            ? const SizedBox()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                      width: 160,
                      child: Align(
                          alignment: Alignment.centerRight,
                          child: Text('Collection End Date',
                              style: TextStyle(
                                  color: Theme.of(context).hintColor,
                                  fontSize: 16)))),
                  horizontalSpaceSmall,
                  WgtDatePicker(
                    key: _date2PickerKey,
                    labelFontSize: 15,
                    enabled: true,
                    defaultFirstDate:
                        leftMostDate!.subtract(const Duration(days: 1)),
                    defaultLastDate: _selectedDate1 != null
                        ? _selectedDate1!.add(const Duration(days: 31))
                        : rightMostDate,
                    initialDate: _selectedDate2,
                    timeZone:
                        widget.loggedInUser.selectedScope.getProjectTimezone(),
                    label: 'Set Collection End Date',
                    onDateChanged: (DateTime selectedDate) {
                      setState(() {
                        _selectedDate2 = selectedDate;
                        _selectedDate3 = DateTime(_selectedDate2!.year,
                            _selectedDate2!.month - 1, _selectedDate2!.day + 1);
                        _useCustomCollectionStartDate = false;
                        _timePickerKeyCollectionStartDate = UniqueKey();
                      });
                    },
                  ),
                ],
              ),
      ],
    );
  }

  Widget getReadingReportOptions() {
    final colors = Theme.of(context).colorScheme;
    final chipLabelStyle = TextStyle(fontSize: 14, color: colors.onPrimary);
    double selectedWidth = 30;
    for (final type in _selectedMeterTypeList) {
      final painter = TextPainter(
        text: TextSpan(text: type, style: chipLabelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      // Include chip padding, its remove icon, and spacing between chips.
      selectedWidth += painter.width + 44;
      painter.dispose();
    }
    // Reserve space for the clear and dropdown icons; overflow stays scrollable.
    final dropdownWidth = _selectedMeterTypeList.isEmpty
        ? 100.0
        : (selectedWidth + 64).clamp(100.0, 300.0).toDouble();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Time Range'),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
        verticalSpaceSmall,
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Meter Type'),
            horizontalSpaceSmall,
            SizedBox(
              width: dropdownWidth,
              height: 45,
              child: MultiDropdown<String>(
                items: [
                  for (final type in ['E', 'W', 'G'])
                    DropdownItem(
                      label: type,
                      value: type,
                      selected: _selectedMeterTypeList.contains(type),
                    ),
                ],
                fieldDecoration: FieldDecoration(
                  hintText: 'Select',
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  borderRadius: 5,
                  hintStyle: TextStyle(
                    fontSize: 15,
                    color: Theme.of(context).hintColor.withAlpha(89),
                  ),
                  backgroundColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: BorderSide(
                      color: _selectedMeterTypeList.isEmpty
                          ? Theme.of(context).hintColor.withAlpha(50)
                          : colors.primary,
                      width: _selectedMeterTypeList.isEmpty ? 1 : 2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: BorderSide(color: colors.primary, width: 2),
                  ),
                  suffixIcon: Icon(Icons.arrow_drop_down, color: colors.onSurface),
                  showClearIcon: true,
                ),
                dropdownDecoration: DropdownDecoration(
                  maxHeight: 144,
                  borderRadius: BorderRadius.circular(5),
                  backgroundColor: colors.surface,
                ),
                dropdownItemDecoration: DropdownItemDecoration(
                  backgroundColor: colors.surface,
                  selectedBackgroundColor: colors.surfaceContainerHighest,
                  textColor: colors.onSurface,
                  selectedTextColor: colors.onSurface,
                  selectedIcon: Icon(Icons.check_box, color: colors.primary),
                ),
                chipDecoration: ChipDecoration(
                  wrap: false,
                  borderRadius: BorderRadius.circular(5),
                  labelStyle: chipLabelStyle.copyWith(color: colors.onPrimary),
                  deleteIcon: Icon(Icons.cancel, size: 18, color: colors.onPrimary),
                  backgroundColor: colors.primary,
                ),
                onSelectionChange: (values) {
                  setState(() {
                    _selectedMeterTypeList
                      ..clear()
                      ..addAll(values);
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget getUsageReportOptions() {
    bool isOption2Enabled = widget.jobTaskType == 'usage-report';
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Time Range',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
        verticalSpaceSmall,
        getMainMeterSwitcher(),
        verticalSpaceSmall,
        //check box to check full report
        if (_monthPicked != null && !_isMTD)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _isOption1,
                onChanged: (bool? value) {
                  setState(() {
                    _isOption1 = value ?? false;
                    if (!_isOption1) {
                      _isOption2 = false;
                    }
                  });
                },
              ),
              const Text('Full Report'),
            ],
          ),
        if (isOption2Enabled && _isOption1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _isOption2,
                onChanged: (bool? value) {
                  setState(() {
                    _isOption2 = value ?? false;
                  });
                },
              ),
              const Text('Include Peak/Off-Peak'),
            ],
          ),
      ],
    );
  }

  Widget getCollectionStartDate() {
    if (_selectedDate2 == null) {
      return Container();
    }
    DateTime? leftMostDate = _selectedDate2?.subtract(const Duration(days: 55));

    return Column(
      children: [
        // check box to enable custom collection start date
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: _useCustomCollectionStartDate,
              onChanged: (bool? value) {
                setState(() {
                  _useCustomCollectionStartDate = value ?? false;
                });
              },
            ),
            const Text('Set Custom Collection Start Date'),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 160,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Collection Start Date',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            horizontalSpaceSmall,
            WgtDatePicker(
              key: _timePickerKeyCollectionStartDate,
              labelFontSize: 15,
              enabled: _useCustomCollectionStartDate,
              defaultFirstDate: leftMostDate,
              defaultLastDate:
                  _selectedDate2!.subtract(const Duration(days: 1)),
              initialDate: _selectedDate3,
              timeZone: widget.loggedInUser.selectedScope.getProjectTimezone(),
              label: 'Set Collection Start Date',
              onDateChanged: (DateTime selectedDate) {
                setState(() {
                  _selectedDate3 = selectedDate;
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget getTenantUsageReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Time Range',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
      ],
    );
  }

  bool get _isGiroBalanceCutoffValid {
    final cutoff = _giroBalanceCutoff;
    if (cutoff.isEmpty) return true;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d{1,9})?)?$')
        .hasMatch(cutoff)) {
      return false;
    }
    // Validate the calendar fields without applying the browser's time zone.
    final parsed = DateTime.tryParse('${cutoff}Z');
    return parsed != null &&
        parsed.toIso8601String().startsWith(cutoff.split('.').first);
  }

  Widget _giroBalanceCutoffField(String helperText) {
    final hintColor = Theme.of(context).hintColor;
    final hintStyle = TextStyle(color: hintColor);
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(5),
      borderSide: BorderSide(color: hintColor),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: SizedBox(
        width: 320,
        child: TextField(
          key: const ValueKey('giro-balance-cutoff'),
          decoration: InputDecoration(
            labelText: 'SOA Balance Cutoff (optional)',
            hintText: '2026-12-11T14:30:00',
            labelStyle: hintStyle,
            floatingLabelStyle: hintStyle,
            hintStyle: hintStyle,
            helperStyle: hintStyle,
            border: outline,
            enabledBorder: outline,
            focusedBorder: outline.copyWith(
              borderSide: outline.borderSide.copyWith(width: 2),
            ),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            helperText: helperText,
            helperMaxLines: 3,
            errorMaxLines: 2,
            errorText: _isGiroBalanceCutoffValid
                ? null
                : 'Enter a local timestamp such as 2026-12-11T14:30:00.',
          ),
          onChanged: (value) => setState(() => _giroBalanceCutoff = value.trim()),
        ),
      ),
    );
  }

  Widget getGiroFileOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Deduction Date',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            WgtDatePicker(
              key: _date1PickerKey,
              labelFontSize: 15,
              initialDate: _selectedDate1,
              timeZone: widget.loggedInUser.selectedScope.getProjectTimezone(),
              label: 'Set Deduction Date',
              onDateChanged: (DateTime selectedDate) {
                setState(() {
                  _selectedDate1 = selectedDate;
                });
              },
              onDateCleared: () {
                setState(() {
                  _selectedDate1 = null;
                });
              },
            ),
          ],
        ),
        _giroBalanceCutoffField(
          'Paste the cutoff from the GIRO Collection Report to reconcile. '
          'Blank uses job start time.',
        ),
      ],
    );
  }

  Widget getBillingReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Billing Month',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(forceMonthly: true),
          ],
        ),
      ],
    );
  }

  Widget getGiroCollectionReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'GIRO Report Month',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(forceMonthly: true),
          ],
        ),
        _giroBalanceCutoffField(
          'Use the same cutoff and scope as the bank file. '
          'If blank, use the report’s printed cutoff for the file.',
        ),
      ],
    );
  }

  Widget getAuditReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Month / Cycle',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(forceMonthly: true),
          ],
        ),
      ],
    );
  }

  Widget getBillLcStatusUpdateOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Billing Month',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(forceMonthly: true, enabled: !_isOption1),
            VerticalDivider(
              color: Theme.of(context).hintColor,
              width: 20,
            ),
            Row(
              children: [
                Checkbox(
                  value: _isOption1,
                  onChanged: (value) {
                    setState(() {
                      _isOption1 = value ?? false;
                      if (_isOption1) {
                      } else {
                        _resetDate(resetDateRange: true);
                      }
                    });
                  },
                ),
                Text(
                  'Initial Bill',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
        verticalSpaceSmall,
        getTargetBillLcStatusSelector(),
      ],
    );
  }

  Widget getTargetBillLcStatusSelector() {
    List<String> targetBilllcStatusOptions = ['pv', 'released', 'mfd'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Target Bill LC Status',
          style: TextStyle(
            color: Theme.of(context).hintColor,
            fontSize: 16,
          ),
        ),
        horizontalSpaceSmall,
        DropdownButton<String>(
          value: _selectedLcStatusStr,
          items: targetBilllcStatusOptions
              .map((status) => DropdownMenuItem<String>(
                    value: status,
                    child: Text(status),
                  ))
              .toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedLcStatusStr = newValue;
            });
          },
        ),
      ],
    );
  }

  Widget getPaymentLcStatusUpdateOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Payment Date Range',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(),
          ],
        ),
        verticalSpaceSmall,
        getTargetPaymentLcStatusSelector(),
      ],
    );
  }

  Widget getTargetPaymentLcStatusSelector() {
    List<String> targetPaymentLcStatusOptions = ['released', 'mfd'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Target Payment LC Status',
          style: TextStyle(
            color: Theme.of(context).hintColor,
            fontSize: 16,
          ),
        ),
        horizontalSpaceSmall,
        DropdownButton<String>(
          value: _selectedLcStatusStr,
          items: targetPaymentLcStatusOptions
              .map((status) => DropdownMenuItem<String>(
                    value: status,
                    child: Text(status),
                  ))
              .toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedLcStatusStr = newValue;
            });
          },
        ),
      ],
    );
  }

  Widget getTimeRangePicker(
      {bool forceMonthly = false,
      bool forceCustomRange = false,
      bool enabled = true}) {
    assert(!(forceMonthly && forceCustomRange),
        'Cannot force both monthly and custom range');

    return WgtPagDateRangePickerMonthly(
      // key: _timePickerKey,
      enabled: enabled,
      iniEndDateTime: _selectedToDate,
      iniStartDateTime: _selectedFromDate,
      showMonthly: !forceCustomRange,
      customRangeSelected: _customDateRangeSelected,
      monthPicked: _monthPicked,
      populateDefaultRange: false,
      allowCustomRange: !forceMonthly,
      maxDurationDays: 500,
      onRangeSet: (startDate, endDate) async {
        if (startDate == null || endDate == null) return;
        _resetDate(resetDateRange: true);
        setState(() {
          _selectedFromDate = startDate;
          _selectedToDate = endDate;

          _customDateRangeSelected = true;
          _isMTD = false;
          _monthPicked = null;

          // _timePickerKey = UniqueKey();
          _selectedDate1 = null;
          _selectedDate2 = null;
          _date1PickerKey = UniqueKey();
          _date2PickerKey = UniqueKey();
        });
      },
      onMonthPicked: (selected) {
        _resetDate(resetDateRange: true);
        setState(() {
          // _timePickerKey = UniqueKey();
          _monthPicked = selected;
          _selectedFromDate = DateTime(selected.year, selected.month, 1);
          _selectedToDate = DateTime(selected.year, selected.month + 1, 0);
          // _customRange = false;
          DateTime localNow = getTargetLocalDatetimeNow(
              widget.loggedInUser.selectedScope.getProjectTimezone());
          _isMTD = false;
          if (localNow.year == selected.year &&
              localNow.month == selected.month) {
            _isMTD = true;
          }

          _selectedDate1 = null;
          _selectedDate2 = null;
          _date1PickerKey = UniqueKey();
          _date2PickerKey = UniqueKey();
        });
      },
    );
  }

  Widget getMainMeterSwitcher() {
    bool enableMainMeterSelect = true;
    if (!_subMeterSelected && _mainMeterSelected) {
      enableMainMeterSelect = false;
    }
    bool enableSubMeterSelect = true;
    if (!_mainMeterSelected && _subMeterSelected) {
      enableSubMeterSelect = false;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withAlpha(180),
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            spreadRadius: 3,
            blurRadius: 5,
            offset: const Offset(1, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _mainMeterSelected,
                onChanged: !enableMainMeterSelect
                    ? null
                    : (value) {
                        setState(() {
                          _mainMeterSelected = value!;
                        });
                        // widget.onUpdateMainSubMeterSel?.call({
                        //   'main': value!,
                        //   'sub': _subMeterSelected,
                        // });
                      },
              ),
              Text('Main',
                  style: TextStyle(
                      color: enableMainMeterSelect
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context)
                              .colorScheme
                              .onPrimary
                              .withAlpha(130))),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _subMeterSelected,
                onChanged: !enableSubMeterSelect
                    ? null
                    : (value) {
                        setState(() {
                          _subMeterSelected = value!;
                        });
                        // widget.onUpdateMainSubMeterSel?.call({
                        //   'main': _mainMeterSelected,
                        //   'sub': value!,
                        // });
                      },
              ),
              Text('Sub',
                  style: TextStyle(
                      color: enableSubMeterSelect
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context)
                              .colorScheme
                              .onPrimary
                              .withAlpha(130))),
            ],
          ),
        ],
      ),
    );
  }

  Widget getItemIdSelector() {
    List<String> itemIdTypeOptions = ['id', 'name', 'label', 'sn'];

    TextStyle dropDownListHintStyle =
        TextStyle(fontSize: 15, color: Theme.of(context).hintColor);
    Widget dropDownUnderline =
        Container(height: 1, color: Theme.of(context).hintColor.withAlpha(75));

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // dropdown to select item id type
        Container(
          decoration: BoxDecoration(
            border:
                Border.all(color: Theme.of(context).hintColor.withAlpha(50)),
            borderRadius: BorderRadius.circular(5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: DropdownButton<String>(
            hint: Text('Select ID Type', style: dropDownListHintStyle),
            value: _selectedItemIdTypeStr,
            underline: dropDownUnderline,
            items: itemIdTypeOptions
                .map((type) => DropdownMenuItem<String>(
                      value: type,
                      child: Text(type.toUpperCase()),
                    ))
                .toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedItemIdTypeStr = newValue;
              });
            },
          ),
        ),
        horizontalSpaceSmall,
        Container(
          width: 200,
          decoration: BoxDecoration(
              border:
                  Border.all(color: Theme.of(context).hintColor.withAlpha(50)),
              borderRadius: BorderRadius.circular(5)),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: WgtTextField(
            appConfig: widget.appConfig,
            hintText: 'Enter Item ID',
            labelText: 'Item ID',
            onChanged: (value) {
              setState(() {
                _selectedItemIdStr = value;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget getResultText() {
    if (_cooldownSeconds > 0) {
      final unit = _cooldownSeconds == 1 ? 'second' : 'seconds';
      return getErrorTextPrompt(
        context: context,
        errorText: 'Task not submitted. Try again in $_cooldownSeconds $unit.',
      );
    }
    if (_postDone) {
      if (_postResultErrorText.isNotEmpty) {
        return getErrorTextPrompt(
            context: context, errorText: _postResultErrorText);
      } else {
        return Text(
          'Task submitted successfully',
          style: TextStyle(color: Theme.of(context).hintColor),
        );
      }
    } else {
      return const SizedBox();
    }
  }

  Widget getTriggerButton() {
    final enableSubmit = _checkEnableSubmit();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Self', style: TextStyle(fontSize: 13)),
        Transform.scale(
          scale: 0.8,
          child: Switch(
            value: _sendToAll,
            onChanged: !enableSubmit
                ? null
                : (value) {
                    setState(() {
                      _sendToAll = value;
                    });
                  },
          ),
        ),
        const Text('All', style: TextStyle(fontSize: 13)),
        horizontalSpaceSmall,
        WgtCommButton(
          label: 'Submit Task',
          enabled: enableSubmit,
          onPressed: _triggerJob,
        ),
      ],
    );
  }

  Widget getGenPaymentMatchingFormOptions() {
    return Container();
  }

  Widget getPaymentMatchingOptions() {
    return Container();
  }

  Widget getItemHistoryOptions() {
    List<String> itemTypeOptions = ['meter'];
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Item Type',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            DropdownButton<String>(
              value: _selectedItemTypeStr,
              items: itemTypeOptions
                  .map((type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ))
                  .toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedItemTypeStr = newValue;
                });
              },
            ),
          ],
        ),
        verticalSpaceSmall,
        getItemIdSelector(),
        verticalSpaceSmall,
        getTimeRangePicker(),
        verticalSpaceSmall,
      ],
    );
  }

  Widget getItemListOptions() {
    List<String> itemTypeOptions = ['tenant' /*, 'meter', 'user'*/];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Item Type',
          style: TextStyle(
            color: Theme.of(context).hintColor,
            fontSize: 16,
          ),
        ),
        horizontalSpaceSmall,
        DropdownButton<String>(
          value: _selectedItemTypeStr,
          items: itemTypeOptions
              .map((type) => DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  ))
              .toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedItemTypeStr = newValue;
            });
          },
        ),
      ],
    );
  }

  Widget getCollectionReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Collection Period',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            getTimeRangePicker(forceCustomRange: true),
          ],
        ),
      ],
    );
  }

  Widget getArAgingReportOptions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'As Of Date',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            WgtDatePicker(
              key: _date1PickerKey,
              labelFontSize: 15,
              defaultFirstDate:
                  DateTime.now().subtract(const Duration(days: 365)),
              defaultLastDate: DateTime.now(),
              initialDate: _selectedDate1,
              timeZone: widget.loggedInUser.selectedScope.getProjectTimezone(),
              label: 'Set As Of Date',
              onDateChanged: (DateTime selectedDate) {
                setState(() {
                  _selectedDate1 = selectedDate;
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget getBlastEmailOptions() {
    List<String> blastTypeOptions = [
      'billing-notification',
    ];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Type',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            DropdownButton<String>(
              value: _selectedItemTypeStr,
              items: blastTypeOptions
                  .map((type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ))
                  .toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedItemTypeStr = newValue;
                });
              },
            ),
          ],
        ),
        if (_selectedItemTypeStr == 'billing-notification')
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Cycle Month',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 16,
                  ),
                ),
                horizontalSpaceSmall,
                getTimeRangePicker(forceMonthly: true),
              ],
            ),
          ),
      ],
    );
  }

  Widget getGenBillingReminderListOptions() {
    List<String> billingReminderTypeOptions = [
      'first-reminder',
      'second-reminder',
    ];
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'As Of Date',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            WgtDatePicker(
              key: _date1PickerKey,
              labelFontSize: 15,
              defaultFirstDate:
                  DateTime.now().subtract(const Duration(days: 365)),
              defaultLastDate: DateTime.now(),
              initialDate: _selectedDate1,
              timeZone: widget.loggedInUser.selectedScope.getProjectTimezone(),
              label: 'Set As Of Date',
              onDateChanged: (DateTime selectedDate) {
                setState(() {
                  _selectedDate1 = selectedDate;
                });
              },
            ),
          ],
        ),
        verticalSpaceSmall,
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Reminder Type',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 16,
              ),
            ),
            horizontalSpaceSmall,
            DropdownButton<String>(
              value: _selectedItemTypeStr,
              items: billingReminderTypeOptions
                  .map((type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ))
                  .toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedItemTypeStr = newValue;
                });
              },
            ),
          ],
        )
      ],
    );
  }

  Widget getGenInitialBillOptions() {
    return Container();
  }
}
