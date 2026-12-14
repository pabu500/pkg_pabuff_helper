import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_meter_group.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_building_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_location_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_group_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_profile.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/app/am/wgt_create_meter_group.dart';
import 'package:buff_helper/pag_helper/wgt/scope/wgt_scope_setter.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_input_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

final config = MdlPagAppConfig(
  portalType: PagPortalType.pagConsole,
  lazyLoadScope: '',
  loadDashboard: false,
  userSvcEnv: 'dev',
  oreSvcEnv: 'dev',
  activePortalPagProjectScopeList: [],
);

class ScopeFixture {
  final location = MdlPagLocation(id: 5, name: 'location', label: 'Location 1');
  late final locationGroup = MdlPagLocationGroupProfile(
    id: 4,
    name: 'group',
    label: 'Group 1',
    latitude: 0,
    longitude: 0,
    locationList: [location],
  );
  late final building = MdlPagBuildingProfile(
    id: 3,
    name: 'building',
    label: 'Building 1',
    locationGroupProfileList: [locationGroup],
  );
  late final site = MdlPagSiteProfile(
    id: 2,
    name: 'site',
    label: 'Site 1',
    latitude: 0,
    longitude: 0,
    timezone: 8,
    buildingProfileList: [building],
  );
  late final siteGroup = MdlPagSiteGroupProfile(
    id: 1,
    name: 'sites',
    label: 'Sites',
    siteProfileList: [site],
  );
  dynamic committed;
  int fetches = 0;

  Future<void> show(
    WidgetTester tester, {
    bool autoCascade = true,
    Brightness brightness = Brightness.light,
    MeterGroupServiceType? meterGroupService,
    PagScopeType? forScopeType,
    Map<String, dynamic>? savedScope,
  }) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final user = MdlPagUser(id: 1, username: 'tester');
    user.selectedScope = MdlPagScopeProfile(
      projectProfile: MdlPagProjectProfile(
        id: 1,
        name: 'cw_p2',
        label: 'CW',
        portalProjectScope: PagPortalProjectScope.values.first,
        timezone: 8,
        appContextConfigList: [],
        siteGroupProfileList: [siteGroup],
      ),
    );
    final provider = PagUserProvider()..setCurrentUser(user);
    final setter = meterGroupService == null
        ? WgtScopeSetter(
            appConfig: config,
            width: 600,
            forItemKind: forScopeType == null
                ? PagItemKind.tariff
                : PagItemKind.scope,
            forScopeType: forScopeType,
            updateUiOnly: forScopeType != null,
            autoCascadeScopeFilter: autoCascade,
            itemScopeMap: savedScope,
            onScopeSet: (scope) => committed = scope,
          )
        : WgtCreateMeterGroup(
            appConfig: config,
            loggedInUser: user,
            serviceType: meterGroupService,
          );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(body: Center(child: setter)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
  }

  MockClient client() => MockClient((request) async {
    fetches++;
    return http.Response(
      jsonEncode({
        'data': {
          'scope_info_list': [
            {'id': '5', 'name': 'location', 'label': 'Location 1'},
          ],
        },
      }),
      200,
    );
  });
}

DropdownButton<T> dropdown<T>(WidgetTester tester) =>
    tester.widget<DropdownButton<T>>(find.byType(DropdownButton<T>));

Future<void> select<T>(WidgetTester tester, T value) async {
  dropdown<T>(tester).onChanged!(value);
  await tester.pumpAndSettle();
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'CW-P2 copy preview, edits and submission in ${brightness.name} mode',
      (tester) async {
        final fixture = ScopeFixture();
        var attempts = 0;
        Map? sent;
        final client = MockClient((request) async {
          http.Response result(dynamic value) => http.Response(
            jsonEncode({
              'data': {
                'result_key': 'value',
                'result': {'value': value},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
          switch (request.url.pathSegments.last) {
            case 'search_copy_sources':
              return result([
                {
                  'id': '42',
                  'name': 'mg-old',
                  'label': 'Source group',
                  'meter_type': 'E',
                  'tenant_label': 'Old tenant',
                  'lc_status': 'terminated',
                  'site_group_id': '1',
                  'site_group_name': 'sites',
                  'site_id': '2',
                  'site_name': 'site',
                  'building_id': '3',
                  'building_name': 'building',
                  'location_group_id': '4',
                  'location_group_name': 'group',
                  'location_id': '5',
                  'location_name': 'location',
                },
              ]);
            case 'get_meter_group_meter_list':
              return http.Response(
                jsonEncode({
                  'data': {
                    'item_group_item_list': [
                      {
                        'meter_id': '7',
                        'name': 'Pump',
                        'meter_sn': 'SN1',
                        'percentage': 40,
                      },
                    ],
                  },
                }),
                200,
              );
            case 'get_meter_tenant_assignment':
              return result([
                {
                  'meter_group_name': 'mg-live',
                  'percentage': '80',
                  'tenant_info': {'label': 'Active', 'lc_status': 'normal'},
                },
              ]);
            case 'create_meter_group':
              sent = jsonDecode(request.body)['request'];
              if (++attempts == 1) {
                return http.Response(
                  jsonEncode({
                    'error': {
                      'message':
                          'Cannot copy group 42 because the source changed',
                    },
                  }),
                  400,
                );
              }
              return result({
                'name': 'mg-new',
                'source_name': 'mg-old',
                'meter_count': 1,
              });
            default:
              return fixture.client().get(request.url);
          }
        });
        await http.runWithClient(() async {
          await fixture.show(
            tester,
            meterGroupService: MeterGroupServiceType.ems,
            brightness: brightness,
          );
          expect(find.text('Create Meter Group'), findsOneWidget);
          expect(
            find.text('Leave empty to create an empty group, as today.'),
            findsOneWidget,
          );
          Future<void> pick() async {
            await tester.enterText(find.byType(TextField).first, 'mg-old');
            await tester.pump(const Duration(milliseconds: 350));
            await tester.pumpAndSettle();
            await tester.tap(find.text('mg-old · Source group'));
            await tester.pumpAndSettle();
          }

          await pick();
          for (final text in [
            'Tenant: Old tenant (terminated) · Type E · 1 meters',
            'Pump',
            'SN1',
            '40%',
            'Source group',
            'from source',
            'Create Copy (1 meters)',
          ]) {
            expect(find.text(text), findsOneWidget, reason: text);
          }
          expect(
            find.textContaining(
              '80% allocated to an active tenant (mg-live → Active)',
            ),
            findsOneWidget,
          );
          expect(find.byIcon(Icons.lock), findsOneWidget);
          expect(
            tester
                .widget<WgtScopeSetter>(find.byType(WgtScopeSetter))
                .itemScopeMap?['location_name'],
            'location',
          );
          await tester.tap(find.byTooltip('Clear source'));
          await tester.pumpAndSettle();
          expect(find.text('Source group'), findsNothing);
          expect(find.text('Meter Type'), findsOneWidget);
          expect(
            tester
                .widget<WgtScopeSetter>(find.byType(WgtScopeSetter))
                .itemScopeMap,
            isNull,
          );
          await pick();
          await tester.enterText(find.byType(TextField).at(1), 'Edited label');
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Clear source'));
          await tester.pumpAndSettle();
          expect(find.text('Edited label'), findsOneWidget);
          await pick();
          await tester.tap(find.text('Create Copy (1 meters)'));
          await tester.pumpAndSettle();
          expect(
            find.text('Cannot copy group 42 because the source changed'),
            findsOneWidget,
          );
          expect(sent?['copy_from_meter_group_id'], '42');
          expect(sent?['item_scope_info']['location_id'], '5');
          expect(sent?['meter_type'], 'E');
          await tester.enterText(find.byType(TextField).at(1), 'Edited label');
          await tester.pumpAndSettle();
          await tester.tap(find.text('Create Copy (1 meters)'));
          await tester.pumpAndSettle();
          expect(sent?['label'], 'Edited label');
          expect(find.text('✓ Meter Group created'), findsOneWidget);
          expect(
            find.text(
              "Meter Group mg-new created with 1 meters copied from mg-old. Assign it to the tenant from the tenant's Meter Groups.",
            ),
            findsOneWidget,
          );
        }, () => client);
      },
    );
  }

  for (final service in [
    MeterGroupServiceType.ems,
    MeterGroupServiceType.comm,
  ]) {
    testWidgets(
      '${service.name} MeterGroup requires explicit child selections',
      (tester) async {
        final fixture = ScopeFixture();
        await http.runWithClient(() async {
          await fixture.show(tester, meterGroupService: service);
          await select(tester, fixture.siteGroup);
          expect(dropdown<MdlPagSiteProfile>(tester).value, isNull);
          expect(
            dropdown<MdlPagSiteProfile>(tester).items!.single.value,
            fixture.site,
          );
          await select(tester, fixture.site);
          expect(dropdown<MdlPagBuildingProfile>(tester).value, isNull);
          await select(tester, fixture.building);
          expect(dropdown<MdlPagLocationGroupProfile>(tester).value, isNull);
          await select(tester, fixture.locationGroup);
          final location = tester.widget<WgtInputDropdown>(
            find.byType(WgtInputDropdown),
          );
          expect(location.initialValue, isNull);
          expect(location.items.single['value'], '5');
          expect(tester.takeException(), isNull);
        }, fixture.client);
      },
    );
  }

  testWidgets(
    'new location group confirms the building without loading locations',
    (tester) async {
      final fixture = ScopeFixture();
      await http.runWithClient(() async {
        await fixture.show(
          tester,
          autoCascade: true,
          forScopeType: PagScopeType.locationGroup,
        );
        await select(tester, fixture.siteGroup);
        expect(dropdown<MdlPagBuildingProfile>(tester).value, fixture.building);
        expect(fixture.fetches, 0);
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
        expect(fixture.committed, same(fixture.building));
        expect(tester.takeException(), isNull);
      }, fixture.client);
    },
  );

  testWidgets(
    'disabling cascade leaves sole children unselected and commits site scope',
    (tester) async {
      final fixture = ScopeFixture();
      await fixture.show(tester, autoCascade: false);
      await select(tester, fixture.siteGroup);
      expect(dropdown<MdlPagSiteProfile>(tester).value, isNull);
      expect(
        dropdown<MdlPagSiteProfile>(tester).items!.single.value,
        fixture.site,
      );
      await select(tester, fixture.site);
      expect(dropdown<MdlPagBuildingProfile>(tester).value, isNull);
      expect(
        dropdown<MdlPagBuildingProfile>(tester).items!.single.value,
        fixture.building,
      );
      expect(dropdown<MdlPagLocationGroupProfile>(tester).value, isNull);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(fixture.committed, same(fixture.site));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'disabling cascade leaves sole location group and fetched location unselected',
    (tester) async {
      final fixture = ScopeFixture();
      await http.runWithClient(() async {
        await fixture.show(tester, autoCascade: false);
        await select(tester, fixture.siteGroup);
        await select(tester, fixture.site);
        await select(tester, fixture.building);
        expect(dropdown<MdlPagLocationGroupProfile>(tester).value, isNull);
        await select(tester, fixture.locationGroup);
        final locationInput = tester.widget<WgtInputDropdown>(
          find.byType(WgtInputDropdown),
        );
        expect(locationInput.initialValue, isNull);
        expect(locationInput.items.single['value'], '5');
        expect(fixture.fetches, 1);
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
        expect(fixture.committed, same(fixture.locationGroup));
        expect(tester.takeException(), isNull);
      }, fixture.client);
    },
  );

  testWidgets(
    'opting in cascades through sole children including fetched locations',
    (tester) async {
      final fixture = ScopeFixture();
      await http.runWithClient(() async {
        await fixture.show(tester, autoCascade: true);
        await select(tester, fixture.siteGroup);
        expect(dropdown<MdlPagSiteProfile>(tester).value, fixture.site);
        expect(dropdown<MdlPagBuildingProfile>(tester).value, fixture.building);
        expect(
          dropdown<MdlPagLocationGroupProfile>(tester).value,
          fixture.locationGroup,
        );
        final locationInput = tester.widget<WgtInputDropdown>(
          find.byType(WgtInputDropdown),
        );
        expect(locationInput.initialValue!['value'], '5');
        expect(fixture.fetches, 1);
        await tester.tap(find.byIcon(Icons.check));
        await tester.pumpAndSettle();
        expect(fixture.committed, fixture.location);
        expect(tester.takeException(), isNull);
      }, fixture.client);
    },
  );

  testWidgets('preserves an existing saved scope', (tester) async {
    final fixture = ScopeFixture();
    await fixture.show(
      tester,
      savedScope: {
        'site_group_name': 'sites',
        'site_name': 'site',
        'building_name': 'building',
        'location_group_name': 'group',
        'location_name': 'location',
      },
    );
    expect(dropdown<MdlPagSiteProfile>(tester).value, fixture.site);
    expect(dropdown<MdlPagBuildingProfile>(tester).value, fixture.building);
    expect(
      dropdown<MdlPagLocationGroupProfile>(tester).value,
      fixture.locationGroup,
    );
    final locationInput = tester.widget<WgtInputDropdown>(
      find.byType(WgtInputDropdown),
    );
    expect(locationInput.initialValue!['value'], '5');
    expect(tester.takeException(), isNull);
  });
}
