import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/app/am/wgt_create_device.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (category, key, title, value) in [
    (PagDeviceCat.controller, 'mac', 'MAC', '02:00:00:00:00:01'),
    (PagDeviceCat.daq, 'serial', 'DAQ S/N', 'DAQ-1'),
    (PagDeviceCat.sensor, 'backend_sensor_id', 'S/N', '12345678'),
  ]) {
    testWidgets(
      '${category.label} create validates, clears and submits the current fields',
      (tester) async {
        final user = MdlPagUser(id: 1, username: 'tester');
        user.selectedScope.projectProfile = MdlPagProjectProfile(
          id: 1,
          name: 'sp_pdm',
          label: 'SP PDM',
          timezone: 8,
          portalProjectScope: PagPortalProjectScope.SP_PDM,
          appContextConfigList: [],
        );
        final requests = <Map<String, dynamic>>[];
        var created = 0;
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: WgtCreateDevice(
                    itemTypeEnum: category,
                    loggedInUser: user,
                    onCreated: () => created++,
                    appConfig: MdlPagAppConfig(
                      portalType: PagPortalType.pagConsole,
                      lazyLoadScope: '',
                      loadDashboard: false,
                      userSvcEnv: 'dev',
                      oreSvcEnv: 'dev',
                      activePortalPagProjectScopeList: [],
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final button = find.byType(WgtCommButton);
            final input = find.byType(TextField);
            expect(
              tester.widget<TextField>(input.first).decoration?.labelText,
              '$title (Required)',
            );
            expect(tester.widget<WgtCommButton>(button).enabled, isFalse);
            await tester.enterText(input.first, value);
            await tester.pump();
            expect(tester.widget<WgtCommButton>(button).enabled, isTrue);
            await tester.tap(find.byIcon(Icons.clear));
            await tester.pump();
            expect(tester.widget<WgtCommButton>(button).enabled, isFalse);
            await tester.enterText(input.first, ' $value ');
            await tester.enterText(input.last, ' bench ');
            await tester.pump();
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(requests.single['device_cat'], category.value);
            expect(requests.single[key], value);
            expect(requests.single['label'], 'bench');
            expect(created, 1);
            expect(
              find.text('${category.label} device-1 created'),
              findsOneWidget,
            );
            expect(tester.widget<WgtCommButton>(button).enabled, isFalse);
          },
          () => MockClient((request) async {
            final query =
                jsonDecode(request.body)['request'] as Map<String, dynamic>;
            if (request.url.path.endsWith('/get_list_info_list2')) {
              expect(query['item_type'], category.value);
              expect(query['op'], 'form_create');
              return http.Response(
                jsonEncode({
                  'data': {
                    'result_key': 'lists',
                    'result': {
                      'lists': [
                        {
                          'list_config': [
                            {
                              'col_key': key,
                              'title': title,
                              'op_info': {
                                'op': 'form_create',
                                'is_value_required': 'true',
                              },
                            },
                            {
                              'col_key': 'label',
                              'title': 'Label',
                              'op_info': {
                                'op': 'form_create',
                                'is_value_required': 'false',
                              },
                            },
                          ],
                        },
                      ],
                    },
                  },
                }),
                200,
              );
            }
            expect(request.url.path, endsWith('/create_device2'));
            requests.add(query);
            return http.Response(
              jsonEncode({
                'data': {
                  'result_key': 'device',
                  'result': {
                    'device': {'name': 'device-1'},
                  },
                },
              }),
              201,
            );
          }),
        );
      },
    );
  }
}
