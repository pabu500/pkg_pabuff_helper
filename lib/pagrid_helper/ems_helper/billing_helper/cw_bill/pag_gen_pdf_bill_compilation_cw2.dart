import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/pag_pdf_bill2.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../pag_helper/model/mdl_pag_project_profile.dart';
import '../bill_credit_adjustments.dart';
import '../billing_helper2.dart';

Future<Uint8List> generatePagInvoiceCompilation2(
  MdlPagUser loggedInUser,
  PdfPageFormat pageFormat,
  Map<String, dynamic> billInfo,
) async {
  MdlPagProjectProfile selectedProjectProfile =
      loggedInUser.selectedScope.projectProfile!;
  final String assetFolder = selectedProjectProfile.assetFolder!;

  final billInfoList = billInfo['bill_info_list'] as List<Map<String, dynamic>>;

  List<PagPdfBillCwP2Gen3> invoiceList = [];
  for (var billInfo in billInfoList) {
    String genType = billInfo['gen_type'] ?? '';
    if (genType == 'initial_balance') {
      continue;
    }

    final calcedBillInfoRl = prepCalcedBillInfoRl2(billInfo);

    final invoice = PagPdfBillCwP2Gen3(
      billingRecName: calcedBillInfoRl['billingRecName'] ?? '',
      billLabel: calcedBillInfoRl['billLabel'] ?? '',
      invoiceNumber: calcedBillInfoRl['invoiceNumber'] ?? '',
      customerName: calcedBillInfoRl['customerName'] ?? '',
      customerCompanyTradingName:
          calcedBillInfoRl['customerCompanyTradingName'] ?? '',
      tenantAccountNumber: calcedBillInfoRl['tenantAccountNumber'] ?? '',
      principalAddress: calcedBillInfoRl['principalAddress'] ?? '',
      premisesAddresses: calcedBillInfoRl['premisesAddresses'] ?? const [],
      tenantLcs: calcedBillInfoRl['tenantLcs'] ?? '',
      strDepositAmount: calcedBillInfoRl['strDepositAmount'] ?? '',
      paymentMethod: calcedBillInfoRl['paymentMethod'] ?? '',
      tenantBillingAddressLine1:
          calcedBillInfoRl['tenantBillingAddressLine1'] ?? '',
      tenantBillingAddressLine2:
          calcedBillInfoRl['tenantBillingAddressLine2'] ?? '',
      tenantBillingContactName:
          calcedBillInfoRl['tenantBillingContactName'] ?? '',
      tenantBillingAddressLine3:
          calcedBillInfoRl['tenantBillingAddressLine3'] ?? '',
      customerType: calcedBillInfoRl['customerType'] ?? '',
      gst: calcedBillInfoRl['gst'],
      paymentInfo: calcedBillInfoRl['paymentInfo'] ?? '',
      strBillTimeRange: calcedBillInfoRl['strBillTimeRange'],
      strDueDate: calcedBillInfoRl['strDueDate'] ?? '',
      strFrom: calcedBillInfoRl['strFrom'] ?? '',
      strTo: calcedBillInfoRl['strTo'] ?? '',
      strEffectiveTo: calcedBillInfoRl['strEffectiveTo'] ?? '',
      strBillDate: calcedBillInfoRl['strBillDate'] ?? '',
      totalUsageCost: calcedBillInfoRl['totalUsageCost'] ?? 0.0,
      subTotalAmount: calcedBillInfoRl['subTotalAmount'] ?? 0.0,
      gstAmount: calcedBillInfoRl['gstAmount'] ?? 0.0,
      totalAmount: calcedBillInfoRl['totalAmount'] ?? 0.0,
      interestInfo: calcedBillInfoRl['interestInfo'] ?? {},
      cycleTotalAmount: calcedBillInfoRl['cycleTotalAmount'] ?? 0.0,
      creditAdjustments:
          calcedBillInfoRl['creditAdjustments'] as BillCreditAdjustments? ??
          const BillCreditAdjustments(),
      payableAmount: calcedBillInfoRl['payableAmount'] ?? 0.0,
      typeRateE: calcedBillInfoRl['typeRateE'],
      typeRateW: calcedBillInfoRl['typeRateW'],
      typeRateB: calcedBillInfoRl['typeRateB'],
      typeRateN: calcedBillInfoRl['typeRateN'],
      typeRateG: calcedBillInfoRl['typeRateG'],
      typeRateSE1: calcedBillInfoRl['typeRateSE1'],
      typeUsageE: calcedBillInfoRl['typeUsageE'],
      typeUsageW: calcedBillInfoRl['typeUsageW'],
      typeUsageB: calcedBillInfoRl['typeUsageB'],
      typeUsageN: calcedBillInfoRl['typeUsageN'],
      typeUsageG: calcedBillInfoRl['typeUsageG'],
      typeUsageSE1: calcedBillInfoRl['typeUsageSE1'],
      typeCostE: calcedBillInfoRl['typeCostE'],
      typeCostW: calcedBillInfoRl['typeCostW'],
      typeCostB: calcedBillInfoRl['typeCostB'],
      typeCostN: calcedBillInfoRl['typeCostN'],
      typeCostG: calcedBillInfoRl['typeCostG'],
      typeCostSE1: calcedBillInfoRl['typeCostSE1'],
      trendingE: calcedBillInfoRl['trendingE'],
      trendingW: calcedBillInfoRl['trendingW'],
      trendingB: calcedBillInfoRl['trendingB'],
      trendingN: calcedBillInfoRl['trendingN'],
      trendingG: calcedBillInfoRl['trendingG'],
      trendingSE1: calcedBillInfoRl['trendingSE1'],
      lineItemLabel1: calcedBillInfoRl['lineItemLabel1'],
      lineItemValue1: calcedBillInfoRl['lineItemValue1'],
      lineItemLabel2: calcedBillInfoRl['lineItemLabel2'],
      lineItemValue2: calcedBillInfoRl['lineItemValue2'],
      lineItemLabel3: calcedBillInfoRl['lineItemLabel3'],
      lineItemValue3: calcedBillInfoRl['lineItemValue3'],
      billedBciInfoList: calcedBillInfoRl['billedBciInfoList'] ?? [],
      miniSoaInfo: calcedBillInfoRl['miniSoaInfo'] ?? {},
      assetFolder: assetFolder,
      landlordLogoPngBase64: calcedBillInfoRl['landlordLogoPngBase64'] as String?,
      tenantSingularUsageInfoList:
          calcedBillInfoRl['tenantSingularUsageInfoList'] ?? [],
      billedAmgrCompanyTradingName:
          calcedBillInfoRl['billedAmgrCompanyTradingName'] ?? '',
      billedAmgrCompanyRegNumber:
          calcedBillInfoRl['billedAmgrCompanyRegNumber'] ?? '',
      billedAmgrGstRegNumber: calcedBillInfoRl['billedAmgrGstRegNumber'] ?? '',
      amgrAddressLine1: calcedBillInfoRl['amgrAddressLine1'] ?? '',
      amgrAddressLine2: calcedBillInfoRl['amgrAddressLine2'] ?? '',
      amgrAddressLine3: calcedBillInfoRl['amgrAddressLine3'] ?? '',
      amgrBankAccountName: calcedBillInfoRl['amgrBankAccountName'] ?? '',
      amgrBankAccountNumber: calcedBillInfoRl['amgrBankAccountNumber'] ?? '',
      amgrBankLabel: calcedBillInfoRl['amgrBankLabel'] ?? '',
      amgrBankCode: calcedBillInfoRl['amgrBankCode'] ?? '',
      amgrBankBranchCode: calcedBillInfoRl['amgrBankBranchCode'] ?? '',
      amgrBankSwiftCode: calcedBillInfoRl['amgrBankSwiftCode'] ?? '',
      amgrBankPayNow: calcedBillInfoRl['amgrBankPayNow'] ?? '',
      strCollectionStartDate: calcedBillInfoRl['strCollectionStartDate'] ?? '',
      strCollectionEndDate: calcedBillInfoRl['strCollectionEndDate'] ?? '',
      tax: .15,
      baseColor: PdfColors.teal,
      accentColor: PdfColors.blueGrey900,
    );

    invoiceList.add(invoice);
  }

  return await buildPdf(pageFormat, assetFolder, invoiceList);
}

Future<Uint8List> buildPdf(PdfPageFormat pageFormat, String assetFolder,
    List<PagPdfBillCwP2Gen3> invoiceList) async {
  final pdf = pw.Document();

  final logo = pw.MemoryImage(
    (await rootBundle.load('$assetFolder/transparent_32x32.png'))
        .buffer
        .asUint8List(),
  );

  for (var invoice in invoiceList) {
    pdf.addPage(await invoice.getPage1(logo: logo));
    pdf.addPage(await invoice.getPage2(logo: logo));
  }
  return await pdf.save();
}
