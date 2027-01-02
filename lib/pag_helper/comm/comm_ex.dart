import 'comm_tenant_auth.dart';
import '../model/mdl_pag_user.dart';

import 'dart:convert';
import 'dart:io';

import 'package:buff_helper/pag_helper/comm/comm_helper.dart';
import 'package:buff_helper/pag_helper/comm/pag_be_api_base.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_svc_query.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../util/util.dart';

class JobSubmissionCooldown implements Exception {
  final int seconds;

  const JobSubmissionCooldown(this.seconds);

  factory JobSubmissionCooldown.fromResponse(http.Response response) {
    // Browsers may hide Retry-After on cross-origin responses. Support
    // both the seconds message and older servers that report milliseconds.
    for (final header in response.headers.entries) {
      if (header.key.toLowerCase() != 'retry-after') continue;
      final retryAfter = int.tryParse(header.value);
      if (retryAfter != null && retryAfter > 0) {
        return JobSubmissionCooldown(retryAfter);
      }
    }
    final match = RegExp(r'Please wait (\d+) (milliseconds?|seconds?)\b')
        .firstMatch(response.body);
    final value = int.tryParse(match?.group(1) ?? '');
    if (value == null || value <= 0) return const JobSubmissionCooldown(60);
    final millis = match!.group(2)!.startsWith('milli');
    return JobSubmissionCooldown(millis ? (value / 1000).ceil() : value);
  }
}

class PagServiceUnavailable implements Exception {
  @override
  String toString() =>
      'Cannot connect to the account service. Please try again once it is available.';
}

class PagRequestRejected implements Exception {
  PagRequestRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

const int successCode = 200;
const int successCodeCreate = 201;

Future<dynamic> ex({
  required String endpoint,
  required String crudType,
  required String opStr,
  required MdlPagAppConfig appConfig,
  required Map<String, dynamic> queryMap,
  required MdlPagSvcClaim svcClaim,
  MdlPagUser? user,
  bool authenticated = false,
  bool structuredErrors = false,
}) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = endpoint;

  final pdmWrite = queryMap['scope']?['project_name'] == 'sp_pdm' &&
      const {PagUrlBase.eptDeleteScope, PagUrlBase.eptUpdateItemLcStatus,
        PagUrlBase.eptAmCommsUpdateDeviceLinkage, PagUrlBase.eptDeleteItem}.contains(endpoint);
  final tenantWrite = pdmWrite ||
      (endpoint == PagUrlBase.eptDeleteItem &&
          queryMap['item_kind'] == 'tenant') ||
      const {
        '/ems/tenant/edit_dates',
        '/ems/tenant/batch_first_readings',
        '/ems/tenant/save_tenant_onb_info',
        PagUrlBase.eptChangeMeterInfo,
        PagUrlBase.eptChangeMeters,
        '/ems/meter_group/update_ems_meter_group_meter_list',
        '/key_val_update/do_op_key_val_update',
      }.contains(endpoint);
  String svcToken = '';
  if (authenticated && !tenantWrite) {
    const storage = FlutterSecureStorage();
    svcToken = await storage.read(key: 'pag_user_token') ?? '';
    if (svcToken.isEmpty) throw Exception('Please sign in again');
  }
  // try {
  //   svcToken = await aclGate(appConfig, svcClaim, queryMap);
  // } catch (err) {
  //   throw Exception(err);
  // }

  final portalType = appConfig.portalType;
  queryMap['query_check_portal_type'] = portalType.name;

  try {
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

    final response = tenantWrite
        ? await sendTenantOperation(svcClaim, user, send)
        : await send({
            'Content-Type': 'application/json; charset=UTF-8',
            'Authorization': 'Bearer $svcToken',
          });

    if (endpoint == PagUrlBase.eptPostJob2 && response.statusCode == 429) {
      throw JobSubmissionCooldown.fromResponse(response);
    }

    int scode = successCode;
    if (crudType == 'create') {
      scode = successCodeCreate;
    }
    if (response.statusCode != scode) {
      if (response.statusCode == 403) {
        throw Exception("You are not authorized to perform this operation");
      }
      // throw Exception('Failed to $opStr');
    }

    if (authenticated || structuredErrors) {
      final body = jsonDecode(response.body);
      if (body is Map && body['error'] != null) {
        throw PagRequestRejected(body['error']['message'].toString());
      }
    }
    return getResultFromResp(
      response.body,
      defualtErrorMsg: 'Failed to get response data for $opStr',
    );
  } catch (e) {
    if (e is PagRequestRejected || e is JobSubmissionCooldown) rethrow;
    if ((authenticated || structuredErrors) && e is http.ClientException) {
      throw PagServiceUnavailable();
    }
    throw Exception('q:Failed to $opStr: $e');
  }
}

Future<dynamic> ex2({
  required String endpoint,
  required String crudType,
  required String opStr,
  required MdlPagAppConfig appConfig,
  required Map<String, dynamic> queryMap,
  required MdlPagSvcClaim2 svcClaim,
  MdlPagUser? loggedInUser,
}) async {
  svcClaim.svcName = PagSvcType.oresvc2.name;
  svcClaim.endpoint = endpoint;

  String svcToken = '';
  if (endpoint == PagUrlBase.eptGetItemList2 ||
      endpoint == PagUrlBase.eptGetLandlordLogo ||
      endpoint == PagUrlBase.eptGetAmgrLogo) {
    final legacyClaim = MdlPagSvcClaim(username: svcClaim.username, userId: svcClaim.userId, roleId: svcClaim.roleId);
    final headers = await tenantOperationHeaders(legacyClaim, user: loggedInUser);
    svcToken = headers['Authorization']!.substring('Bearer '.length);
    svcClaim.username = legacyClaim.username;
    svcClaim.userId = legacyClaim.userId;
    svcClaim.roleId = legacyClaim.roleId;
  }

  final portalType = appConfig.portalType;
  queryMap['query_check_portal_type'] = portalType.name;

  try {
    final response = await http.post(
      Uri.parse(
        PagUrlController(
          null,
          appConfig,
        ).getUrl(PagSvcType.oresvc2, svcClaim.endpoint!),
      ),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $svcToken',
      },
      body: jsonEncode(MdlPagSvcQuery2(svcClaim, queryMap).toJson()),
    );

    int scode = successCode;
    if (crudType == 'create') {
      scode = successCodeCreate;
    }
    if (response.statusCode != scode) {
      if (response.statusCode == 403) {
        throw Exception("You are not authorized to perform this operation");
      }
      // throw Exception('Failed to $opStr');
    }

    return getResultFromResp(
      response.body,
      defualtErrorMsg: 'Failed to get response data for $opStr',
    );
  } catch (e) {
    throw Exception('q:Failed to $opStr: $e');
  }
}

Future<dynamic> aclGate(
  MdlPagAppConfig appConfig,
  MdlPagSvcClaim2 svcClaim,
  Map<String, dynamic> queryMap,
) async {
  const storage = FlutterSecureStorage();
  String? userToken = await storage.read(key: 'pag_user_token');
  if (userToken == null) {
    throw Exception("User is not logged in");
  }

  try {
    final response = await http.post(
      Uri.parse(
        PagUrlController(
          null,
          appConfig,
        ).getUrl(PagSvcType.oresvc2, PagUrlBase.eptAclGate),
      ),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $userToken',
      },
      body: jsonEncode(MdlPagSvcQuery2(svcClaim, queryMap).toJson()),
    );

    if (response.statusCode == 200) {
      final responseBody = jsonDecode(response.body);
      final svcToken = responseBody['svc_token'];
      return svcToken;
    } else {
      throw Exception(jsonDecode(response.body)['error']);
    }
  } on SocketException {
    throw Exception("Unable to connect to authentication server");
  } catch (err) {
    throw Exception(err);
  }
}

Future<dynamic> svcGate(
  MdlPagAppConfig appConfig,
  MdlPagSvcClaim svcClaim,
) async {
  const storage = FlutterSecureStorage();
  String? userToken = await storage.read(key: 'evs2_user_token');
  if (userToken == null) {
    throw Exception("User is not logged in");
  }

  String svcToken = '';
  try {
    svcToken = await applySvcToken(appConfig, svcClaim);
    if (isJwtToken(svcToken)) return svcToken;
  } on SocketException {
    throw Exception("Unable to connect to authentication server");
  } catch (err) {
    throw Exception(err);
  }
  throw Exception(svcToken);
}

Future<dynamic> applySvcToken(
  MdlPagAppConfig appConfig,
  MdlPagSvcClaim svcClaim,
) async {
  const storage = FlutterSecureStorage();
  String? userToken = await storage.read(key: 'evs2_user_token');

  if (userToken == null) {
    throw Exception("User is not logged in");
  }

  final response = await http.post(
    Uri.parse(
      PagUrlController(
        null,
        appConfig,
      ).getUrl(PagSvcType.usersvc2, PagUrlBase.eptUsersvcApplySvcToken),
    ),
    headers: <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $userToken',
    },
    body: jsonEncode(<String, dynamic>{
      'username': svcClaim.username ?? '',
      'svcName': svcClaim.svcName ?? '',
      'endpoint': svcClaim.endpoint ?? '',
      // 'scope': svcClaim.userScope ?? '',
      // 'res_id': svcClaim.resId ?? '',
      // 'res_name': svcClaim.resName ?? '',
      // 'res_label': svcClaim.resLabel ?? '',
      // 'operation': svcClaim.operation ?? ''
    }),
  );

  if (response.statusCode == 200) {
    // If the server did return a 200 OK response, parse the JSON.
    final responseBody = jsonDecode(response.body);
    final svcToken = responseBody['svc_token'];
    return svcToken;
  } else {
    throw Exception(jsonDecode(response.body)['error']);
  }
}
