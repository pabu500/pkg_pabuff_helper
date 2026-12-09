import 'comm_fin_ops.dart' show paymentHoldRequest;
import 'package:buff_helper/pag_helper/comm/pag_be_api_base.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/mdl_svc_query.dart';
import 'package:buff_helper/pkg_buff_helper.dart';

import 'package:http/http.dart' as http;
import 'dart:convert';

import '../model/mdl_pag_app_config.dart';

// Period-aware assignment history is currently available for CW P2 only.
const manualMeterBillingProject = 'cw_p2';

String getManualMeterBillingError(Object error, {required String fallback}) {
  // The signed billing wrapper surfaces an API error as a plain Exception.
  // Preserve actionable messages even when the service omits terminal punctuation.
  final message = error.toString();
  final displayError = message.startsWith('Exception: ') && !message.endsWith('.')
      ? '$message.'
      : error;
  return getErrorText(displayError, defaultErrorText: fallback);
}

Future<dynamic> getUsageFactor2(MdlPagAppConfig appConfig,
    Map<String, String> queryMap, MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptGetUsageFactor;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  final response = await http.post(
    Uri.parse(PagUrlController(null, appConfig)
        .getUrl(PagSvcType.oresvc2, svcClaim.endpoint!)),
    headers: <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $svcToken',
    },
    body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
  );

  if (response.statusCode == 200) {
    final responseBody = jsonDecode(response.body);

    if (responseBody['info'] != null) {
      throw Exception(responseBody['info']);
    }
    if (responseBody['error'] != null) {
      throw Exception(responseBody['error']);
    }
    return {'usage_factor_list': responseBody['usage_factor_list']};
  } else if (response.statusCode == 403) {
    throw Exception("You are not authorized to perform this operation");
  } else {
    throw Exception(jsonDecode(response.body)['error']);
  }
}

Future<dynamic> getBill2(MdlPagAppConfig appConfig,
    Map<String, String> queryMap, MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptGetBill;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  final response = await http.post(
    Uri.parse(PagUrlController(null, appConfig)
        .getUrl(PagSvcType.oresvc2, PagUrlBase.eptGetBill)),
    headers: <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $svcToken',
    },
    body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
  );

  if (response.statusCode == 200) {
    // If the server did return a 200 OK response, parse the JSON.
    final responseBody = jsonDecode(response.body);

    if (responseBody['info'] != null) {
      throw Exception(responseBody['info']);
    }
    if (responseBody['error'] != null) {
      throw Exception(responseBody['error']);
    }
    return {'result': responseBody['result']};
  } else if (response.statusCode == 403) {
    throw Exception("You are not authorized to perform this operation");
  } else {
    throw Exception(jsonDecode(response.body)['error']);
  }
}

Future<dynamic> genPagBill2(MdlPagAppConfig appConfig,
    Map<String, dynamic> queryMap, MdlPagSvcClaim svcClaim, {
    String? loginToken, http.Client? client,
}) => paymentHoldRequest(appConfig, queryMap, svcClaim, PagUrlBase.eptGenBill,
    requireLogin: queryMap['bypass_payment_hold'] == true ||
        queryMap.containsKey('manual_meter_usage'),
    failureMessage: 'Unable to generate bill. Please try again.',
    loginToken: loginToken, client: client);

Future<List<Map<String, dynamic>>> getManualMeterIntervals(
  MdlPagAppConfig appConfig,
  Map<String, dynamic> queryMap,
  MdlPagSvcClaim svcClaim, {
  String? loginToken,
  http.Client? client,
}) async {
  final result = await paymentHoldRequest(
    appConfig,
    queryMap,
    svcClaim,
    PagUrlBase.eptGetManualMeterIntervals,
    requireLogin: true,
    failureMessage: 'Unable to get tenant meters. Please try again.',
    loginToken: loginToken,
    client: client,
  );
  if (result is! List || result.any((interval) => interval is! Map)) {
    throw const FormatException('Invalid tenant meter interval response');
  }
  return [for (final interval in result) Map<String, dynamic>.from(interval)];
}

Future<dynamic> checkPagTpInfo2(MdlPagAppConfig appConfig,
    Map<String, String> queryMap, MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptCheckTpRateInfo;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  final response = await http.post(
    Uri.parse(PagUrlController(null, appConfig)
        .getUrl(PagSvcType.oresvc2, PagUrlBase.eptCheckTpRateInfo)),
    headers: <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $svcToken',
    },
    body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
  );

  if (response.statusCode == 200) {
    // If the server did return a 200 OK response, parse the JSON.
    final responseBody = jsonDecode(response.body);

    if (responseBody['info'] != null) {
      throw ItemNotFoundException('error');
    }
    if (responseBody['error'] != null) {
      throw Exception(responseBody['error']);
    }
    return {
      'result': responseBody['tariff_package_rate'],
    };
  } else if (response.statusCode == 403) {
    throw Exception("You are not authorized to perform this operation");
  } else {
    throw Exception(jsonDecode(response.body)['error']);
  }
}

Future<dynamic> doGetReleaseCandidate2(MdlPagAppConfig appConfig,
    Map<String, dynamic> reqMap, MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptGetReleaseCandidate;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  // List<Map<String, dynamic>> meterList = [];
  // for (var item in reqMap['meter_group_info']) {
  //   meterList.add(item);
  // }

  try {
    final response = await http.post(
      Uri.parse(PagUrlController(null, appConfig)
          .getUrl(PagSvcType.oresvc2, PagUrlBase.eptGetReleaseCandidate)),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $svcToken',
      },
      body: jsonEncode(MdlPagSvcQuery(svcClaim, reqMap).toJson()),
    );

    if (response.statusCode == 200) {
      final responseBody = jsonDecode(response.body);
      if (responseBody['info'] != null) {
        // throw ItemNotFoundException('No tenants found');
        throw ItemNotFoundException('No items found');
      }
      final resultMap = responseBody['result'];
      final itemInfoListJson = resultMap['item_info_list'];
      List<Map<String, dynamic>> itemInfoList = [];
      for (var item in itemInfoListJson) {
        itemInfoList.add(item);
      }
      return {
        // 'item_group_id': resultMap['item_group_id'],
        'item_info_list': itemInfoList
      };
    } else {
      throw Exception('Failed to get release candidate');
    }
  } catch (err) {
    rethrow;
  }
}

Future<dynamic> doBatchOpBill2(MdlPagAppConfig appConfig,
    Map<String, dynamic> reqMap, MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptBatchOpBill;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  // List<Map<String, dynamic>> meterList = [];
  // for (var item in reqMap['meter_group_info']) {
  //   meterList.add(item);
  // }

  try {
    final response = await http.post(
      Uri.parse(PagUrlController(null, appConfig)
          .getUrl(PagSvcType.oresvc2, PagUrlBase.eptBatchOpBill)),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $svcToken',
      },
      body: jsonEncode(MdlPagSvcQuery(svcClaim, reqMap).toJson()),
    );

    if (response.statusCode == 200) {
      final responseBody = jsonDecode(response.body);
      if (responseBody['info'] != null) {
        throw ItemNotFoundException('No items found');
      }
      final resultMap = responseBody['result'];
      final itemInfoListJson = responseBody['item_info_list'];
      List<Map<String, dynamic>> itemInfoList = [];
      for (var item in itemInfoListJson) {
        itemInfoList.add(item);
      }
      return {
        // 'item_group_id': resultMap['item_group_id'],
        'result': resultMap,
        'item_info_list': itemInfoList
      };
    } else {
      throw Exception('Failed to release bills');
    }
  } catch (err) {
    rethrow;
  }
}

Future<dynamic> doBlast2(MdlPagAppConfig appConfig, Map<String, dynamic> reqMap,
    MdlPagSvcClaim svcClaim) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptBlastBillingNotification;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  // List<Map<String, dynamic>> meterList = [];
  // for (var item in reqMap['meter_group_info']) {
  //   meterList.add(item);
  // }

  try {
    final response = await http.post(
      Uri.parse(PagUrlController(null, appConfig)
          .getUrl(PagSvcType.oresvc2, svcClaim.endpoint!)),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $svcToken',
      },
      body: jsonEncode(MdlPagSvcQuery(svcClaim, reqMap).toJson()),
    );

    if (response.statusCode == 200) {
      final responseBody = jsonDecode(response.body);
      if (responseBody['error'] != null) {
        throw Exception(responseBody['error']);
      }

      return responseBody;
    } else {
      throw Exception('Failed to release bills');
    }
  } catch (err) {
    rethrow;
  }
}
