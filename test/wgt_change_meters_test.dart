import 'dart:convert';

import 'package:buff_helper/pag_helper/theme/theme_data_minimal.dart';

import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';

import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_role.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_context.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_ems_meter_group_assignment.dart';
import 'package:buff_helper/xt_ui/style/evs2_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const groupName = 'mg-e-261013-72548';
final config = MdlPagAppConfig(
  portalType: PagPortalType.pagConsole,
  lazyLoadScope: '',
  loadDashboard: false,
  userSvcEnv: 'dev',
  oreSvcEnv: 'dev',
  activePortalPagProjectScopeList: [],
);

const old = {
  'project_name': 'cw_p2',
  'project_id': '1',
  'item_id': '1',
  'item_name': 'M1',
  'meter_sn': '001',
  'meter_type': 'E',
  'percentage': '42.50',
};
const fresh = {
  'project_name': 'cw_p2',
  'project_id': '1',
  'item_id': '2',
  'last_release': '2026-12-07',
  'item_name': 'M2',
  'meter_sn': '002',
  'meter_type': 'E',
};
const refusal =
    'Meter M2 (002) has a release from MG-A with cutoff 2026-12-07. Choose 07 Dec 2026 or later.';

class Fixture {
  String project = 'cw_p2';
  String? amrMode;
  String status = 'normal';
  bool retagged = false;
  bool billed = true,
      pending = false,
      reject = false,
      serverUnknown = false,
      unknown = false,
      failRead = false;
  int reads = 0;
  final writes = <Map<String, dynamic>>[];
  List history = [];
  final extraMeters = <Map<String, dynamic>>[];
  List active = [old], ended = [];
  Map get owner => {
    'id': '3',
    'name': 'tenant',
    'label': 'QA',
    'lc_status': status,
    'meter_type': 'E',
  };

  Future<http.Response> serve(http.Request req) async {
    http.Response ok(dynamic v) => http.Response(
      jsonEncode({
        'data': {
          'result_key': 'value',
          'result': {'value': v},
        },
      }),
      200,
    );
    switch (req.url.path.split('/').last) {
      case 'get_ems_meter_group_scope_meter_list':
        return ok({
          'item_group_scope_matching_item_list': [
            if (retagged)
              {...old, 'meter_group_id': '99', 'percentage': '0'}
            else
              old,
            fresh,
            ...extraMeters,
            {...fresh, 'meter_type': 'W', 'item_id': '4', 'item_name': 'WATER'},
          ],
          'scope_mismatch_item_list': [],
          'item_group_tenant_info': retagged ? {} : owner,
          'item_group_assignment_type': retagged ? 'ems_onb_1on1' : 'manual',
        });
      case 'get_change_meter_info':
        reads++;
        if (failRead) throw http.ClientException('offline');
        return ok({
          'tenant': owner,
          'billed': billed,
          if (amrMode != null) 'amr_mode': amrMode,
          'pending': pending,
          'active': active,
          'history': history,
          'ended': ended,
          'today': '2026-12-14',
          'next_bill_start': '2026-11-01',
        });
      case 'change_meters':
        final data = jsonDecode(req.body)['request'];
        writes.add(data);
        if (unknown) {
          failRead = true;
          throw http.ClientException('lost response');
        }
        if (serverUnknown) {
          return http.Response(
            jsonEncode({
              'error': {
                'message': 'Commit result is unknown; reload the finance records before retrying',
              },
            }),
            400,
          );
        }
        if (reject) {
          return http.Response(
            jsonEncode({
              'error': {'message': 'm:$refusal'},
            }),
            400,
          );
        }
        if (data['action'] == 'preview') {
          return ok({
            'summary': 'Preview ${data['option']}',
            'token': 'token-${data['option']}',
            'earliest': '2026-11-01',
            'boundary': '2026-11-01',
            'manual_from': data['option'] == 'C' ? '' : '2026-12-01',
            'previous': '2026-11-15',
            'manual_periods': ['2026-11-01'],
            'can_restore': true,
          });
        }
        if (data['action'] == 'undo') {
          return ok({'summary': 'Changes undone', 'manual_from': ''});
        }
        final date = data['change_date'];
        if (data.containsKey('remove_meter_id')) {
          active.clear();
          ended.add({...old, 'ended_at': date});
        }
        if (data.containsKey('add_meter_id')) {
          active.add({
            ...fresh,
            'started_at': date,
            'percentage': data['percentage'] ?? '42.5',
          });
        }
        return ok({
          'change_date': date,
          'percentage': data['percentage'] ?? '42.5',
        });
      default:
        throw StateError('Unexpected ${req.url}');
    }
  }

  Future<void> open(
    WidgetTester t, {
    Brightness brightness = Brightness.light,
  }) async {
    t.view.physicalSize = const Size(1400, 1050);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final user = MdlPagUser(id: 1, username: 'tester')
      ..loginToken =
          'test.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'tester'})))}.test';
    user.selectedRole = MdlPagRole(
      id: 1,
      name: 'project-admin',
      label: 'Project Admin',
    );
    user.selectedScope = MdlPagScopeProfile(
      projectProfile: MdlPagProjectProfile(
        id: 1,
        name: project,
        label: 'CW',
        portalProjectScope: PagPortalProjectScope.values.first,
        timezone: 8,
        appContextConfigList: [],
      ),
    );
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: PagUserProvider()..setCurrentUser(user),
        child: MaterialApp(
          theme: brightness == Brightness.dark
              ? pagThemeMinimalDark
              : pagThemeMinimalLight,
          home: Scaffold(
            body: WgtEmsMeterGroupAssignment(
              manualBillingBuilder: (tenant) => Text("Billing ${tenant['id']}"),
              appConfig: config,
              appContext: MdlPagAppContext(
                name: 'ems',
                label: 'EMS',
                shortLabel: 'EMS',
                route: '/ems',
                appContextType: PagAppContextType.ems,
              ),
              strItemGroupIndex: '30',
              itemName: groupName,
              itemLabel: '',
              meterType: 'E',
              itemScope: MdlPagScope(projectName: project, projectId: '1'),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester t, String text) async {
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

Future<void> choose(WidgetTester t) async {
  await t.enterText(find.byType(TextField).last, '02');
  await t.pumpAndSettle();
  expect(find.text('WATER · 002'), findsNothing);
  await tap(t, 'M2 · 002');
}

bool enabled(WidgetTester t, String label) =>
    t
        .widget<FilledButton>(find.widgetWithText(FilledButton, label))
        .onPressed !=
    null;
const change = 'Change meters…';
void main() {
  void check(String name, Future<void> Function(WidgetTester, Fixture) run) {
    testWidgets(name, (t) async {
      final f = Fixture();
      await http.runWithClient(() => run(t, f), () => MockClient(f.serve));
    });
  }

  for (final brightness in Brightness.values) {
    for (final split in [true, false]) {
      check('AMR guidance for $brightness, split=$split', (t, f) async {
        f.amrMode = split ? 'split' : 'stable';
        await f.open(t, brightness: brightness);
        await tap(t, change);
        if (split) await tap(t, 'Add');
        await t.enterText(find.byType(TextField).at(1), '002');
        await t.pumpAndSettle();
        final guidance = split
            ? 'If change readings are missing'
            : 'if a change falls inside the period';
        expect(find.textContaining(guidance), findsOneWidget);
        await tap(t, split ? 'Save addition' : 'Save replacement');
        expect(find.textContaining(guidance), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, 'Open manual meter billing'), findsOneWidget);
        await tap(t, 'Open manual meter billing');
        expect(find.text('Billing 3'), findsOneWidget);
      });
    }
  }
  const added = {
    'id': '12',
    'effective': '2026-12-14',
    'added': '1',
    'added_name': 'M1',
    'added_sn': '001',
    'share': '100',
    'created_by': 'Operator',
    'created_timestamp': '2026-12-14 10:00',
    'undoable': true,
  };
  for (final theme in Brightness.values) {
    check('Undo preview, required reason and continuous service $theme', (
      t,
      f,
    ) async {
      f.history = [added];
      await f.open(t, brightness: theme);
      await tap(t, 'Change history (1)');
      await tap(t, 'Undo…');
      expect(find.textContaining('Nov 2026.'), findsOneWidget);
      expect(enabled(t, 'Undo addition'), isFalse);
      await tap(t, 'Undo both changes and restore continuous service');
      expect(
        find.textContaining('Eligible for automatic usage'),
        findsOneWidget,
      );
      await t.enterText(find.byType(TextField).last, 'Incorrect date');
      await t.pumpAndSettle();
      final confirm = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Undo both changes'),
      );
      expect(confirm.onPressed, isNotNull);
      expect(
        confirm.style!.backgroundColor!.resolve({}),
        pagCallToActionFace.withAlpha(230),
      );
      expect(
        confirm.style!.shape!.resolve({}),
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5)),
        ),
      );
      final cancel = find.widgetWithText(TextButton, 'Cancel');
      expect(
        t.widget<TextButton>(cancel).style!.foregroundColor!.resolve({}),
        Theme.of(t.element(cancel)).colorScheme.onSurface,
      );
      await tap(t, 'Undo both changes');
      expect(f.writes.last['token'], 'token-C');
      expect(f.writes.last['reason'], 'Incorrect date');
      expect(f.writes.last['request_key'], isNotEmpty);
      expect(find.text('Changes undone'), findsOneWidget);
      expect(find.text('Open manual meter billing'), findsNothing);
    });
  }
  check('Blocked change explains why without submitting', (t, f) async {
    f.history = [
      {...added, 'undoable': false, 'blocked_reason': 'Already billed.'},
    ];
    await f.open(t);
    await tap(t, 'Change history (1)');
    expect(find.text('Already billed.'), findsOneWidget);
    expect(find.text('Undo…'), findsNothing);
    expect(f.writes, isEmpty);
  });
  check('Corrected date refreshes preview', (t, f) async {
    f.history = [added];
    f.active = [
      {...old, 'started_at': '2026-12-14'},
    ];
    await f.open(t);
    await tap(t, 'from 14 Dec 2026');
    await tap(t, 'Undo…');
    await tap(t, 'Undo and add again from another date');
    await tap(t, 'OK');
    expect(f.writes.last['option'], 'B');
    expect(f.writes.last['change_date'], '2026-11-01');
    expect(find.text('After · Preview B'), findsOneWidget);
  });
  for (final state in ['onb', 'other', 'unbilled']) {
    check('Hidden for $state', (t, f) async {
      if (state == 'onb') f.status = 'onb';
      if (state == 'other') f.project = 'other';
      if (state == 'unbilled') f.billed = false;
      await f.open(t);
      expect(find.text(change), findsNothing);
      expect(f.reads, state == 'unbilled' ? 1 : 0);
      expect(find.text('M1'), findsOneWidget);
    });
  }
  for (final theme in Brightness.values) {
    check('Reopen empty group after retagging the last meter $theme', (
      t,
      f,
    ) async {
      f.retagged = true;
      f.active = [];
      f.ended = [
        {...old, 'ended_at': '2026-11-01', 'percentage': '100'},
      ];
      f.history = [
        {
          'id': '13',
          'effective': '2026-11-01',
          'removed': '1',
          'removed_name': 'M1',
          'removed_sn': '001',
          'share': '100',
          'created_by': 'Operator',
          'created_timestamp': '2026-12-14 10:00',
          'undoable': false,
        },
      ];
      await f.open(t, brightness: theme);
      expect(find.text('No active meters since 01 Nov 2026'), findsOneWidget);
      expect(find.text('100.000 %'), findsOneWidget);
      expect(find.text('M1'), findsOneWidget);
      await tap(t, 'ended 01 Nov 2026');
      expect(find.text('Removed M1 · 001'), findsOneWidget);
      expect(f.writes, isEmpty);
    });
    check('Billed replacement and dated tags $theme', (t, f) async {
      await f.open(t, brightness: theme);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      await tap(t, change);
      expect(find.text('New share: 42.5%  copied from M1'), findsOneWidget);
      await tap(t, '14 Dec 2026');
      final picker = t.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(picker.firstDate, DateTime(2026, 11, 1));
      expect(picker.lastDate, DateTime(2026, 12, 14));
      await tap(t, 'OK');
      await choose(t);
      expect(find.textContaining("Bills ending on or before"), findsOneWidget);
      await tap(t, 'Save replacement');
      expect(f.writes.single['remove_meter_id'], '1');
      expect(f.writes.single['add_meter_id'], '2');
      expect(f.writes.single.containsKey('percentage'), isFalse);
      expect(
        find.text(
          '$groupName changed on 14 Dec 2026 · M1 removed · M2 added at 42.5%',
        ),
        findsOneWidget,
      );
      expect(find.text('Open manual meter billing'), findsOneWidget);
      expect(find.text('from 14 Dec 2026'), findsOneWidget);
      expect(find.text('ended 14 Dec 2026'), findsOneWidget);
      await tap(t, 'Open manual meter billing');
      expect(find.text('Billing 3'), findsOneWidget);
    });
  }
  for (final add in [true, false]) {
    final save = add ? 'Save addition' : 'Save replacement';
    check('$save requires a unique serial or an explicit selection', (
      t,
      f,
    ) async {
      f.extraMeters.add({...fresh, 'item_id': '9', 'item_name': 'M9'});
      await f.open(t);
      await tap(t, change);
      if (add) await tap(t, 'Add');
      final field = find.byType(TextField).at(1);
      await t.enterText(field, '002');
      await t.pumpAndSettle();
      expect(enabled(t, save), isFalse);
      expect(
        find.textContaining('Select a meter from the results'),
        findsOneWidget,
      );
      await tap(t, 'M2 · 002');
      expect(enabled(t, save), isTrue);
      await t.enterText(field, '001');
      await t.pumpAndSettle();
      expect(enabled(t, save), isFalse);
      expect(find.textContaining('No eligible meter matches'), findsOneWidget);
      expect(f.writes, isEmpty);
    });

    check('$save accepts exact serials and clears stale matches', (t, f) async {
      f.extraMeters.add({
        ...fresh,
        'item_id': '9',
        'item_name': 'M9',
        'meter_sn': '0029',
      });
      await f.open(t);
      await tap(t, change);
      if (add) await tap(t, 'Add');
      final field = find.byType(TextField).at(1);
      for (final input in ['002', '', '02', '0029', '002 ']) {
        await t.enterText(field, input);
        await t.pumpAndSettle();
        expect(enabled(t, save), input.trim().length >= 3);
      }
      expect(find.text('Selected: M2 · 002'), findsOneWidget);
      await tap(t, save);
      expect(f.writes.single['add_meter_id'], '2');
      expect(f.writes.single['remove_meter_id'], add ? isNull : '1');
    });
  }

  check('Pending bill blocks saving', (t, f) async {
    f.pending = true;
    await f.open(t);
    await tap(t, change);
    await tap(t, 'Remove');
    expect(
      find.textContaining('Release or mark the generated'),
      findsOneWidget,
    );
    expect(enabled(t, 'Save removal'), isFalse);
  });
  check('Removal leaves attached empty group', (t, f) async {
    await f.open(t);
    await tap(t, change);
    await tap(t, 'Remove');
    expect(find.text('Add meter (same utility)'), findsNothing);
    expect(find.text('Share (%)'), findsNothing);
    await tap(t, 'Save removal');
    expect(f.writes.single.containsKey('add_meter_id'), isFalse);
    expect(find.text('No active meters since 14 Dec 2026'), findsOneWidget);
    await tap(t, change);
    expect(find.text('Save addition'), findsOneWidget);
  });
  check('Add shows any gap and clears stale selections on mode changes', (
    t,
    f,
  ) async {
    await f.open(t);
    await tap(t, change);
    await choose(t);
    await tap(t, 'Add');
    expect(enabled(t, 'Save addition'), isFalse);
    await t.enterText(find.byType(TextField).at(1), '02');
    await t.pumpAndSettle();
    await tap(t, 'M2 · 002');
    expect(
      find.textContaining('Gap between the previous release on 07 Dec 2026'),
      findsOneWidget,
    );
    await tap(t, 'Save addition');
    expect(
      find.text('$groupName changed on 14 Dec 2026 · M2 added at 100%'),
      findsOneWidget,
    );
    expect(f.writes.single['percentage'], '100');
  });

  check('Server reports uncertain commit and refreshes without resubmitting', (
    t,
    f,
  ) async {
    f.serverUnknown = true;
    await f.open(t);
    await tap(t, change);
    await tap(t, 'Remove');
    await tap(t, 'Save removal');
    expect(f.reads, 2);
    expect(find.textContaining('Save outcome unknown'), findsOneWidget);
    expect(f.writes, hasLength(1));
  });

  check('Add validates percentage and preserves refusal', (t, f) async {
    f.reject = true;
    await f.open(t);
    await tap(t, change);
    await tap(t, 'Add');
    expect(find.text('Remove meter'), findsNothing);
    await t.enterText(find.byType(TextField).at(1), '02');
    await t.pumpAndSettle();
    await tap(t, 'M2 · 002');
    for (final value in ['', '0', '100.01', '1.234', '-1', 'NaN', '33.25']) {
      await t.enterText(find.byType(TextField).last, value);
      await t.pumpAndSettle();
      expect(enabled(t, 'Save addition'), value == '33.25');
    }
    await tap(t, 'Save addition');
    expect(f.writes.single['percentage'], '33.25');
    expect(f.writes.single.containsKey('remove_meter_id'), isFalse);
    expect(find.text(refusal), findsOneWidget);
    expect(find.text('33.25'), findsOneWidget);
    expect(find.text('M2 · 002'), findsOneWidget);
  });
  check('Unknown save requires successful refresh before retry', (t, f) async {
    f.unknown = true;
    await f.open(t);
    await tap(t, change);
    await tap(t, 'Remove');
    await tap(t, 'Save removal');
    expect(f.reads, 2);
    expect(find.text(change), findsNothing);
    f.failRead = false;
    await tap(t, 'Refresh assignments');
    expect(f.reads, 3);
    expect(find.text(change), findsOneWidget);
    expect(find.textContaining('Save outcome unknown'), findsOneWidget);
    expect(f.writes, hasLength(1));
  });
}
