import 'comm_tenant_auth.dart';

import 'dart:convert';
import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/mdl_svc_query.dart';
import 'package:buff_helper/up_helper/up_helper.dart';
import 'package:buff_helper/util/date_time_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:buff_helper/pag_helper/comm/pag_be_api_base.dart';

String _batchOpErrorMessage(dynamic error, String fallback) {
  final message = error is Map ? error['message'] : error;
  return message is String && message.trim().isNotEmpty ? message : fallback;
}

Exception _batchOpHttpError(http.Response response) {
  dynamic body;
  try {
    body = jsonDecode(response.body);
  } on FormatException {
    // Gateways may return an empty body or HTML.
  }
  final fallback = response.statusCode == 401
      ? 'Please sign in again'
      : 'HTTP ${response.statusCode}';
  final error = body is Map ? body['error'] : null;
  return Exception('m:${_batchOpErrorMessage(error, fallback)}');
}

Future<dynamic> doPagCheckOpList(
  MdlPagAppConfig appConfig,
  MdlPagUser? loggedInUser,
  MdlPagSvcClaim svcClaim,
  Map<String, dynamic> queryMap,
) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptCheckOpList;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  final response = await http.post(
    Uri.parse(
      PagUrlController(
        loggedInUser,
        appConfig,
      ).getUrl(PagSvcType.oresvc2, svcClaim.endpoint!),
    ),
    headers: <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $svcToken',
    },
    body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
  );

  if (response.statusCode == 200) {
    // If the server did return a 200 OK response, parse the JSON.
    final responseBody = jsonDecode(response.body);
    if (responseBody['error'] != null) {
      throw Exception(
        'm:${_batchOpErrorMessage(responseBody['error'], 'Operation failed')}',
      );
    }
    final data = responseBody['data'];
    if (data == null) {
      throw Exception('Failed to get response data');
    }
    final result = data['result'];
    if (result == null) {
      throw Exception("No result found in the response");
    }
    String? resultKey = data['result_key'];
    if (resultKey == null && resultKey!.isEmpty) {
      throw Exception("Error: $resultKey");
    }
    final respListChecked = result[resultKey];
    if (respListChecked == null) {
      throw Exception("No data found in the response");
    }

    List<Map<String, dynamic>> listChecked = [];
    List<String> headers = respListChecked.first.keys.toList();
    for (var item in respListChecked) {
      if (item['error'] == null) {
        // set after refresh, not here
        // item['prev_status'] = item['status'];
        if (item['checked'] == true) {
          item['status'] = 'ready for op';
          item['status_color'] = Colors.green;
        } else {
          item['status'] = 'not selected';
        }
      } else {
        Map<String, dynamic> error = item['error'];
        var errorKey = error.keys.first;
        if (!headers.contains(errorKey)) {
          //replace the error map's key to 'status'
          error = {'status': error['message'] ?? error[errorKey]};
          item['error'] = error;
        }
        dev.log(item['status']);

        if (item['status'].contains('csv check error')) {
        } else {
          item['prev_status'] = item['status'];
          item['status'] = 'db check error';
        }
      }
      listChecked.add(item);
    }
    return listChecked;
  } else if (response.statusCode == 403) {
    throw Exception('m:You are not authorized to perform this operation');
  } else {
    throw _batchOpHttpError(response);
  }
}

Future<dynamic> doBatchOp(
  MdlPagAppConfig appConfig,
  Map<String, dynamic> queryMap,
  MdlPagSvcClaim svcClaim, {
  MdlPagUser? user,
}) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptDoBatchOp;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  Future<http.Response> send(Map<String, String> headers) => http.post(
    Uri.parse(
      PagUrlController(
        null,
        appConfig,
      ).getUrl(PagSvcType.oresvc2, svcClaim.endpoint!),
    ),
    headers: headers,
    body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
  );
  final tenantOp = queryMap['scope']?['project_name'] == 'sp_pdm' ||
      queryMap['op_name'].toString().contains('Tenant') ||
      queryMap['op_name'].toString().contains('MeterGroup');
  final response = tenantOp
      ? await sendTenantOperation(svcClaim, user, send)
      : await send({
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $svcToken',
        });

  if (response.statusCode == 200) {
    final responseBody = jsonDecode(response.body);
    final error = responseBody['error'];
    if (error != null) {
      throw Exception('m:${_batchOpErrorMessage(error, 'Operation failed')}');
    }
    final data = responseBody['data'];
    if (data == null) {
      throw Exception('Failed to get response data');
    }
    final result = data['result'];
    if (result == null) {
      throw Exception("No result found in the response");
    }
    String? resultKey = data['result_key'];
    if (resultKey == null && resultKey!.isEmpty) {
      throw Exception("Error: $resultKey");
    }
    if (result[resultKey] == null) {
      throw Exception("No data found in the response");
    }
    return result[resultKey];
  } else if (response.statusCode == 403) {
    throw Exception('m:You are not authorized to perform this operation');
  } else {
    throw _batchOpHttpError(response);
  }
}

Future<dynamic> doOpSingleKeyValUpdate(
  MdlPagAppConfig appConfig,
  MdlPagUser? loggedInUser,
  ItemType itemType,
  ItemIdType? itemIdType,
  String opName,
  String targetFields,
  List<Map<String, dynamic>> opList,
  DateTime? scheduledTime,
  String projectScope,
  MdlPagSvcClaim svcClaim,
) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptDoOpUpdateSingleKeyVal;

  String svcToken = '';
  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }

  String timeStr = '';
  if (scheduledTime != null) {
    timeStr = getDateTimeStrFromDateTime(scheduledTime);
  }
  try {
    final response = await http.post(
      Uri.parse(
        PagUrlController(
          loggedInUser,
          appConfig,
        ).getUrl(PagSvcType.oresvc2, svcClaim.endpoint!),
      ),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $svcToken',
      },
      body: jsonEncode(
        MdlPagSvcQuery(svcClaim, <String, dynamic>{
          'op_name': opName,
          'item_type': itemType.name,
          'item_id_type': itemIdType != null ? itemIdType.name : '',
          'key_name': targetFields,
          'op_list': opList,
          'scheduled_time': timeStr,
          'project_scope': projectScope,
        }).toJson(),
      ),
    );

    if (response.statusCode == 200) {
      // If the server did return a 200 OK response, parse the JSON.
      final responseBody = jsonDecode(response.body);
      final error = responseBody['error'];
      if (error != null) {
        throw Exception(error);
      }
      dynamic resultList = responseBody['list_op_result'];
      List<Map<String, dynamic>> listOped = [];
      for (Map<String, dynamic> item in resultList) {
        Map<String, dynamic> listItem = item;
        if (item['error'] != null) {
          listItem['error'] = item['error'];
        }
        listOped.add(listItem);
      }
      return listOped;
    } else if (response.statusCode == 403) {
      throw Exception("You are not authorized to perform this operation");
    } else {
      throw Exception(jsonDecode(response.body)['error']);
    }
  } catch (err) {
    throw Exception(err);
  }
}

Future<dynamic> doPagOpMultiKeyValUpdate(
  MdlPagAppConfig appConfig,
  MdlPagUser? loggedInUser,
  Map<String, dynamic> queryMap,
  MdlPagSvcClaim svcClaim,
) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = PagUrlBase.eptDoOpUpdateMultiKeyVal;

  // the server verifies the login token against the claimed user before any generic write

  // try {
  //   svcToken = await svcGate(svcClaim /*, queryByUser*/);
  // } catch (err) {
  //   throw Exception(err);
  // }
  try {
    final response = await sendTenantOperation(
      svcClaim,
      loggedInUser,
      (headers) => http.post(
        Uri.parse(
          PagUrlController(
            loggedInUser,
            appConfig,
          ).getUrl(PagSvcType.oresvc2, svcClaim.endpoint!),
        ),
        headers: headers,
        body: jsonEncode(MdlPagSvcQuery(svcClaim, queryMap).toJson()),
      ),
    );

    if (response.statusCode == 401) {
      throw _batchOpHttpError(response);
    }
    if (response.statusCode == 200) {
      // If the server did return a 200 OK response, parse the JSON.
      final responseBody = jsonDecode(response.body);
      final error = responseBody['error'];
      if (error != null) {
        throw Exception('m:${_batchOpErrorMessage(error, 'Operation failed')}');
      }
      // throw Exception('test error');
      final data = responseBody['data'];
      if (data == null) {
        throw Exception('Failed to get response data');
      }
      dynamic resultList = data['op_result_list'];
      List<Map<String, dynamic>> listOped = [];
      for (Map<String, dynamic> item in resultList) {
        Map<String, dynamic> listItem = item;
        if (item['error'] != null) {
          listItem['error'] = item['error'];
        }
        listOped.add(listItem);
      }
      return listOped;
    } else if (response.statusCode == 403) {
      throw Exception('m:You are not authorized to perform this operation');
    } else {
      throw _batchOpHttpError(response);
    }
  } catch (err) {
    throw Exception(err);
  }
}

Future<Map<String, dynamic>> updatePagBatchOpProgress(
  MdlPagAppConfig appConfig,
  MdlPagUser? loggedInUser,
  String opName,
) async {
  try {
    final response = await http.get(
      Uri.parse(
        "${PagUrlController(loggedInUser, appConfig).getUrl(PagSvcType.oresvc2, PagUrlBase.eptPollingBatchOpProgress)}?op=$opName",
      ),
    );

    if (response.statusCode == 200) {
      var responseBody = jsonDecode(response.body);

      var error = responseBody['error'];
      if (error != null) {
        throw Exception(error);
      }

      var result = responseBody['result'];
      if (result != null) {
        if (result['error'] != null) {
          throw Exception(result['error']);
        }

        if (result['updated_batch_list'] != null) {
          List<Map<String, dynamic>> updatedBatchList = [];
          for (var item in result['updated_batch_list']) {
            Map<String, dynamic> updatedBatchItem = item;
            if (item['error'] != null) {
              updatedBatchItem['error'] = item['error'];
            }
            if (item['progress_message'] != null) {
              updatedBatchItem['progress_message'] = item['progress_message'];
            } else {
              String status = item['status'];
              String prevStatus = item['prev_status'] ?? '';
              updatedBatchItem['status'] = status;
              updatedBatchItem['prev_status'] = prevStatus;
            }
            updatedBatchList.add(updatedBatchItem);
          }
          result['updated_batch_list'] = updatedBatchList;
        }
      }
      return result;
    } else if (response.statusCode == 403) {
      throw Exception("You are not authorized to perform this operation");
    } else {
      throw Exception(jsonDecode(response.body)['error']);
    }
  } catch (err) {
    rethrow;
  }
}
