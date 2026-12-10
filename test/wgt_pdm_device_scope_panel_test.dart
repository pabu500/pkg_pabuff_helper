import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_pag_item_info_edit_panel2.dart';
import 'package:buff_helper/pag_helper/wgt/scope/wgt_scope_setter.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_input_dropdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'wgt_scope_setter_test.dart' show ScopeFixture, config;

void main() {
  for (final (category, reject) in [
    (PagDeviceCat.controller, false),
    (PagDeviceCat.controller, true),
    (PagDeviceCat.daq, false),
    (PagDeviceCat.sensor, false),
  ]) {
    testWidgets('SP PDM ${category.label} Info location (reject: $reject)', (
      tester,
    ) async {
      final fixture = ScopeFixture();
      final claims = base64Url.encode(
        utf8.encode(jsonEncode({'sub': 'tester'})),
      );
      final user = MdlPagUser(id: 1, username: 'tester')
        ..loginToken = 'test.$claims.mock';
      user.selectedScope.projectProfile = MdlPagProjectProfile(
        id: 1,
        name: 'sp_pdm',
        label: 'SP PDM',
        timezone: 8,
        portalProjectScope: PagPortalProjectScope.SP_PDM,
        appContextConfigList: [],
        siteGroupProfileList: [fixture.siteGroup],
      );
      var updates = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: PagUserProvider()..setCurrentUser(user),
              child: MaterialApp(
                home: Scaffold(
                  body: WgtPagItemInfoEditPanel2(
                    appConfig: config,
                    strItemIndex: '42',
                    itemKind: PagItemKind.device,
                    itemTypeEnum: category,
                    itemDisplayName: 'Unit',
                    fieldList: const [],
                    itemScopeMap: {
                      'project_id': '1',
                      'site_group_name': fixture.siteGroup.name,
                      'site_name': fixture.site.name,
                      'building_name': fixture.building.name,
                      'location_group_name': fixture.locationGroup.name,
                      'location_name': fixture.location.name,
                    },
                    isEditableByAcl: true,
                    onLocationUpdated: () => updates++,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Certificates'), category == PagDeviceCat.controller ? findsOneWidget : findsNothing);
          final setter = find.byType(WgtScopeSetter);
          if (category == PagDeviceCat.controller) {
            expect(setter, findsOneWidget);
            expect(
              tester
                  .widget<WgtInputDropdown>(find.byType(WgtInputDropdown))
                  .initialValue?['label'],
              fixture.location.label,
            );
            await tester.tap(find.byIcon(Icons.edit));
            await tester.pumpAndSettle();
            final input = tester.widget<WgtInputDropdown>(
              find.byType(WgtInputDropdown),
            );
            input.onSelected(
              input.items.singleWhere((item) => item['value'] == '6'),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.check));
            await tester.pumpAndSettle();
            expect(updates, reject ? 0 : 1);
            final saved = tester.widget<WgtInputDropdown>(
              find.byType(WgtInputDropdown),
            );
            expect(saved.initialValue?['value'], reject ? '5' : '6');
            if (!reject) {
              await tester.tap(find.byIcon(Icons.edit));
              await tester.pumpAndSettle();
              await tester.tap(find.text('Clear location'));
              await tester.pumpAndSettle();
              expect(updates, 2);
              expect(tester.widget<WgtInputDropdown>(find.byType(WgtInputDropdown)).initialValue, isNull);
            }
          } else {
            expect(setter, findsNothing);
          }
        },
        () => MockClient((request) async {
          if (jsonDecode(request.body)['request'].containsKey('parent_id')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'scope_info_list': [
                    {
                      'id': '5',
                      'name': fixture.location.name,
                      'label': fixture.location.label,
                    },
                    {'id': '6', 'name': 'other', 'label': 'Other room'},
                  ],
                },
              }),
              200,
            );
          }
          expect(
            request.url.path,
            endsWith('/key_val_update/do_op_key_val_update'),
          );
          final query = jsonDecode(request.body)['request'];
          expect(query['update_key_str'], 'location_id');
          expect(query['op_list'].single.containsKey('location_id'), isTrue);
          expect(query['op_list'].single['location_id'], updates == 0 ? '6' : null);
          expect(query['op_list'].single['id'], '42');
          return http.Response(
            jsonEncode({
              'data': {
                'result_key': 'updates',
                'result': {
                  'updates': [
                    if (reject)
                      {
                        'error': {'status': 'Update rejected'},
                      }
                    else
                      {'status': 'success'},
                  ],
                },
              },
            }),
            200,
          );
        }),
      );
    });
  }
}
