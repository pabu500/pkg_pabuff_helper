import 'dart:async';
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
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:buff_helper/up_helper/helper/device_def.dart' show MeterTypeTag;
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

http.Response result(Object? value) => http.Response(
  jsonEncode({
    'data': {
      'result_key': 'value',
      'result': {'value': value},
    },
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const copySource = {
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
};

void main() {
  testWidgets('A late exact result cannot restore a cleared source', (
    tester,
  ) async {
    final fixture = ScopeFixture();
    final response = Completer<http.Response>();
    var calls = 0;
    await http.runWithClient(
      () async {
        await fixture.show(
          tester,
          meterGroupService: MeterGroupServiceType.ems,
        );
        await tester.enterText(find.byType(TextField).first, 'mg-old');
        await tester.pump(const Duration(milliseconds: 350));
        expect(calls, 1);
        await tester.tap(find.byTooltip('Clear source'));
        response.complete(result([copySource]));
        await tester.pumpAndSettle();
        expect(calls, 1);
        expect(find.text('Create Meter Group'), findsOneWidget);
        expect(find.text('from source'), findsNothing);
      },
      () => MockClient((request) {
        calls++;
        return response.future;
      }),
    );
  });

  testWidgets(
    'A copied location can be cleared up to Building with no stale IDs',
    (tester) async {
      final fixture = ScopeFixture();
      // The project tree sometimes contains only groups until locations load.
      fixture.locationGroup.locationList = [];
      Map? sent;
      await http.runWithClient(
        () async {
          await fixture.show(
            tester,
            meterGroupService: MeterGroupServiceType.ems,
          );
          await tester.enterText(find.byType(TextField).first, 'mg-old');
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.edit));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<WgtInputDropdown>(find.byType(WgtInputDropdown))
                .initialValue?['value'],
            '5',
          );
          await tester.tap(
            find.byType(DropdownButton<MdlPagLocationGroupProfile>),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('-- None --').last);
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.check));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Create Copy (0 meters)'));
          await tester.pumpAndSettle();
          expect(sent?['copy_from_meter_group_id'], '42');
          expect(sent?['item_scope_info']['building_id'], '3');
          expect(
            sent?['item_scope_info'],
            isNot(contains('location_group_id')),
          );
          expect(sent?['item_scope_info'], isNot(contains('location_id')));
        },
        () => MockClient((request) async {
          switch (request.url.pathSegments.last) {
            case 'search_copy_sources':
              return result([copySource]);
            case 'get_meter_group_meter_list':
              return http.Response(
                jsonEncode({
                  'data': {'item_group_item_list': []},
                }),
                200,
              );
            case 'create_meter_group':
              sent = jsonDecode(request.body)['request'];
              return result({
                'name': 'mg-new',
                'source_name': 'mg-old',
                'meter_count': 0,
              });
            default:
              return fixture.client().get(request.url);
          }
        }),
      );
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'Create a building group after clearing a search (${brightness.name})',
      (tester) async {
        final fixture = ScopeFixture();
        Map? sent;
        await http.runWithClient(
          () async {
            await fixture.show(
              tester,
              meterGroupService: MeterGroupServiceType.ems,
              brightness: brightness,
            );
            await select(tester, fixture.siteGroup);
            await select(tester, fixture.site);
            await select(tester, fixture.building);
            await tester.tap(find.byIcon(Icons.check));
            await tester.pumpAndSettle();
            await select(tester, MeterTypeTag.E);
            await tester.enterText(find.byType(TextField).at(1), 'Koptiam');
            await tester.pumpAndSettle();
            bool ready() => tester
                .widget<WgtCommButton>(find.byType(WgtCommButton))
                .enabled;
            expect(ready(), isTrue);
            await tester.enterText(find.byType(TextField).first, 'missing');
            await tester.pump(const Duration(milliseconds: 350));
            await tester.pumpAndSettle();
            expect(ready(), isFalse);
            expect(find.text('No matching EMS groups'), findsOneWidget);
            expect(find.textContaining('Clear the source'), findsOneWidget);
            await tester.tap(find.byTooltip('Clear source'));
            await tester.pumpAndSettle();
            expect(ready(), isTrue);
            // A preview must not overwrite an already entered label or scope.
            await tester.enterText(find.byType(TextField).first, 'mg-old');
            await tester.pump(const Duration(milliseconds: 350));
            await tester.pumpAndSettle();
            expect(find.text('from source'), findsOneWidget);
            expect(find.text('Koptiam'), findsOneWidget);
            expect(dropdown<MdlPagLocationGroupProfile>(tester).value, isNull);
            await tester.tap(find.byTooltip('Clear source'));
            await tester.pumpAndSettle();
            expect(ready(), isTrue);
            await tester.tap(find.text('Create Meter Group'));
            await tester.pumpAndSettle();
            expect(sent?['item_scope_info']['building_id'], '3');
            expect(
              sent?['item_scope_info'],
              isNot(contains('location_group_id')),
            );
            expect(sent?['item_scope_info'], isNot(contains('location_id')));
            expect(sent, isNot(contains('copy_from_meter_group_id')));
            expect(sent?['label'], 'Koptiam');
          },
          () => MockClient((request) async {
            final create =
                request.url.pathSegments.last == 'create_meter_group';
            if (create) sent = jsonDecode(request.body)['request'];
            if (create) return result({'name': 'mg-new'});
            if (request.url.pathSegments.last == 'get_meter_group_meter_list') {
              return http.Response(
                jsonEncode({
                  'data': {'item_group_item_list': []},
                }),
                200,
              );
            }
            return result(
              jsonDecode(request.body)['request']['search'] == 'mg-old'
                  ? [copySource]
                  : [],
            );
          }),
        );
      },
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'CW-P2 copy preview, edits and submission in ${brightness.name} mode',
      (tester) async {
        final fixture = ScopeFixture();
        var attempts = 0;
        Map? sent;
        final client = MockClient((request) async {
          switch (request.url.pathSegments.last) {
            case 'search_copy_sources':
              return result([copySource]);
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
            find.text(
              'Leave blank for an empty group. Enter a full group name to preview a copy.',
            ),
            findsOneWidget,
          );
          Future<void> pick() async {
            await tester.enterText(find.byType(TextField).first, 'mg-');
            await tester.pump(const Duration(milliseconds: 350));
            await tester.pumpAndSettle();
            expect(
              find.textContaining('Select a result to copy'),
              findsOneWidget,
            );
            await tester.tap(find.text('mg-old · Source group'));
            await tester.pumpAndSettle();
          }

          // A unique full group name loads the preview without a result tap.
          await tester.enterText(find.byType(TextField).first, ' MG-OLD ');
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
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
          await tester.tap(find.byIcon(Icons.edit));
          await tester.pumpAndSettle();
          final location = find.byType(WgtInputDropdown);
          await tester.tap(
            find.descendant(of: location, matching: find.byIcon(Icons.clear)),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<WgtInputDropdown>(location).initialValue,
            isNull,
          );
          expect(
            tester.widget<WgtCommButton>(find.byType(WgtCommButton)).enabled,
            isFalse,
          );
          expect(find.textContaining('Confirm the scope'), findsOneWidget);
          await tester.tap(find.byIcon(Icons.check));
          await tester.pumpAndSettle();
          expect(
            tester.widget<WgtInputDropdown>(location).initialValue,
            isNull,
          );
          await tester.tap(find.text('Create Copy (1 meters)'));
          await tester.pumpAndSettle();
          expect(sent?['label'], 'Edited label');
          expect(sent?['item_scope_info']['location_group_id'], '4');
          expect(sent?['item_scope_info'], isNot(contains('location_id')));
          expect(sent?['copy_from_meter_group_id'], '42');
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
