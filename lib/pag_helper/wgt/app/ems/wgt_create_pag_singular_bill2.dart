import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/ems/comm_ems.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_context.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/wgt/datetime/wgt_date_range_picker_monthly.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_ls_item_flexi.dart';
import 'package:buff_helper/up_helper/enum/enum_acl.dart';
import 'package:buff_helper/up_helper/enum/enum_item.dart';
import 'package:buff_helper/up_helper/exceptions.dart';
import 'package:buff_helper/up_helper/helper/acl_helper.dart';
import 'package:buff_helper/xt_ui/wdgt/info/empty_result.dart';
import 'package:buff_helper/xt_ui/wdgt/info/get_error_text_prompt.dart';
import 'package:buff_helper/xt_ui/wdgt/input/wgt_text_field2.dart';
import 'package:buff_helper/xt_ui/wdgt/xtInfoBox.dart';
import 'package:buff_helper/xt_ui/xt_helpers.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import 'dart:developer' as dev;

import '../../../comm/comm_billing2.dart';
import '../../../comm/comm_tenant_usage.dart';
import '../../wgt_comm_button.dart';
import 'wgt_meter_reading_form.dart';

class WgtCreatePagSingularBill2 extends StatefulWidget {
  const WgtCreatePagSingularBill2({
    super.key,
    required this.appConfig,
    required this.appContext,
    required this.loggedInUser,
    required this.tenantInfo,
    required this.fromDateTime,
    required this.toDateTime,
    required this.singularBillKey,
    this.initialManual = false,
    this.manualRefusal,
    this.openManual,
    this.width,
    this.sidePadding = const EdgeInsets.only(left: 0, right: 60),
    this.onChanged,
  });

  final MdlPagAppConfig appConfig;
  final MdlPagAppContext appContext;
  final MdlPagUser? loggedInUser;
  final Map<String, dynamic> tenantInfo;
  final DateTime? fromDateTime;
  final DateTime? toDateTime;
  final UniqueKey singularBillKey;
  final bool initialManual;
  final ValueNotifier<int>? manualRefusal;
  final ValueNotifier<int>? openManual;
  final double? width;
  final EdgeInsets sidePadding;
  final Function(UniqueKey, Map<String, dynamic>)? onChanged;

  @override
  State<WgtCreatePagSingularBill2> createState() =>
      _WgtCreatePagSingularBill2State();
}

class _WgtCreatePagSingularBill2State extends State<WgtCreatePagSingularBill2> {
  final Map<String, dynamic> _tariffPackageE = {};
  final Map<String, dynamic> _tariffPackageW = {};
  final Map<String, dynamic> _tariffPackageB = {};
  final Map<String, dynamic> _tariffPackageN = {};
  final Map<String, dynamic> _tariffPackageG = {};

  // A new request or change to lookup inputs invalidates old responses/fields.
  int _manualLookupVersion = 0;
  int _tariffSelectorVersion = 0;
  bool _loadingManualMeters = false;
  String? _manualMeterError;
  List<Map<String, dynamic>> _manualIntervals = [];
  final _startMeters = <String, String>{};
  final _assignmentStarts = <String, String>{};

  final Map<String, String> _manualQuantities = {};
  final Map<String, String> _legacyQuantities = {};
  final Map<String, double> _legacyAutoUsageHints = {};
  bool _loadingLegacyHints = false;
  String? _legacyHintError;

  bool get _usesMeterIntervals =>
      widget.loggedInUser?.selectedScope.projectProfile?.name ==
      manualMeterBillingProject;

  DateTime? _selectedFromDateTime;
  DateTime? _selectedToDateTime;

  bool _queryTariffPackageComplete = false;

  int _totalTarriffPackageCount = 0;
  String _errorTextTp = '';

  late bool _useAutoUsage = !widget.initialManual;
  bool _useAssignedTps = true;

  bool _durationOK = false;
  bool _customDateRangeSelected = false;
  DateTime? _monthPicked;

  late bool _tariffPackageOK = _durationOK && _useAssignedTps;
  late bool _usageOK = _durationOK && _useAutoUsage;
  late bool _usageCostOK = _durationOK && _useAssignedTps && _useAutoUsage;

  bool _showTpSelector = true;

  Map<String, Map<String, dynamic>> get _tariffPackages => {
        'E': _tariffPackageE,
        'W': _tariffPackageW,
        'B': _tariffPackageB,
        'N': _tariffPackageN,
        'G': _tariffPackageG,
      };

  Map<String, dynamic> _periodRequest() => {
        'from_timestamp': _selectedFromDateTime.toString(),
        'to_timestamp': _selectedToDateTime.toString(),
        'use_assigned_tps': _useAssignedTps.toString(),
        'use_auto_usage': _useAutoUsage.toString(),
        if (!_useAutoUsage && _usesMeterIntervals && _assignmentStarts.isNotEmpty)
          'manual_assignment_starts': Map.of(_assignmentStarts),
        if (!_useAssignedTps)
          for (final entry in _tariffPackages.entries)
            if (!_usesMeterIntervals || entry.value.isNotEmpty)
              'tariff_package_${entry.key.toLowerCase()}':
                  !_usesMeterIntervals
                      ? Map<String, dynamic>.of(entry.value)
                      : {'id': entry.value['id'].toString()},
      };

  // Never submit a rejected snapshot again. Only a fresh response can
  // restore a draft, and only for an exact interval ID in this period.
  final _rejectedQuantities = <String, String>{};

  void _switchToManual() {
    if (!_useAutoUsage || !_usesMeterIntervals) return;
    setState(() {
      _useAutoUsage = false;
      _checkingCoverage = false;
      _invalidateManualMeters();
      _checkUsageOK();
    });
    _checkSingularBillReady();
  }

  void _onManualRefusal() {
    if (_useAutoUsage || !_usesMeterIntervals) return;
    setState(() {
      _rejectedQuantities.addAll(_manualQuantities);
      _invalidateManualMeters(keepDraft: true);
      _manualMeterError = 'Select Get tenant meters again to refresh the intervals.';
      _checkUsageOK();
    });
    _checkSingularBillReady();
  }

  void _invalidateManualMeters({bool keepDraft = false}) {
    if (!keepDraft) {
      _rejectedQuantities.clear();
      _startMeters.clear();
      _assignmentStarts.clear();
    }
    _manualLookupVersion++;
    _loadingManualMeters = false;
    _manualMeterError = null;
    _manualIntervals = [];
    _manualQuantities.clear();
    _legacyQuantities.clear();
    _legacyAutoUsageHints.clear();
    _loadingLegacyHints = false;
    _legacyHintError = null;
  }

  Future<void> _getManualMeters() async {
    final user = widget.loggedInUser;
    final tenantId = widget.tenantInfo['id']?.toString();
    if (user == null ||
        tenantId == null ||
        tenantId.isEmpty ||
        !_durationOK ||
        !_tariffPackageOK ||
        !_usesMeterIntervals ||
        _useAutoUsage ||
        _loadingManualMeters) {
      return;
    }
    if (_startMeters.keys.any((id) => !_validStart(_assignmentStarts[id]))) {
      setState(() {
        _manualMeterError = 'Enter each assignment start as YYYY-MM-DD HH:mm.';
      });
      return;
    }
    setState(() {
      _invalidateManualMeters(keepDraft: true);
      _loadingManualMeters = true;
      _checkUsageOK();
    });
    _checkSingularBillReady();
    final version = _manualLookupVersion;
    try {
      final intervals = await getManualMeterIntervals(
        widget.appConfig,
        {
          'scope': user.selectedScope.toScopeMap(),
          'tenant_id': tenantId,
          'singular_bill_info_list': [_periodRequest()],
        },
        MdlPagSvcClaim(
          username: user.username,
          userId: user.id,
          roleId: user.selectedRole?.id,
          target: getAclTargetStr(AclTarget.bill_p_entity),
          scope: '',
          operation: AclOperation.create.name,
        ),
        loginToken: user.loginToken,
      );
      if (!mounted || version != _manualLookupVersion) return;

      if (intervals.isNotEmpty &&
          intervals.every((row) => row['requires_assignment_start'] == 'true')) {
        setState(() {
          _startMeters
            ..clear()
            ..addEntries(intervals.map((row) => MapEntry(
                  row['meter_id'].toString(),
                  row['meter_sn'].toString(),
                )));
          _assignmentStarts.removeWhere((id, _) => !_startMeters.containsKey(id));
        });
        return;
      }
      final ids = <String>{};
      for (final interval in intervals) {
        final id = interval['interval_id'];
        final meterId = interval['meter_id']?.toString() ?? '';
        if (id is! String ||
            id.trim().isEmpty ||
            !ids.add(id) ||
            meterId.trim().isEmpty) {
          throw const FormatException(
            'Invalid or duplicate tenant meter interval',
          );
        }
      }
      setState(() {
        _manualIntervals = intervals;
        for (final interval in intervals) {
          final id = interval['interval_id'] as String;
          final draft = _rejectedQuantities[id];
          if (draft != null) _manualQuantities[id] = draft;
        }
        _rejectedQuantities.clear();
        _manualMeterError = intervals.isEmpty
            ? 'No tenant meter intervals were found for the selected period and tariffs.'
            : null;
      });
    } catch (error) {
      if (!mounted || version != _manualLookupVersion) return;
      setState(() {
        _manualMeterError = getErrorText(
          error,
          defaultErrorText: 'Unable to get tenant meters. Please try again.',
        );
      });
    } finally {
      if (mounted && version == _manualLookupVersion) {
        setState(() {
          _loadingManualMeters = false;
          _checkUsageOK();
        });
        _checkSingularBillReady();
      }
    }
  }

  Future<void> _getLegacyAutoUsageHints() async {
    final user = widget.loggedInUser!;
    final version = _manualLookupVersion;
    setState(() {
      _loadingLegacyHints = true;
      _legacyHintError = null;
    });
    try {
      final result = await queryPagTenantUsageSummary(
        widget.appConfig,
        {
          'scope': user.selectedScope.toScopeMap(),
          'item_type': PagDeviceCat.meter.name,
          'from_timestamp': _selectedFromDateTime.toString(),
          'to_timestamp': _selectedToDateTime.toString(),
          'item_id_type': ItemIdType.name.name,
          'tenant_list': [widget.tenantInfo],
        },
        MdlPagSvcClaim(
          username: user.username,
          userId: user.id,
          scope: AclScope.global.name,
          target: getAclTargetStr(AclTarget.tenant_p_usage),
          operation: AclOperation.read.name,
        ),
      );
      if (!mounted || version != _manualLookupVersion) return;
      final totals = <String, double>{};
      final summary = result.first['tenant_usage_summary'];
      for (final group in summary['meter_group_usage_list']) {
        final type = group['meter_type'] as String;
        final groupSummary = group['meter_group_usage_summary'];
        for (final meter in groupSummary?['meter_usage_list'] ?? const []) {
          final summary = meter['meter_usage_summary'];
          final usage = double.tryParse(summary['usage'].toString());
          final share = double.tryParse(summary['percentage'].toString());
          if (usage != null && share != null) {
            totals[type] = (totals[type] ?? 0) + usage * share / 100;
          }
        }
      }
      setState(() => _legacyAutoUsageHints.addAll(totals));
    } catch (error) {
      if (!mounted || version != _manualLookupVersion) return;
      setState(() {
        _legacyHintError = getErrorText(
          error,
          defaultErrorText: 'Error getting auto usage hint',
        );
      });
    } finally {
      if (mounted && version == _manualLookupVersion) {
        setState(() => _loadingLegacyHints = false);
      }
    }
  }

  double? _parseQuantity(String? text) {
    final value = double.tryParse(text?.trim() ?? '');
    return value != null && value.isFinite && value >= 0 ? value : null;
  }

  List<Map<String, dynamic>> get _manualMeterUsage => [
        for (final interval in _manualIntervals)
          {
            'interval_id': interval['interval_id'],
            'quantity':
                _parseQuantity(_manualQuantities[interval['interval_id']]),
          },
      ];

  Future<void> _checkTpInfo(String typeStr, String tpId) async {
    if (_selectedFromDateTime == null || _selectedToDateTime == null) {
      dev.log('Please select date range');
      return;
    }

    final selectorVersion = _tariffSelectorVersion;
    final tariff = _tariffPackages[typeStr]!;
    bool isCurrent() =>
        mounted &&
        selectorVersion == _tariffSelectorVersion &&
        tariff['id'].toString() == tpId;
    _errorTextTp = '';
    // System-cycle rates belong to a matching package and may span two slots.
    if (tariff['tpt_cat'] == 'system_cycle') {
      final error = await _checkBillingRate(typeStr, tpId);
      if (!isCurrent()) return;
      if (error != null) {
        _errorTextTp = error;
      } else {
        tariff['cycle_covered'] = true;
      }
      return;
    }
    Map<String, dynamic> queryMap = {
      'scope': widget.loggedInUser!.selectedScope.toScopeMap(),
      'tariff_package_id': tpId,
      'from_timestamp': _selectedFromDateTime!.toString(),
      'to_timestamp': _selectedToDateTime!.toString(),
      'is_time_slot': 'true',
      'meter_type': typeStr,
    };
    try {
      final tpInfo = await getTariffPackageTariffRateInfo(
        widget.appConfig,
        widget.loggedInUser!,
        queryMap,
        MdlPagSvcClaim(
          username: widget.loggedInUser!.username,
          userId: widget.loggedInUser!.id,
          target: '',
          scope: '',
          operation: '',
        ),
      );
      if (!isCurrent()) return;
      final tpRateList = tpInfo['tariff_package_tariff_rate_list'];
      if (tpRateList == null || tpRateList.isEmpty) {
        throw ItemNotFoundException(
          'no tariff package rate found for the selected date range',
        );
      }
      if (tpRateList.length > 1) {
        dev.log(
          'more than 1 tariff package rate found for the selected date range',
        );
        throw Exception(
          'more than 1 tariff package rate found for the selected date range',
        );
      }
      tariff['rate_info'] = tpRateList.first;
    } catch (err) {
      if (!isCurrent()) return;
      if (err is ItemNotFoundException) {
        const message =
            'no tariff package rate found for the selected date range';
        _errorTextTp = message;
        tariff['error'] = message;
      } else {
        dev.log(err.toString());
        _errorTextTp = getErrorText(
          err,
          defaultErrorText: 'error checking tariff package rate info',
        );
      }
    }
  }

  bool _checkingCoverage = false;
  String? _coverageError;

  Future<String?> _checkBillingRate(String type, String id) async {
    final user = widget.loggedInUser!;
    try {
      final result = await getTariffPackageTariffRateInfo(
        widget.appConfig,
        user,
        {
          'scope': user.selectedScope.toScopeMap(),
          'tenant_id': widget.tenantInfo['id'].toString(),
          'check_billing_coverage': true,
          'meter_type': type,
          'tariff_package_id': id,
          'from_timestamp': _selectedFromDateTime.toString(),
          'to_timestamp': _selectedToDateTime.toString(),
        },
        MdlPagSvcClaim(
          username: user.username,
          userId: user.id,
          target: '',
          scope: '',
          operation: '',
        ),
      ).timeout(const Duration(seconds: 30));
      if (result['covered'] == true) return null;
      if (result['covered'] == false && result['message'] is String &&
          (result['message'] as String).isNotEmpty) {
        return result['message'] as String;
      }
    } catch (error) {
      dev.log('Tariff check failed: $error');
    }
    return 'Could not verify tariff package $id ($type). Please retry.';
  }

  Future<void> _checkAssignedCoverage() async {
    final version = _tariffSelectorVersion;
    final checks = <Future<String?>>[];
    for (final type in widget.loggedInUser!.selectedScope.projectProfile!
        .getPortalMeterTypeTagList()) {
      final suffix = type.toLowerCase();
      final id = widget.tenantInfo['tp_id_$suffix'] ??
          widget.tenantInfo['tariff_package_id_$suffix'];
      if (id != null && id.toString().isNotEmpty) {
        checks.add(_checkBillingRate(type.toUpperCase(), id.toString()));
      }
    }
    final results = await Future.wait(checks);
    if (!mounted || version != _tariffSelectorVersion) return;
    final errors = results.whereType<String>().toList();
    if (checks.isEmpty) {
      errors.add('No assigned tariff package found. Check the tenant setup.');
    }
    setState(() {
      _checkingCoverage = false;
      _coverageError = errors.isEmpty ? null : errors.join('\n');
      _tariffPackageOK = errors.isEmpty;
      _checkUsageOK();
    });
    _checkSingularBillReady();
  }

  void _resetTariffPackage() {
    _tariffSelectorVersion++;
    _queryTariffPackageComplete = false;
    _totalTarriffPackageCount = 0;
    for (final tariff in _tariffPackages.values) {
      tariff.clear();
    }
    _errorTextTp = '';
    _coverageError = null;
    _checkingCoverage = _durationOK && _useAssignedTps && _useAutoUsage;
    _tariffPackageOK = _durationOK && _useAssignedTps && !_checkingCoverage;
    if (_checkingCoverage) _checkAssignedCoverage();
  }

  bool get _legacyUsageIsValid {
    final entries = _legacyQuantities.values.where(
      (text) => text.trim().isNotEmpty,
    );
    if (entries.length != 1) return false;
    final quantity = _parseQuantity(entries.single);
    return quantity != null && quantity <= 10000000;
  }

  void _checkUsageOK() {
    if (!_useAutoUsage && !_usesMeterIntervals) {
      _usageOK = _durationOK && _legacyUsageIsValid;
      _usageCostOK = _usageOK && _tariffPackageOK;
      return;
    }
    _usageOK = _durationOK &&
        (_useAutoUsage ||
            (!_loadingManualMeters &&
                _manualIntervals.isNotEmpty &&
                _manualIntervals.every(
                  (interval) =>
                      _parseQuantity(
                        _manualQuantities[interval['interval_id']],
                      ) !=
                      null,
                )));
    _usageCostOK = _usageOK && _tariffPackageOK;
  }

  void _checkSingularBillReady() {
    final isReady = _durationOK && _tariffPackageOK && _usageOK;
    widget.onChanged?.call(widget.singularBillKey, {
      if (_durationOK) ..._periodRequest(),
      'is_ready': isReady,
      if (isReady && !_useAutoUsage)
        if (_usesMeterIntervals)
          'manual_meter_usage': _manualMeterUsage
        else
          for (final entry in _legacyQuantities.entries)
            if (entry.value.trim().isNotEmpty)
              'manual_usage_${entry.key.toLowerCase()}': _parseQuantity(
                entry.value,
              ),
    });
  }

  @override
  void initState() {
    super.initState();

    widget.manualRefusal?.addListener(_onManualRefusal);
    widget.openManual?.addListener(_switchToManual);
    _selectedFromDateTime = widget.fromDateTime;
    _selectedToDateTime = widget.toDateTime;
  }

  @override
  void didUpdateWidget(WgtCreatePagSingularBill2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openManual != widget.openManual) {
      oldWidget.openManual?.removeListener(_switchToManual);
      widget.openManual?.addListener(_switchToManual);
    }
    if (oldWidget.manualRefusal != widget.manualRefusal) {
      oldWidget.manualRefusal?.removeListener(_onManualRefusal);
      widget.manualRefusal?.addListener(_onManualRefusal);
    }
  }

  @override
  void dispose() {
    widget.manualRefusal?.removeListener(_onManualRefusal);
    widget.openManual?.removeListener(_switchToManual);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(padding: widget.sidePadding, child: getSingluarBill());
  }

  Widget getSingluarBill() {
    return Container(
      width: widget.width ?? MediaQuery.of(context).size.width - 130,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).hintColor, width: 1),
        borderRadius: BorderRadius.circular(5),
      ),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      margin: const EdgeInsets.only(bottom: 13),
      child: Column(
        children: [
          getTimeRangePicker(),
          getDurationBox(),
          const Divider(thickness: 0.5),
          getTpLsBox(),
          verticalSpaceTiny,
          getTpInfoBox(),
          if (_checkingCoverage) const Text('Checking assigned tariff coverage…'),
          if (_coverageError != null) ...[
            Text(
              _coverageError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: () {
                setState(_resetTariffPackage);
                _checkSingularBillReady();
              },
              child: const Text('Retry tariff check'),
            ),
          ],
          verticalSpaceSmall,
          getUsageOptionBox(),
          verticalSpaceSmall,
          getManualUsageBox(),
          verticalSpaceTiny,
          getCheckers(),
        ],
      ),
    );
  }

  // Billing uses an exclusive midnight boundary. Both controls show calendar days.
  DateTime? get _lastBillableDay {
    final end = _selectedToDateTime;
    return end == null ? null : DateUtils.addDaysToDate(end, -1);
  }

  Widget getTimeRangePicker() {
    return WgtPagDateRangePickerMonthly(
      iniStartDateTime: _selectedFromDateTime,
      iniEndDateTime: _lastBillableDay,
      maxDurationDays: 550,
      maxSelectionDurationDays: 31,
      customRangeSelected: _customDateRangeSelected,
      monthPicked: _monthPicked,
      populateDefaultRange: false,
      onRangeSet: (startDate, endDate) async {
        if (startDate == null || endDate == null) return;

        endDate = DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          0,
          0,
          0,
          0,
        ).add(const Duration(days: 1));
        dev.log(
          'selected date range: ${startDate.toString()} to ${endDate.toString()}',
        );

        // align to mid night
        startDate = DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
          0,
          0,
          0,
          0,
        );
        setState(() {
          _selectedFromDateTime = startDate;
          _selectedToDateTime = endDate;

          _customDateRangeSelected = true;
          _monthPicked = null;

          _durationOK = true;

          _resetTariffPackage();
          _invalidateManualMeters();
          _checkUsageOK();
          _checkSingularBillReady();
        });
      },
      onMonthPicked: (selected) {
        setState(() {
          _monthPicked = selected;
          _selectedFromDateTime = DateTime(selected.year, selected.month, 1);
          final month = selected.month < 12 ? selected.month + 1 : 1;
          final year = selected.month < 12 ? selected.year : selected.year + 1;
          _selectedToDateTime = DateTime(year, month, 1);
          _customDateRangeSelected = false;

          _durationOK = true;

          _resetTariffPackage();
          _invalidateManualMeters();
          _checkUsageOK();
          _checkSingularBillReady();
        });
      },
    );
  }

  Widget getDurationBox() {
    final from = _selectedFromDateTime;
    final lastDay = _lastBillableDay;
    if (from == null || lastDay == null) return const SizedBox.shrink();

    // Count calendar days and display the last included day of the billing period.
    final firstDay = DateTime.utc(from.year, from.month, from.day);
    final lastUtcDay = DateTime.utc(lastDay.year, lastDay.month, lastDay.day);
    final days = lastUtcDay.difference(firstDay).inDays + 1;
    final fullDate = DateFormat('d MMM yyyy');
    final startFormat = firstDay.year == lastDay.year ? DateFormat('d MMM') : fullDate;
    final range = days == 1
        ? fullDate.format(firstDay)
        : '${startFormat.format(firstDay)}–${fullDate.format(lastDay)}';
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).hintColor.withAlpha(55),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          getTypeTag('Duration'),
          horizontalSpaceSmall,
          Text('$range ($days ${days == 1 ? 'day' : 'days'})'),
        ],
      ),
    );
  }

  void _selectManualTariff(String type, Map<String, dynamic>? selection) {
    final tariff = _tariffPackages[type]!;
    if (tariff['id']?.toString() == selection?['id']?.toString()) return;
    setState(() {
      tariff.clear();
      if (selection != null) tariff.addAll(selection);
      _invalidateManualMeters();
      _tariffPackageOK = _tariffPackages.values.any(
        (entry) => entry.isNotEmpty,
      );
      _checkUsageOK();
    });
    _checkSingularBillReady();
  }

  Widget getTpLsBox() {
    if (_useAssignedTps ||
        (!_useAutoUsage && (!_durationOK || !_usesMeterIntervals))) {
      return Container();
    }
    final selectorVersion = _tariffSelectorVersion;
    final meterTypeTagList = widget.loggedInUser!.selectedScope.projectProfile!
        .getPortalMeterTypeTagList()
        .where(_tariffPackages.containsKey);

    List<Widget> tpLsWidgets = [];
    for (var meterTypeTag in meterTypeTagList) {
      tpLsWidgets.add(
        Row(
          children: [
            SizedBox(width: 45, child: getTypeTag(meterTypeTag)),
            horizontalSpaceTiny,
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => WgtListSearchItemFlexi(
                  key: ValueKey((selectorVersion, meterTypeTag)),
                  appConfig: widget.appConfig,
                  width: constraints.maxWidth,
                  initialFilterMap:
                      _useAutoUsage ? const {} : {'meter_type': meterTypeTag},
                  initialFilterGroupType: PagFilterGroupType.spec,
                  pagAppContext: widget.appContext,
                  // itemKind: PagItemKind.tariffPackage,
                  itemKind: PagItemKind.tariff,
                  listContextType: PagListContextType.info,
                  isSingleItemMode: true,
                  showList: false,
                  prefKey: '${widget.appContext.route}_tp',
                  hint: 'Select Tariff Package',
                  onSearching: () {
                    if (mounted &&
                        !_useAutoUsage &&
                        selectorVersion == _tariffSelectorVersion) {
                      _selectManualTariff(meterTypeTag, null);
                    }
                  },
                  onResult: (Map<String, dynamic> itemFindResult) async {
                    if (!mounted || selectorVersion != _tariffSelectorVersion) {
                      return;
                    }
                    final itemList = itemFindResult['item_list'];
                    if (!_useAutoUsage) {
                      final selection = itemList is List &&
                              itemList.length == 1 &&
                              itemList.first['meter_type'] == meterTypeTag &&
                              itemList.first['id'] != null
                          ? itemList.first
                          : null;
                      _selectManualTariff(
                        meterTypeTag,
                        selection == null
                            ? null
                            : Map<String, dynamic>.from(selection),
                      );
                      return;
                    }
                    if (itemList is! List) return;
                    setState(() {
                      _tariffPackageOK = false;
                      _checkUsageOK();
                    });
                    _checkSingularBillReady();
                    if (itemList.length == 1) {
                      final String type = itemList.first['meter_type'];
                      final tariff = _tariffPackages[type];
                      if (tariff != null) {
                        tariff.clear();
                        tariff.addAll(Map<String, dynamic>.from(itemList.first));
                        await _checkTpInfo(type, tariff['id'].toString());
                      }
                    }
                    if (!mounted || selectorVersion != _tariffSelectorVersion) {
                      return;
                    }
                    setState(() {
                      _totalTarriffPackageCount = itemList.length;
                      _queryTariffPackageComplete = true;
                      _tariffPackageOK = itemList.length == 1 &&
                          _tariffPackages.values.any((t) => t.isNotEmpty) &&
                          _tariffPackages.values.every(
                            (t) => t.isEmpty ||
                                t['rate_info'] != null ||
                                t['cycle_covered'] == true,
                          );
                      _checkUsageOK();
                    });
                    _checkSingularBillReady();
                  },
                ),
              ),
            ),
          ],
        ),
      );
      // tpLsWidgets.add(verticalSpaceSmall);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  _showTpSelector = !_showTpSelector;
                });
              },
              child: Icon(
                _showTpSelector ? Icons.arrow_drop_down : Icons.arrow_right,
                size: 30,
              ),
            ),
            horizontalSpaceSmall,
            getTypeTag('Tariff Package'),
            horizontalSpaceTiny,
            const Text('Select tariff package(s) for the selected duration'),
          ],
        ),
        verticalSpaceSmall,
        if (_showTpSelector) Column(children: [...tpLsWidgets]),
      ],
    );
  }

  Widget getTpInfoBox() {
    if (!_durationOK || (!_useAutoUsage && _usesMeterIntervals)) {
      return Container();
    }
    if (_errorTextTp.isNotEmpty) {
      return getErrorTextPrompt(context: context, errorText: _errorTextTp);
    }
    EdgeInsets padding = const EdgeInsets.all(0);
    return !_queryTariffPackageComplete
        ? Container()
        : _totalTarriffPackageCount == 0
            ? const EmptyResult(
                width: 250, height: 50, message: 'No tariff package found')
            : _totalTarriffPackageCount > 1
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).hintColor,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: xtInfoBox(
                        icon: Icon(
                          Icons.info,
                          color: Theme.of(context).hintColor,
                        ),
                        text:
                            'More than 1 tariff package found, please refine your search.',
                        textStyle: TextStyle(
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_tariffPackageE.isNotEmpty)
                        Padding(
                          padding: padding,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).hintColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              // mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                getTypeTag('E'),
                                horizontalSpaceSmall,
                                Text(
                                    '${_tariffPackageE['name']}${_tariffPackageE['label'] == null ? '' : ' - ${_tariffPackageE['label']}'} (${_tariffPackageE['tpt_label']}, ${_tariffPackageE['tpt_cat']})'),
                                horizontalSpaceSmall,
                                getCheckTpRateInfo('E'),
                              ],
                            ),
                          ),
                        ),
                      if (_tariffPackageW.isNotEmpty)
                        Padding(
                          padding: padding,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).hintColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              // mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                getTypeTag('W'),
                                horizontalSpaceSmall,
                                Text(
                                    '${_tariffPackageW['name']}${_tariffPackageW['label'] == null ? '' : ' - ${_tariffPackageW['label']}'}'),
                                horizontalSpaceSmall,
                                getCheckTpRateInfo('W'),
                              ],
                            ),
                          ),
                        ),
                      if (_tariffPackageB.isNotEmpty)
                        Padding(
                          padding: padding,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).hintColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                getTypeTag('B'),
                                horizontalSpaceSmall,
                                Text(
                                    '${_tariffPackageB['name']}${_tariffPackageB['label'] == null ? '' : ' - ${_tariffPackageB['label']}'}'),
                                horizontalSpaceSmall,
                                getCheckTpRateInfo('B'),
                              ],
                            ),
                          ),
                        ),
                      if (_tariffPackageN.isNotEmpty)
                        Padding(
                          padding: padding,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).hintColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                getTypeTag('N'),
                                horizontalSpaceSmall,
                                Text(
                                    '${_tariffPackageN['name']}${_tariffPackageN['label'] == null ? '' : ' - ${_tariffPackageN['label']}'}'),
                                horizontalSpaceSmall,
                                getCheckTpRateInfo('N'),
                              ],
                            ),
                          ),
                        ),
                      if (_tariffPackageG.isNotEmpty)
                        Padding(
                          padding: padding,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).hintColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                getTypeTag('G'),
                                horizontalSpaceSmall,
                                Text(
                                    '${_tariffPackageG['name']}${_tariffPackageG['label'] == null ? '' : ' - ${_tariffPackageG['label']}'}'),
                                horizontalSpaceSmall,
                                getCheckTpRateInfo('G'),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
  }

  Widget getCheckTpRateInfo(String type) {
    Map<String, dynamic> tariffPackage = {};
    switch (type) {
      case 'E':
        tariffPackage = _tariffPackageE;
      case 'W':
        tariffPackage = _tariffPackageW;
      case 'B':
        tariffPackage = _tariffPackageB;
      case 'N':
        tariffPackage = _tariffPackageN;
      case 'G':
        tariffPackage = _tariffPackageG;
      default:
        // return Container();
        tariffPackage = {};
    }

    if (tariffPackage.isEmpty) {
      return Text(
        'No tariff package selected',
        style: TextStyle(
          color: Theme.of(context).hintColor,
        ),
      );
    }
    if (tariffPackage['error'] != null) {
      return Text(
        tariffPackage['error'],
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (tariffPackage['cycle_covered'] == true) {
      return const Text('Cycle rates verified');
    }
    if (tariffPackage['rate_info'] == null) {
      return Text(
        'No rate info found',
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    String rate = tariffPackage['rate_info']['rate'];
    String gstStr = tariffPackage['rate_info']['gst'];
    double gst = double.parse(gstStr);
    String fromTimestamp = tariffPackage['rate_info']['from_timestamp'];
    String toTimestamp = tariffPackage['rate_info']['to_timestamp'];
    return Text(
      'Rate: $rate, GST: ${gst.toStringAsFixed(0)}% From: ${fromTimestamp.substring(0, 10)} To: ${toTimestamp.substring(0, 10)}',
      style: TextStyle(
        color: Theme.of(context).hintColor,
      ),
    );
  }

  Widget getUsageOptionBox() {
    if (!_durationOK) {
      return Container();
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        //checkbox
        Row(
          children: [
            Checkbox(
              value: _useAssignedTps,
              onChanged: (value) {
                setState(() {
                  _useAssignedTps = value!;
                  _resetTariffPackage();
                  if (_usesMeterIntervals) _invalidateManualMeters();
                  _checkUsageOK();
                  _checkSingularBillReady();
                });
              },
            ),
            const Text('Use Assigned TPs'),
            horizontalSpaceSmall,
            Checkbox(
              value: _useAutoUsage,
              onChanged: (value) {
                setState(() {
                  _useAutoUsage = value!;
                  _resetTariffPackage();
                  _invalidateManualMeters();
                  _checkUsageOK();
                  _checkSingularBillReady();
                });
              },
            ),
            const Text('Use auto usage'),
          ],
        ),
      ],
    );
  }

  bool _validStart(String? value) {
    if (value == null || value.length != 16) return false;
    final format = DateFormat('yyyy-MM-dd HH:mm');
    final date = format.tryParseStrict(value);
    return date != null && date.year > 0 && format.format(date) == value;
  }

  Widget _assignmentStartField(String id, String serial) {
    void update(String value) {
      setState(() {
        _assignmentStarts[id] = value.trim();
        _invalidateManualMeters(keepDraft: true);
        _rejectedQuantities.clear();
        _checkUsageOK();
      });
      _checkSingularBillReady();
    }

    return MeterReadingInputBox(
      child: WgtTextField(
        key: ValueKey('assignment-start-$id'),
        appConfig: widget.appConfig,
        labelText: 'Meter assignment start – $serial',
        hintText: 'YYYY-MM-DD HH:mm',
        initialValue: _assignmentStarts[id] ?? '',
        validator: (input) => _validStart(input.trim()) ? null : 'Use YYYY-MM-DD HH:mm',
        onChanged: update,
        onClear: () => update(''),
      ),
    );
  }

  Widget getManualUsageBox() {
    if (_useAutoUsage || !_durationOK) return const SizedBox.shrink();
    if (!_usesMeterIntervals) return _getLegacyManualUsageBox();
    // Keep a shared meter's interval editable once, even when it serves several groups.
    final groups = <String, Map<String, List<Map<String, dynamic>>>>{};
    for (final interval in _manualIntervals) {
      final memberships = interval['meter_groups'] as List? ?? const [];
      final groupKey = memberships.map((g) => g['id']).join(',');
      final meters = groups.putIfAbsent(groupKey, () => {});
      (meters[interval['meter_id'].toString()] ??= []).add(interval);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: meterReadingFormWidth),
      child: Column(
        children: [
          const Text(
            'Enter final billable usage for every meter interval. Enter 0 for no usage.',
            textAlign: TextAlign.center,
          ),
          verticalSpaceSmall,
          if (_startMeters.isNotEmpty) ...[
            const Text(
              'These meters have no recorded assignment start date. Enter the verified '
              'assignment date and time for each meter, then click Get tenant meters again. '
              'These dates apply only to this manual bill and will not update historical records.',
            ),
            verticalSpaceSmall,
            const Text(
              'Enter the date and time this meter was assigned to the tenant '
              '(e.g. 2026-11-01 00:00). This is not the meter reading.',
            ),
            verticalSpaceSmall,
            for (final meter in _startMeters.entries)
              _assignmentStartField(meter.key, meter.value),
            verticalSpaceSmall,
          ],
          WgtCommButton(
            key: ValueKey(_manualLookupVersion),
            inComm: _loadingManualMeters,
            label: _loadingManualMeters ? 'Retrieving tenant meters...' : 'Get tenant meters',
            enabled: _tariffPackageOK && !_loadingManualMeters,
            onPressed: _getManualMeters,
          ),
          verticalSpaceSmall,
          if (!_tariffPackageOK)
            const Text('Select a tariff package to get tenant meters.'),
          if (_manualMeterError != null)
            getErrorTextPrompt(context: context, errorText: _manualMeterError!),
          for (final meters in groups.values) _getManualGroupCard(meters),
        ],
      ),
    );
  }

  Widget _getManualGroupCard(Map<String, List<Map<String, dynamic>>> meters) {
    final groups = meters.values.first.first['meter_groups'] as List? ?? const [];
    final names = [
      for (final group in groups)
        (group['name'] as String? ?? '').isEmpty ? 'MG ${group['id']}' : group['name'],
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MeterGroupCard(
        name: names.isEmpty ? 'Meter group unavailable' : names.join(' / '),
        label: groups.map((g) => g['label'] ?? '').where((label) => label != '').join(' / '),
        meters: [for (final intervals in meters.values) _getManualMeterRow(intervals)],
      ),
    );
  }

  Widget _getLegacyManualUsageBox() {
    const units = {
      'E': 'kWh',
      'W': 'Cu M',
      'B': 'kWh',
      'N': 'Cu M',
      'G': 'kWh',
    };
    final tooManyEntries =
        _legacyQuantities.values.where((v) => v.trim().isNotEmpty).length > 1;
    return Column(
      children: [
        const Text('Please put value AFTER usage factor applied'),
        Text(
          tooManyEntries
              ? 'Manual usage must contain only one meter type'
              : 'Enter manual usage for one meter type only',
          style: TextStyle(
            color: tooManyEntries ? Theme.of(context).colorScheme.error : null,
          ),
        ),
        TextButton(
          onPressed: _loadingLegacyHints ? null : _getLegacyAutoUsageHints,
          child: const Text('Get Auto Usage Hint'),
        ),
        if (_legacyHintError != null)
          getErrorTextPrompt(context: context, errorText: _legacyHintError!),
        for (final entry in units.entries)
          _getLegacyUsageField(entry.key, entry.value),
      ],
    );
  }

  Widget _getLegacyUsageField(String type, String unit) {
    final hint = _legacyAutoUsageHints[type];
    final input = _legacyQuantities[type]?.trim() ?? '';
    final quantity = _parseQuantity(input);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hint != null) SelectableText(hint.toStringAsFixed(3)),
        getTypeTag(type),
        horizontalSpaceSmall,
        SizedBox(
          width: 185,
          child: TextField(
            key: ValueKey((_manualLookupVersion, type)),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Manual $type Usage ($unit)',
              errorText:
                  input.isNotEmpty && (quantity == null || quantity > 10000000)
                      ? 'Enter a value from 0 to 10000000'
                      : null,
            ),
            onChanged: (value) {
              setState(() {
                _legacyQuantities[type] = value;
                _checkUsageOK();
              });
              _checkSingularBillReady();
            },
          ),
        ),
      ],
    );
  }

  Widget _getManualMeterRow(List<Map<String, dynamic>> intervals) {
    final meter = intervals.first;
    final serial = meter['meter_sn']?.toString().trim();
    final location = meter['meter_location']?.toString().trim();
    final label =
        serial == null || serial.isEmpty ? 'Meter ${meter['meter_id']}' : serial;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          MeterReadingHeading([
            if ((meter['meter_name'] ?? '') != '' && meter['meter_name'] != label)
              meter['meter_name'],
            label,
          ].join(' - ')),
          Text('${location == null || location.isEmpty ? 'Location not available' : location} · '
              '${meter['utility_type']} (${meter['unit']})'),
          for (final interval in intervals) _getManualMeterField(interval),
        ],
      ),
    );
  }

  Widget _getManualMeterField(Map<String, dynamic> interval) {
    final id = interval['interval_id'] as String;
    final version = _manualLookupVersion;
    final value = _manualQuantities[id] ?? '';
    final from = interval['from_timestamp'].toString().replaceFirst('T', ' ');
    final to = interval['to_timestamp'].toString().replaceFirst('T', ' ');
    final unit = interval['unit'];
    final label = 'usage ($unit)';

    void updateUsage(String value) {
      if (version != _manualLookupVersion) return;
      setState(() {
        _manualQuantities[id] = value;
        _checkUsageOK();
      });
      _checkSingularBillReady();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$from to $to · Rate: ${interval['rate']} per $unit'),
          verticalSpaceTiny,
          MeterReadingInputBox(
            child: WgtTextField(
              key: ValueKey((version, id)),
              appConfig: widget.appConfig,
              labelText: label,
              hintText: label,
              initialValue: value,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (String input) {
                if (input.trim().isEmpty) return 'Required';
                return _parseQuantity(input) == null
                    ? 'Enter a finite number greater than or equal to 0'
                    : null;
              },
              onChanged: updateUsage,
              onClear: () => updateUsage(''),
            ),
          ),
        ],
      ),
    );
  }

  Widget getTypeTag(String type) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withAlpha(128),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(type),
    );
  }

  Widget getCheckers() {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      xtInfoBox(
          iconTextSpace: 3,
          icon: _durationOK
              ? Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                )
              : Icon(
                  Icons.pending,
                  color: Theme.of(context).hintColor,
                ),
          text: 'Duration'),
      xtInfoBox(
        iconTextSpace: 3,
        icon: _tariffPackageOK
            ? Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              )
            : Icon(
                Icons.pending,
                color: Theme.of(context).hintColor,
              ),
        text: 'Tariff Package',
      ),
      xtInfoBox(
          iconTextSpace: 3,
          icon: _usageOK
              ? Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                )
              : Icon(
                  Icons.pending,
                  color: Theme.of(context).hintColor,
                ),
          text: 'Usage'),
      xtInfoBox(
          iconTextSpace: 3,
          icon: _usageCostOK
              ? Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                )
              : Icon(
                  Icons.pending,
                  color: Theme.of(context).hintColor,
                ),
          text: 'Usage Cost'),
    ]);
  }
}
