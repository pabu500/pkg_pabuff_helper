import '../billing_helper/bill_credit_adjustments.dart';

import 'package:buff_helper/pagrid_helper/ems_helper/usage/usage_stat_helper.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../pag_helper/def_helper/dh_pag_bill.dart';
import '../../../pag_helper/def_helper/dh_pag_finance.dart';
import '../../../pag_helper/model/mdl_history.dart';
import '../../../pag_helper/model/mdl_pag_app_config.dart';
import '../../../pag_helper/wgt/app/ems/wgt_line_item.dart';
import '../../../up_helper/helper/pag_meter_type_helper.dart';
import 'wgt_pag_meter_stat_core.dart';

Widget getPagTypeUsageStat(
    BuildContext context, String meterTypeTag, Map<String, double> usage,
    {int usageDecimals = 3,
    int rateDecimals = 4,
    int costDecimals = 2,
    bool isSubTenant = false,
    bool showFactoredUsage = true}) {
  MeterType? type = getMeterType(meterTypeTag);
  Color statColor = Theme.of(context).colorScheme.onSurface.withAlpha(210);
  double usageVal = usage['usage'] as double;
  if (showFactoredUsage) {
    if (usage['factor'] != null) {
      usageVal = usageVal * usage['factor']!;
    } else {
      throw Exception('Factor is null');
    }
  }
  return Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Container(
      // height: 100,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      // constraints: const BoxConstraints(maxHeight: 120),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade600, width: 1),
        borderRadius: BorderRadius.circular(5.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Padding(
              padding: const EdgeInsets.only(top: 25),
              child: Row(
                children: [
                  getDeviceTypeIcon(type, iconSize: 21, iconColor: statColor),
                  // horizontalSpaceTiny,
                  Text(
                    meterTypeTag.toUpperCase(),
                    style: TextStyle(
                      fontSize: 18,
                      color: statColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          horizontalSpaceSmall,
          SizedBox(
            width: 200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${getDeivceTypeUnit(type)}',
                  style: defStatStyleSmall,
                ),
                getStatWithUnit(
                  isSubTenant
                      ? '(${getCommaNumberStr(usageVal, decimal: usageDecimals)})'
                      : getCommaNumberStr(usageVal, decimal: usageDecimals),
                  getDeivceTypeUnit(type),
                  statStrStyle: defStatStyleLarge.copyWith(
                    color: statColor,
                  ),
                  unitStyle: defStatStyleSmall,
                  showUnit: false,
                ),
                if (showFactoredUsage && (usage['factor'] ?? 1) < 0.99999)
                  Text(
                    'Factor: ${(1 / (usage['factor'] ?? 1)).toStringAsFixed(5)}',
                    style: defStatStyleSmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget getPagUsageTitle(
  BuildContext context,
  DateTime fromDatetime,
  DateTime toDatetime,
  DateTime? effectiveToDatetime,
  bool isMonthly,
  String? tenantLabel,
  String tenantName,
  String? tenantAccountId,
  bool isBillMode,
  String cycleStr,
  String billDate,
  String dueDate,
) {
  // String rangeStr = getTimeRangeStr(
  //   fromDatetime,
  //   toDatetime,
  //   targetInterval: isMonthly ? 'monthly' : 'daily',
  //   useMiddle: isMonthly ? true : false,
  // );
  if (isBillMode) {
    assert(cycleStr.isNotEmpty, 'CycleStr is empty');
    assert(billDate.isNotEmpty, 'BillDate is empty');
  }

  final strDueDate =
      dueDate.isNotEmpty ? 'Due Date: ${dueDate.substring(0, 10)}' : '';

  return ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 380),
    child: Container(
      padding: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: Theme.of(context).hintColor,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tenantLabel ?? '',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).hintColor,
            ),
          ),
          Row(
            children: [
              Text(
                tenantName,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).hintColor.withAlpha(210),
                ),
              ),
              horizontalSpaceSmall,
              Text(
                tenantAccountId ?? '',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).hintColor.withAlpha(210),
                ),
              ),
            ],
          ),
          verticalSpaceSmall,
          if (isBillMode)
            Row(
              children: [
                Text(
                  cycleStr,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                horizontalSpaceTiny,
                Text(
                  'Bill Date: ${billDate.substring(0, 10)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                horizontalSpaceTiny,
                Text(
                  strDueDate,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

Widget getPagUsageTypeTopStat(
    BuildContext context,
    bool isBillMode,
    double? netUsageE,
    double? costE,
    double? netUsageW,
    double? costW,
    double? netUsageB,
    double? costB,
    double? netUsageN,
    double? costN,
    double? netUsageG,
    double? costG,
    {int usageDecimals = 3,
    int rateDecimals = 4,
    int costDecimals = 3,
    String? displayContextStr}) {
  TextStyle valueStyle = TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: 34,
    color: Theme.of(context).colorScheme.onSurface.withAlpha(210),
  );
  return Row(
    children: [
      if (netUsageE != null)
        Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Column(
            children: [
              getPagMeterTypeWidget(MeterType.electricity1p, context),
              isBillMode
                  ? getStatWithUnit(
                      getCommaNumberStr(costE, decimal: costDecimals), 'SGD',
                      statStrStyle: valueStyle)
                  : getStatWithUnit(
                      getCommaNumberStr(netUsageE, decimal: usageDecimals),
                      getDeivceTypeUnit(MeterType.electricity1p),
                      statStrStyle: valueStyle),
            ],
          ),
        ),
      if (netUsageB != null)
        Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Column(
            children: [
              getPagMeterTypeWidget(MeterType.btu, context,
                  displayContextStr: displayContextStr),
              isBillMode
                  ? getStatWithUnit(
                      getCommaNumberStr(costB, decimal: costDecimals), 'SGD',
                      statStrStyle: valueStyle)
                  : getStatWithUnit(
                      getCommaNumberStr(netUsageB, decimal: usageDecimals),
                      getDeivceTypeUnit(MeterType.btu,
                          displayContextStr: displayContextStr),
                      statStrStyle: valueStyle),
            ],
          ),
        ),
      if (netUsageW != null)
        Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Column(
            children: [
              getPagMeterTypeWidget(MeterType.water, context),
              isBillMode
                  ? getStatWithUnit(
                      getCommaNumberStr(costW, decimal: costDecimals), 'SGD',
                      statStrStyle: valueStyle)
                  : getStatWithUnit(
                      getCommaNumberStr(netUsageW, decimal: usageDecimals),
                      getDeivceTypeUnit(MeterType.water),
                      statStrStyle: valueStyle),
            ],
          ),
        ),
      if (netUsageN != null)
        Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Column(
            children: [
              getPagMeterTypeWidget(MeterType.newater, context),
              isBillMode
                  ? getStatWithUnit(
                      getCommaNumberStr(costN, decimal: costDecimals), 'SGD',
                      statStrStyle: valueStyle)
                  : getStatWithUnit(
                      getCommaNumberStr(netUsageN, decimal: usageDecimals),
                      getDeivceTypeUnit(MeterType.newater),
                      statStrStyle: valueStyle),
            ],
          ),
        ),
      if (netUsageG != null)
        Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Column(
            children: [
              getPagMeterTypeWidget(MeterType.gas, context),
              isBillMode
                  ? getStatWithUnit(
                      getCommaNumberStr(costG, decimal: costDecimals), 'SGD',
                      statStrStyle: valueStyle)
                  : getStatWithUnit(
                      getCommaNumberStr(netUsageG, decimal: usageDecimals),
                      getDeivceTypeUnit(MeterType.gas),
                      statStrStyle: valueStyle),
            ],
          ),
        ),
    ],
  );
}

Widget getPagTypeUsageNet(
  BuildContext context,
  MdlPagUser loggedInUser,
  MdlPagAppConfig appConfig,
  double? netUsageE,
  double? rateE,
  double? netUsageW,
  double? rateW,
  double? netUsageB,
  double? rateB,
  double? netUsageN,
  double? rateN,
  double? netUsageG,
  double? rateG, {
  int usageDecimals = 3,
  int rateDecimals = 4,
  int costDecimals = 2,
  double width = 750,
  String displayContontextStr = '',
}) {
  if (netUsageE == null &&
      netUsageW == null &&
      netUsageB == null &&
      netUsageN == null &&
      netUsageG == null) {
    return Container();
  }
  return SizedBox(
    width: width,
    child: Column(children: [
      verticalSpaceSmall,
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Symbols.functions,
              size: 21, color: Theme.of(context).colorScheme.primary),
          horizontalSpaceTiny,
          Text(
            'Net Usage',
            style: TextStyle(
              fontSize: 18,
              color: Theme.of(context).hintColor.withAlpha(210),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      if (netUsageE != null)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: WgtPagUsageStatCore(
            loggedInUser: loggedInUser,
            appConfig: appConfig,
            displayContextStr: displayContontextStr,
            isBillMode: true,
            rate: rateE,
            statColor: Theme.of(context).colorScheme.onSurface.withAlpha(210),
            showTrending: false,
            statVirticalStack: false,
            height: 110,
            usageDecimals: usageDecimals,
            rateDecimals: rateDecimals,
            costDecimals: costDecimals,
            meterType: MeterType.electricity1p,
            meterId: 'E',
            meterIdType: ItemIdType.name,
            itemType: ItemType.meter_iwow,
            historyType: PagItemHistoryType.meterListUsageSummary,
            isStaticUsageStat: true,
            meterUsageSummary: {'usage': netUsageE},
          ),
        ),
      if (netUsageB != null)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: WgtPagUsageStatCore(
            loggedInUser: loggedInUser,
            appConfig: appConfig,
            displayContextStr: displayContontextStr,
            isBillMode: true,
            rate: rateB,
            statColor: Theme.of(context).colorScheme.onSurface.withAlpha(210),
            showTrending: false,
            statVirticalStack: false,
            height: 110,
            usageDecimals: usageDecimals,
            rateDecimals: rateDecimals,
            costDecimals: costDecimals,
            meterType: MeterType.btu,
            meterId: 'B',
            meterIdType: ItemIdType.name,
            itemType: ItemType.meter_iwow,
            historyType: PagItemHistoryType.meterListUsageSummary,
            isStaticUsageStat: true,
            meterUsageSummary: {'usage': netUsageB},
          ),
        ),
      if (netUsageW != null)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: WgtPagUsageStatCore(
            loggedInUser: loggedInUser,
            appConfig: appConfig,
            displayContextStr: displayContontextStr,
            isBillMode: true,
            rate: rateW,
            statColor: Theme.of(context).colorScheme.onSurface.withAlpha(210),
            showTrending: false,
            statVirticalStack: false,
            height: 110,
            usageDecimals: usageDecimals,
            rateDecimals: rateDecimals,
            costDecimals: costDecimals,
            meterType: MeterType.water,
            meterId: 'W',
            meterIdType: ItemIdType.name,
            itemType: ItemType.meter_iwow,
            historyType: PagItemHistoryType.meterListUsageSummary,
            isStaticUsageStat: true,
            meterUsageSummary: {'usage': netUsageW},
          ),
        ),
      if (netUsageN != null)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: WgtPagUsageStatCore(
            loggedInUser: loggedInUser,
            appConfig: appConfig,
            displayContextStr: displayContontextStr,
            isBillMode: true,
            rate: rateN,
            statColor: Theme.of(context).colorScheme.onSurface.withAlpha(210),
            showTrending: false,
            statVirticalStack: false,
            height: 110,
            usageDecimals: usageDecimals,
            rateDecimals: rateDecimals,
            costDecimals: costDecimals,
            meterType: MeterType.newater,
            meterId: 'N',
            meterIdType: ItemIdType.name,
            itemType: ItemType.meter_iwow,
            historyType: PagItemHistoryType.meterListUsageSummary,
            isStaticUsageStat: true,
            meterUsageSummary: {'usage': netUsageN},
          ),
        ),
      if (netUsageG != null)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: WgtPagUsageStatCore(
            loggedInUser: loggedInUser,
            appConfig: appConfig,
            displayContextStr: displayContontextStr,
            isBillMode: true,
            rate: rateG,
            statColor: Theme.of(context).colorScheme.onSurface.withAlpha(210),
            showTrending: false,
            statVirticalStack: false,
            height: 110,
            usageDecimals: usageDecimals,
            rateDecimals: rateDecimals,
            costDecimals: costDecimals,
            meterType: MeterType.gas,
            meterId: 'G',
            meterIdType: ItemIdType.name,
            itemType: ItemType.meter_iwow,
            historyType: PagItemHistoryType.meterListUsageSummary,
            isStaticUsageStat: true,
            meterUsageSummary: {'usage': netUsageG},
          ),
        ),
    ]),
  );
}

// Widget getPagTotal(
//     BuildContext context,
//     double? costE,
//     double? costW,
//     double? costB,
//     double? costN,
//     double? costG,
//     double? costLineItems,
//     double gst,
//     String tenantType,
//     {double width = 750.0}) {
//   double? totalCost;
//   if (costE != null) {
//     totalCost = (totalCost ?? 0) + costE;
//   }
//   if (costW != null) {
//     totalCost = (totalCost ?? 0) + costW;
//   }
//   if (costB != null) {
//     totalCost = (totalCost ?? 0) + costB;
//   }
//   if (costN != null) {
//     totalCost = (totalCost ?? 0) + costN;
//   }
//   if (costG != null) {
//     totalCost = (totalCost ?? 0) + costG;
//   }
//   if (costLineItems != null) {
//     totalCost = (totalCost ?? 0) + costLineItems;
//   }
//   double? subTotalAmt = totalCost;
//   if (subTotalAmt != null) {
//     // subTotalAmt = getRoundUp(subTotalAmt, 2);
//     // subTotalAmt = getRound(subTotalAmt, 2);
//   }
//   double? totalAmt = subTotalAmt;
//   bool applyGst = false;
//   double? gstAmt;
//   if (TenantType.cw_nus_internal != getTenantType(tenantType)) {
//     applyGst = true;
//     if (subTotalAmt != null && gst != null) {
//       subTotalAmt = getRound(subTotalAmt, 2);
//       gstAmt = subTotalAmt * gst / 100;
//       gstAmt = getRoundUp(gstAmt, 2);
//       // total = subTotal + subTotal * (gst / 100);
//       totalAmt = subTotalAmt + gstAmt;
//     }
//   } else {
//     applyGst = false;
//     if (subTotalAmt != null) {
//       totalAmt = getRoundUp(subTotalAmt, 2);
//     }
//   }
//   return Container(
//     width: width,
//     // height: 80,
//     padding: const EdgeInsets.symmetric(horizontal: 21),
//     // constraints: const BoxConstraints(maxHeight: 130),
//     decoration: BoxDecoration(
//       border:
//           Border.all(color: Theme.of(context).colorScheme.primary, width: 1),
//       borderRadius: BorderRadius.circular(5.0),
//     ),
//     child: Column(
//       children: [
//         if (applyGst)
//           Padding(
//             padding: const EdgeInsets.only(top: 10),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 SizedBox(
//                   width: 210,
//                   child: Text(
//                     'Sub Total',
//                     style: defStatStyle,
//                   ),
//                 ),
//                 horizontalSpaceSmall,
//                 getStatWithUnit(
//                   getCommaNumberStr(subTotalAmt, decimal: 2),
//                   'SGD',
//                   statStrStyle: defStatStyle.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         if (applyGst)
//           Padding(
//             padding: const EdgeInsets.only(top: 5),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 SizedBox(
//                   width: 210,
//                   child: Text(
//                     'GST ($gst%)',
//                     style: defStatStyle,
//                   ),
//                 ),
//                 horizontalSpaceSmall,
//                 getStatWithUnit(
//                   // getCommaNumberStr(subTotal * (gst / 100), decimal: 2),
//                   getCommaNumberStr(gstAmt, decimal: 2),
//                   'SGD',
//                   statStrStyle: defStatStyle.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         Padding(
//           padding: const EdgeInsets.only(top: 5),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.start,
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               SizedBox(
//                 width: 210,
//                 child: Text(
//                   'Total',
//                   style: defStatStyleLarge.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ),
//               horizontalSpaceSmall,
//               getStatWithUnit(
//                 // getCommaNumberStr(total, decimal: 2),
//                 getCommaNumberStr(totalAmt, decimal: 2, isRoundUp: false),
//                 'SGD',
//                 statStrStyle: defStatStyleLarge.copyWith(
//                   color:
//                       Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

// Widget getPagTotal2(BuildContext context, double gst, double? subTotalAmt,
//     double? gstAmt, double? totalAmt, String tenantType,
//     {double width = 750.0}) {
//   bool applyGst = tenantType != 'cw_nus_internal';

//   return Container(
//     width: width,
//     // height: 80,
//     padding: const EdgeInsets.symmetric(horizontal: 21),
//     // constraints: const BoxConstraints(maxHeight: 130),
//     decoration: BoxDecoration(
//       border:
//           Border.all(color: Theme.of(context).colorScheme.primary, width: 1),
//       borderRadius: BorderRadius.circular(5.0),
//     ),
//     child: Column(
//       children: [
//         if (applyGst)
//           Padding(
//             padding: const EdgeInsets.only(top: 10),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 SizedBox(
//                   width: 210,
//                   child: Text(
//                     'Sub Total',
//                     style: defStatStyle,
//                   ),
//                 ),
//                 horizontalSpaceSmall,
//                 getStatWithUnit(
//                   getCommaNumberStr(subTotalAmt, decimal: 2),
//                   'SGD',
//                   statStrStyle: defStatStyle.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         if (applyGst)
//           Padding(
//             padding: const EdgeInsets.only(top: 5),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 SizedBox(
//                   width: 210,
//                   child: Text(
//                     'GST ($gst%)',
//                     style: defStatStyle,
//                   ),
//                 ),
//                 horizontalSpaceSmall,
//                 getStatWithUnit(
//                   // getCommaNumberStr(subTotal * (gst / 100), decimal: 2),
//                   getCommaNumberStr(gstAmt, decimal: 2),
//                   'SGD',
//                   statStrStyle: defStatStyle.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         Padding(
//           padding: const EdgeInsets.only(top: 5),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.start,
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               SizedBox(
//                 width: 210,
//                 child: Text(
//                   'Total',
//                   style: defStatStyleLarge.copyWith(
//                     color: Theme.of(context)
//                         .colorScheme
//                         .onSurface
//                         .withOpacity(0.7),
//                   ),
//                 ),
//               ),
//               horizontalSpaceSmall,
//               getStatWithUnit(
//                 applyGst
//                     ? getCommaNumberStr(totalAmt, decimal: 2, isRoundUp: false)
//                     : getCommaNumberStr(subTotalAmt,
//                         decimal: 2, isRoundUp: false),
//                 'SGD',
//                 statStrStyle: defStatStyleLarge.copyWith(
//                   color:
//                       Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

Widget getPagTotal(
  BuildContext context,
  MdlPagUser? loggedInUser,
  MdlPagAppConfig? appConfig,
  String? strBillingRecId,
  String genType,
  PagBillingLcStatus billLcStatus,
  double? totalUsageCost,
  double gst,
  double? subTotalAmt,
  double? gstAmt,
  // double? totalAmt,
  double? principalAmt,
  double? cycleTotalAmt,
  double? payableAmt,
  String tenantType,
  List<Map<String, dynamic>>? lineItems,
  List<Map<String, dynamic>>? bciInfoList,
  Map<String, dynamic>? miniSoaInfo,
  String strCollectionStartDateTimestamp,
  String strCollectionEndDateTimestamp,
  Map<String, dynamic> interestInfo, {
  Map<String, dynamic>? gen3Bill,
  Function? onCheckInterestDetail,
  bool showInterestDetail = false,
  Widget? footer,
  double width = 750.0,
}) {
  final credits = BillCreditAdjustments.fromBill(gen3Bill ?? const {});
  double? billField(String field) =>
      double.tryParse(gen3Bill?[field]?.toString() ?? '');
  final grossCycleTotal =
      billField('billed_cycle_total_amount') ?? cycleTotalAmt;
  final netCycleTotal = grossCycleTotal == null
      ? null
      : credits.netOfCredits(grossCycleTotal);
  final signedPayable =
      billField('billed_payable_amount') ??
      (payableAmt == null ? null : credits.netOfCredits(payableAmt));
  final amountToPay = gen3Bill == null
      ? signedPayable
      : BillCreditAdjustments.amountToPay(signedPayable);
  final carryCredit = gen3Bill == null
      ? 0.0
      : BillCreditAdjustments.creditCarriedForward(signedPayable);

  bool applyGst = true;

  double contentWidth = 235;

  String lineItemSubjectToTaxSubjectToInterestLabel = ''; // line 1
  String strLineItemSubjectToTaxSubjectToInterestAmount = '';
  String lineItemNotSubjectToTaxSubjectToInterestLabel = ''; // line 2
  String strLineItemNotSubjectToTaxSubjectToInterestAmount = '';
  String lineItemIntestAdjLabel = ''; // line 3
  String strLineItemIntestAdjAmount = '';
  double grossNonTaxable =
      double.tryParse(
        interestInfo['total_interest_amount']?.toString() ?? '',
      ) ??
      0;
  if (lineItems != null && lineItems.isNotEmpty) {
    for (var lineItem in lineItems) {
      bool subjectToTax = lineItem['subjectToTax'];
      bool subjectToInterest = lineItem['subjectToInterest'];
      String label = lineItem['label'] ?? '';
      final amountObj = lineItem['amount'];
      double? amount;
      if (amountObj is String) {
        amount = double.tryParse(amountObj);
      } else if (amountObj is num) {
        amount = amountObj.toDouble();
      } else {
        throw Exception('Invalid amount type');
      }
      if (subjectToTax && subjectToInterest) {
        lineItemSubjectToTaxSubjectToInterestLabel += '$label\n';
        strLineItemSubjectToTaxSubjectToInterestAmount +=
            '${getCommaNumberStr(amount, decimal: 2)}\n';
      } else if (!subjectToTax && subjectToInterest) {
        grossNonTaxable += amount ?? 0.0;
        lineItemNotSubjectToTaxSubjectToInterestLabel += '$label\n';
        strLineItemNotSubjectToTaxSubjectToInterestAmount +=
            '${getCommaNumberStr(amount, decimal: 2)}\n';
      } else if (!subjectToTax && !subjectToInterest) {
        lineItemIntestAdjLabel += '$label\n';
        strLineItemIntestAdjAmount +=
            '${getCommaNumberStr(amount, decimal: 2)}\n';
      }
    }
  }

  return Container(
    width: width,
    // height: 80,
    padding: const EdgeInsets.symmetric(horizontal: 21),
    // constraints: const BoxConstraints(maxHeight: 130),
    decoration: BoxDecoration(
      border:
          Border.all(color: Theme.of(context).colorScheme.primary, width: 1),
      borderRadius: BorderRadius.circular(5.0),
    ),
    child: Column(
      children: [
        getMiniSoA(
          miniSoaInfo ?? {},
          strCollectionStartDateTimestamp,
          strCollectionEndDateTimestamp,
          context,
          contentWidth,
        ),
        const Divider(height: 13),
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: contentWidth,
              child: Text('Total Usage Cost', style: defStatStyle),
            ),
            horizontalSpaceSmall,
            getStatWithUnit(
                getCommaNumberStr(totalUsageCost, decimal: 2), 'SGD',
                statStrStyle: defStatStyle),
          ],
        ),
        getBciInfo(
          bciInfoList: bciInfoList,
          context: context,
          contentWidth: contentWidth,
        ),
        const Divider(height: 13),
        getLineItem(
          true,
          true,
          loggedInUser,
          appConfig,
          strBillingRecId,
          genType,
          billLcStatus,
          {
            'label': lineItemSubjectToTaxSubjectToInterestLabel.trim(),
            'amount': strLineItemSubjectToTaxSubjectToInterestAmount.trim(),
            'subjectToTax': true,
            'subjectToInterest': true,
          },
          context,
          contentWidth,
        ),
        if (applyGst)
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: contentWidth,
                child: Text(
                  'Sub Total',
                  style: defStatStyle,
                ),
              ),
              horizontalSpaceSmall,
              getStatWithUnit(
                getCommaNumberStr(subTotalAmt, decimal: 2),
                'SGD',
                statStrStyle: defStatStyle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(130),
                ),
              ),
            ],
          ),
        if (applyGst)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: contentWidth,
                  child: Text('GST ($gst%)', style: defStatStyle),
                ),
                horizontalSpaceSmall,
                getStatWithUnit(
                    // getCommaNumberStr(subTotal * (gst / 100), decimal: 2),
                    getCommaNumberStr(gstAmt, decimal: 2),
                    'SGD',
                    statStrStyle: defStatStyle),
              ],
            ),
          ),
        // Padding(
        //   padding: const EdgeInsets.only(top: 5),
        //   child: Row(
        //     mainAxisAlignment: MainAxisAlignment.start,
        //     crossAxisAlignment: CrossAxisAlignment.center,
        //     children: [
        //       SizedBox(
        //         width: contentWidth,
        //         child: Text('Current Total', style: defStatStyle),
        //       ),
        //       horizontalSpaceSmall,
        //       getStatWithUnit(
        //           applyGst
        //               ? getCommaNumberStr(totalAmt,
        //                   decimal: 2, isRoundUp: false)
        //               : getCommaNumberStr(subTotalAmt,
        //                   decimal: 2, isRoundUp: false),
        //           'SGD',
        //           statStrStyle: defStatStyle),
        //     ],
        //   ),
        // ),
        const Divider(height: 13),
        getLineItem(
          false,
          true,
          loggedInUser,
          appConfig,
          strBillingRecId,
          genType,
          billLcStatus,
          {
            'label': lineItemNotSubjectToTaxSubjectToInterestLabel.trim(),
            'amount': strLineItemNotSubjectToTaxSubjectToInterestAmount.trim(),
            'subjectToTax': false,
            'subjectToInterest': true,
          },
          context,
          contentWidth,
        ),
        if (payableAmt != null)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: contentWidth,
                  child: Text(
                    'Principal Amount',
                    style: defStatStyle.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withAlpha(210),
                    ),
                  ),
                ),
                horizontalSpaceSmall,
                getStatWithUnit(
                  getCommaNumberStr(principalAmt, decimal: 2, isRoundUp: false),
                  'SGD',
                  statStrStyle: defStatStyle.copyWith(
                    color:
                        Theme.of(context).colorScheme.onSurface.withAlpha(210),
                  ),
                ),
              ],
            ),
          ),
        const Divider(height: 13),
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            getInterestInfo(
              interestInfo,
              {
                'label': lineItemIntestAdjLabel.trim(),
                'amount': strLineItemIntestAdjAmount.trim(),
                'subjectToTax': false,
                'subjectToInterest': false,
              },
              context,
              showInterestDetail,
              contentWidth,
              onCheckInterestDetail,
            )
          ],
        ),
        for (final credit in credits.lines)
          _getBillAmountRow(credit.label, -credit.amount, contentWidth),
        if (gen3Bill != null &&
            (credits.hasAdjustments || grossNonTaxable.abs() > 0.0001))
          _getBillAmountRow(
            'Sub-Total (Non-Taxable)',
            credits.netOfCredits(grossNonTaxable),
            contentWidth,
          ),
        const Divider(height: 13),
        if (netCycleTotal != null)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: contentWidth,
                  child: Text(
                    gen3Bill == null ? 'Cycle Total' : 'Total Current Charge',
                    style: defStatStyle,
                  ),
                ),
                horizontalSpaceSmall,
                getStatWithUnit(
                  getCommaNumberStr(
                    netCycleTotal,
                    decimal: 2,
                    isRoundUp: false,
                  ),
                  'SGD',
                  statStrStyle: defStatStyle,
                ),
              ],
            ),
          ),
        const Divider(height: 13),
        if (amountToPay != null)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: contentWidth,
                  child: Text(
                    'Total Payable',
                    style: defStatStyleLarge.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withAlpha(210),
                    ),
                  ),
                ),
                horizontalSpaceSmall,
                getStatWithUnit(
                  getCommaNumberStr(amountToPay, decimal: 2, isRoundUp: false),
                  'SGD',
                  statStrStyle: defStatStyleLarge.copyWith(
                    color:
                        Theme.of(context).colorScheme.onSurface.withAlpha(210),
                  ),
                ),
              ],
            ),
          ),
        if (carryCredit > 0)
          _getBillAmountRow(
            'Credit Carried Forward',
            carryCredit,
            contentWidth,
          ),
        if (footer != null) ...[
          const Divider(height: 24),
          footer,
        ],
      ],
    ),
  );
}

Widget _getBillAmountRow(String label, double amount, double contentWidth) =>
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: contentWidth,
          child: Text(label, style: defStatStyle),
        ),
        horizontalSpaceSmall,
        getStatWithUnit(
          getCommaNumberStr(amount, decimal: 2),
          'SGD',
          statStrStyle: defStatStyle,
        ),
      ],
    );

Widget getLineItem(
    bool showSubjectToTax,
    bool showSubjectToInterest,
    MdlPagUser? loggedInUser,
    MdlPagAppConfig? appConfig,
    String? strBillingRecId,
    String genType,
    PagBillingLcStatus billLcStatus,
    Map<String, dynamic> lineItem,
    BuildContext context,
    double width) {
  if (lineItem.isEmpty) {
    return Container();
  }
  bool subjectToTax = lineItem['subjectToTax'] as bool;
  String itemKeyName = '';
  if (showSubjectToTax && showSubjectToInterest) {
    itemKeyName = 'line_item_label_1';
    if (!subjectToTax) {
      return Container();
    }
  } else if (!showSubjectToTax && showSubjectToInterest) {
    itemKeyName = 'line_item_label_2';
    if (subjectToTax) {
      return Container();
    }
  } else {
    itemKeyName = 'line_item_label_3';
    if (subjectToTax) {
      return Container();
    }
  }

  String label = lineItem['label'] ?? '';
  String valueStr = lineItem['amount'] ?? '';
  double? valueVal = double.tryParse(valueStr) ?? 0;
  return valueVal.abs() < 0.00001
      ? Container()
      : Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: width,
              child: genType != 'generated' ||
                      billLcStatus != PagBillingLcStatus.generated
                  ? Text(label, style: defStatStyle)
                  : WgtBillLineItemLabel(
                      loggedInUser: loggedInUser!,
                      appConfig: appConfig!,
                      strBillingRecId: strBillingRecId ?? '',
                      itemKeyName: itemKeyName,
                      lineItem: lineItem,
                      width: 250,
                      isEditableByAcl: false,
                    ),
            ),
            horizontalSpaceSmall,
            getStatWithUnit(
                getCommaNumberStr(valueVal, decimal: 2, isRoundUp: false),
                'SGD',
                statStrStyle: defStatStyle),
          ],
        );
}

Widget getBciInfo({
  required List<Map<String, dynamic>>? bciInfoList,
  required BuildContext context,
  required double contentWidth,
}) {
  if (bciInfoList == null || bciInfoList.isEmpty) {
    return Container();
  }
  List<Widget> bciWidgets = [];
  for (var bciInfo in bciInfoList) {
    String bciEffFromTimestamp = bciInfo['effective_from_timestamp'] ?? '-';
    String bciEffToTimestamp = bciInfo['effective_to_timestamp'] ?? '-';
    String tenantBciEffFromDateStr =
        bciInfo['tenant_bci_effective_from_timestamp'] ?? '-';
    String tenantBciEffToDateStr =
        bciInfo['tenant_bci_effective_to_timestamp'] ?? '-';
    String bciEffFromDate = bciEffFromTimestamp == '-'
        ? bciEffFromTimestamp
        : bciEffFromTimestamp.substring(0, 10);
    String bciEffToDate = bciEffToTimestamp == '-'
        ? bciEffToTimestamp
        : bciEffToTimestamp.substring(0, 10);
    String tenantBciEffFromDate = tenantBciEffFromDateStr == '-'
        ? tenantBciEffFromDateStr
        : tenantBciEffFromDateStr.substring(0, 10);
    String tenantBciEffToDate = tenantBciEffToDateStr == '-'
        ? tenantBciEffToDateStr
        : tenantBciEffToDateStr.substring(0, 10);
    String bciEffRangeStr = 'BCI Eff. Date: $bciEffFromDate to $bciEffToDate\n'
        'Tenant BCI Eff. Date: $tenantBciEffFromDate to $tenantBciEffToDate';

    String bciLabel = bciInfo['billing_cost_item_label'] ?? '';
    // String bciAmtStr = bciInfo['billing_cost_item_amount'] ?? '';
    dynamic bciAmtObj = bciInfo['billing_cost_item_amount'];
    double? bciAmt;
    if (bciAmtObj is String) {
      bciAmt = double.tryParse(bciAmtObj);
    } else if (bciAmtObj is double) {
      bciAmt = bciAmtObj;
    } else {
      bciAmt = 0.0;
    }
    if (bciAmt != null && bciAmt.abs() > 0.00001) {
      bciWidgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: contentWidth,
                child: Tooltip(
                    message: bciEffRangeStr,
                    waitDuration: const Duration(milliseconds: 500),
                    child: Text(bciLabel, style: defStatStyle)),
              ),
              horizontalSpaceSmall,
              getStatWithUnit(
                  getCommaNumberStr(bciAmt, decimal: 2, isRoundUp: false),
                  'SGD',
                  statStrStyle: defStatStyle),
            ],
          ),
        ),
      );
    }
  }

  return Column(
    children: [const Divider(height: 13), ...bciWidgets],
  );
}

Widget getMiniSoA(
    Map<String, dynamic> miniSoaInfo,
    String strCollectionStartDateTimestamp,
    String strCollectionEndDateTimestamp,
    BuildContext context,
    double contentWidth) {
  if (miniSoaInfo.isEmpty) {
    return Container();
  }
  // get last item to get the balance brought forward
  dynamic balBf = miniSoaInfo['opening_balance'];
  if (balBf is String) {
    balBf = double.tryParse(balBf) ?? 0.0;
  } else if (balBf is num) {
    balBf = balBf.toDouble();
  } else {
    balBf = 0.0;
  }
  if (balBf.abs() < 0.00001) {
  } else {
    balBf = -1 * balBf;
  }

  List<Map<String, dynamic>> paymentList = [];
  for (var paymentInfo in miniSoaInfo['payment_list'] ?? []) {
    // String? creditRemark = item['credit_remark'];
    // if ('initial_balance' == (creditRemark ?? '').toString().toLowerCase()) {
    //   continue;
    // }
    String? itemType = paymentInfo['entry_type'];

    // Opening balance and non-cash adjustments are not receipts.
    final paymentType = paymentSoaTypeFor(paymentInfo);
    if (paymentType == PaymentSoaType.initialBalance ||
        paymentType == PaymentSoaType.creditAdjustment) {
      continue;
    }
    if (itemType != null && itemType == 'payment') {
      dynamic creditAmount = paymentInfo['credit_amount'];
      if (creditAmount is String) {
        creditAmount = double.tryParse(creditAmount) ?? 0.0;
      } else if (creditAmount is num) {
        creditAmount = creditAmount.toDouble();
      } else {
        creditAmount = 0.0;
      }
      String dateStr = paymentInfo['entry_timestamp'];
      if (dateStr.isNotEmpty) {
        //get date only
        dateStr = dateStr.substring(0, 10);
      }
      paymentList.add({
        ...paymentInfo,
        'amount': creditAmount,
        'payment_date': dateStr,
      });
    }
  }

  dynamic balCf = miniSoaInfo['closing_balance'];
  if (balCf is String) {
    balCf = double.tryParse(balCf) ?? 0.0;
  } else if (balCf is num) {
    balCf = balCf.toDouble();
  } else {
    balCf = 0.0;
  }
  if (balCf.abs() < 0.00001) {
  } else {
    balCf = -1 * balCf;
  }

  assert(strCollectionStartDateTimestamp.isNotEmpty);
  assert(strCollectionEndDateTimestamp.isNotEmpty);

  return Column(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: contentWidth,
              child: Text(
                'Bal. B/F',
                style: defStatStyle,
              ),
            ),
            horizontalSpaceSmall,
            getStatWithUnit(
              getCommaNumberStr(balBf, decimal: 2),
              'SGD',
              statStrStyle: defStatStyle.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(130),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: contentWidth,
              child: Text(
                'Collection Date Start:',
                style: defStatStyle,
              ),
            ),
            horizontalSpaceSmall,
            Text(
              strCollectionStartDateTimestamp.substring(0, 10),
              style: defStatStyle,
            ),
          ],
        ),
      ),
      for (var pay in paymentList)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: contentWidth,
                child: Text(
                  'Payment (${pay['payment_date'] ?? ''})',
                  style: defStatStyle,
                ),
              ),
              horizontalSpaceSmall,
              getStatWithUnit(
                getCommaNumberStr(-(pay['amount'] ?? 0.0), decimal: 2),
                'SGD',
                statStrStyle: defStatStyle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(210),
                ),
              ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: contentWidth,
              child: Text('Collection Date To:', style: defStatStyle),
            ),
            horizontalSpaceSmall,
            Text(
              strCollectionEndDateTimestamp.substring(0, 10),
              style: defStatStyle,
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: contentWidth,
              child: Text(
                'Bal. C/F',
                style: defStatStyle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(210),
                ),
              ),
            ),
            horizontalSpaceSmall,
            getStatWithUnit(
              getCommaNumberStr(balCf, decimal: 2),
              'SGD',
              statStrStyle: defStatStyle.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(210),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget getPagAutoUsageExcludedInfo(BuildContext context, {double width = 750}) {
  return Container(
    width: width,
    padding: const EdgeInsets.symmetric(horizontal: 3),
    constraints: const BoxConstraints(
      maxHeight: 55,
    ),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey.shade600, width: 1),
      borderRadius: BorderRadius.circular(5.0),
    ),
    child: Center(
      child: Text(
        'Auto Usage Excluded',
        style: TextStyle(
          fontSize: 18,
          color: Theme.of(context).hintColor.withAlpha(128),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}
