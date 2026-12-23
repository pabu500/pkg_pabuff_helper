@TestOn('browser')
library;

import 'dart:convert';

import 'package:buff_helper/pag_helper/comm/comm_pag_billing.dart';
import 'package:buff_helper/pag_helper/comm/comm_pag_billing2.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_svc_claim.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/cw_bill/meter_reading_table.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = MdlPagAppConfig(
    portalType: PagPortalType.pagEmsTp,
    lazyLoadScope: '',
    loadDashboard: false,
    userSvcEnv: 'dev',
    oreSvcEnv: 'dev',
    activePortalPagProjectScopeList: [],
  );

  test('both tenant bill clients decode only saved meter details', () async {
    final snapshot = {
      'version': 1,
      'sections': [
        {
          'meter_type': 'E',
          'manual_meter_usage': [
            {'meter_sn': 'SN-123', 'quantity': '0', 'unit': 'kWh'},
          ],
        },
      ],
    };
    final slots = [
      {'billed_meter_details': jsonEncode(snapshot)},
      {'billed_meter_details': snapshot},
      {'billed_meter_details': null},
      {'tenant_usage_summary': {}},
    ];
    for (final fetch in [getPagCompositeBill, getPagCompositeBill2]) {
      final bill = await http.runWithClient(
        () => fetch(config, {'is_released_mode': 'true'}, MdlPagSvcClaim()),
        () => MockClient((request) async {
          expect(request.url.path, endsWith('/ems/billing/get_bill'));
          return http.Response(
            jsonEncode({
              'data': {
                'result_key': 'composite_bill_info',
                'result': {
                  'composite_bill_info': {
                    'billed_payable_amount': '100.20',
                    'singular_billing_rec_list': slots,
                  },
                },
              },
            }),
            200,
          );
        }),
      );
      expect(bill['billed_payable_amount'], '100.20');
      final rows = bill['singular_billing_rec_list'] as List;
      expect(rows[0], slots[1]);
      expect(rows.skip(1), slots.skip(1));
      expect(cwManualMeterRows(rows.first).single, contains('0 kWh'));
    }
  });
}
