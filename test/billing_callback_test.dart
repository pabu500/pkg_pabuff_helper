@TestOn('browser')
library;

import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_role.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_context.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/provider/pag_user_provider.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_create_pag_composite_bill.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_ls_item_flexi.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/wgt_pag_composite_bill_view.dart';
import 'package:buff_helper/pagrid_helper/comm_helper/local_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _config = MdlPagAppConfig(
  portalType: PagPortalType.pagConsole,
  lazyLoadScope: '',
  loadDashboard: false,
  userSvcEnv: 'dev',
  oreSvcEnv: 'dev',
  activePortalPagProjectScopeList: [],
);
final _context = MdlPagAppContext(
  name: 'ems',
  label: 'EMS',
  shortLabel: 'EMS',
  route: '/ems',
  appContextType: PagAppContextType.ems,
);
final _user = _makeUser('cw_p2');

MdlPagUser _makeUser(
  String projectName,
) => MdlPagUser(id: 1, username: 'tester')
  ..loginToken = 'e30.eyJzdWIiOiJ0ZXN0ZXIiLCJleHAiOjQxMDI0NDQ4MDB9.signature'
  ..selectedRole = MdlPagRole(id: 3, name: 'billing-operator', label: 'Billing')
  ..selectedScope = MdlPagScopeProfile(
    projectProfile: MdlPagProjectProfile(
      id: 1,
      name: projectName,
      label: 'Test project',
      assetFolder: 'test',
      timezone: 8,
      portalProjectScope: PagPortalProjectScope.values.first,
      appContextConfigList: [],
      deviceTypeInfoList: [
        {
          'meter': {'type_tag_str': 'E,W'},
        },
      ],
    ),
  );
const _tenant = {
  'id': '7',
  'tenant_name': 'test-tenant',
  'name': 'test-tenant',
  'label': 'Test Tenant',
  'lc_status': 'active',
  'initial_balance_payment_lc_status': 'released',
  'initial_balance_payment_amount': '-10',
};

// Exercise both implementations by running with billingGen=2 and billingGen=3.
class _BillingApi {
  final writes = <String>[];
  int listReads = 0;
  String status = 'generated';
  bool reject = false;

  http.Response _result(String key, Object value) => http.Response(
    jsonEncode({
      'success': true,
      'data': {
        'result_key': key,
        'result': {key: value},
      },
    }),
    200,
  );

  Future<http.Response> respond(http.Request request) async {
    final action = request.url.pathSegments.last;
    switch (action) {
      case 'get_payment_hold_access':
        return _result('payment_hold_access', {'is_authorized': false});
      case 'get_item_list2':
        listReads++;
        return _result('item_list_result', {
          'item_list': [
            {'id': '42', 'name': 'bill-42-$status', 'lc_status': status},
          ],
          'count': 1,
        });
      case 'get_bill':
        return _result('bill_info', {
          'billing_rec_id': '42',
          'billing_rec_name': 'bill-42',
          'tenant_name': 'tenant',
          'tenant_label': 'Tenant',
          'lc_status': status,
          'gen_type': 'initial_balance',
          'from_timestamp': '2026-01-01 00:00:00',
          'to_timestamp': '2026-02-01 00:00:00',
        });
      case 'gen_bill':
      case 'update_bill_lc_status':
        final generate = action == 'gen_bill';
        final target = generate
            ? 'generated'
            : jsonDecode(request.body)['request']['target_lc_status'] as String;
        writes.add(target);
        if (reject) {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {'message': 'Billing rejected.'},
            }),
            generate ? 409 : 200,
          );
        }
        status = target;
        return generate
            ? _result('bill_info', {
                'billing_rec_id': '42',
                'bill_name': 'bill-42',
              })
            : _result('update_bill_lc_status_result', {
                'billing_rec_id': '42',
                'lc_status': status,
                if (status == 'released') 'audit_label': 'audit-42',
              });
      default:
        fail('Unexpected HTTP request: $action');
    }
  }
}

Future<void> _openSheet(
  WidgetTester tester,
  ValueNotifier<int> version,
  String action, {
  bool failingCallback = false,
}) async {
  tester.view.physicalSize = const Size(1400, 1700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => PagUserProvider()..setCurrentUser(_user),
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              // Fit the fixed-width bill column with Flutter's wide test font.
              .copyWith(textScaler: const TextScaler.linear(0.30)),
          child: child!,
        ),
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: version,
            builder: (_, value, _) => WgtListSearchItemFlexi(
              key: ValueKey(value),
              appConfig: _config,
              pagAppContext: _context,
              itemKind: PagItemKind.bill,
              itemTypeEnum: PagItemKind.bill,
              listContextType: PagListContextType.info,
              listController: MdlPagListController(
                itemTypeEnum: PagItemKind.bill,
                listColControllerList: [
                  MdlListColController(
                    colKey: 'name',
                    colTitle: 'Name',
                    showColumn: true,
                    colWidth: 200,
                  ),
                ],
              ),
              prefKey: 'bill_manager',
              isCreatableByAcl: true,
              createItemBuilder: !failingCallback
                  ? null
                  : (notify) => action == 'generated'
                        ? WgtCreatePagCompositeBill(
                            appConfig: _config,
                            pagAppContext: _context,
                            loggedInUser: _user,
                            onCreated: () {
                              notify();
                              throw StateError('Creation listener failed');
                            },
                          )
                        : WgtPagCompositeBillView(
                            appConfig: _config,
                            loggedInUser: _user,
                            billingRecIndexStr: '42',
                            defaultBillLcStatusStr: 'generated',
                            listContextType: PagListContextType.info,
                            onUpdate: () async {
                              notify();
                              await Future<void>.value();
                              throw StateError('Status listener failed');
                            },
                          ),
              loadOnInit: action != 'generated' && value == 0,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final original = tester.state(find.byType(WgtListSearchItemFlexi));
  await tester.tap(
    find
        .byIcon(
          action == 'generated' || failingCallback
              ? Icons.add
              : Symbols.request_quote,
        )
        .first,
  );
  await tester.pumpAndSettle();
  if (!failingCallback) {
    version.value++;
    await tester.pumpAndSettle();
    expect(original.mounted, isFalse);
  }
  expect(find.byType(BottomSheet), findsOneWidget);
}

Future<void> _submit(WidgetTester tester, String action) async {
  if (action == 'generated') {
    final tenantFinder = find.byWidgetPredicate(
      (w) => w is WgtListSearchItemFlexi && w.itemKind == PagItemKind.tenant,
    );
    tester.widget<WgtListSearchItemFlexi>(tenantFinder).onResult!({
      'item_list': [_tenant],
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Bill'));
  } else {
    await tester.tap(find.text(action == 'pv' ? 'Pv' : 'Rl'));
    await tester.pump();
    await tester.tap(find.text('Commit'));
    if (action == 'released') {
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'release');
      await tester.enterText(fields.last, 'bill-42');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await iniSharedPref();
  });

  for (final action in ['generated', 'pv', 'released']) {
    for (final scenario in [
      'replaced list',
      'rejected request',
      if (action != 'released') 'throwing listener',
    ]) {
      testWidgets('$action with $scenario', (tester) async {
        final reject = scenario == 'rejected request';
        final version = ValueNotifier(0);
        addTearDown(version.dispose);
        final api = _BillingApi()
          ..status = action == 'released' ? 'pv' : 'generated'
          ..reject = reject;
        await http.runWithClient(() async {
          await _openSheet(
            tester,
            version,
            action,
            failingCallback: scenario == 'throwing listener',
          );
          final reads = api.listReads;
          await _submit(tester, action);
          expect(api.writes, [action]);
          expect(tester.takeException(), isNull);
          expect(api.listReads, reads);
          if (reject) {
            expect(find.textContaining('Billing rejected'), findsWidgets);
            Navigator.of(
              tester.element(find.textContaining('Billing rejected').last),
            ).pop();
            await tester.pumpAndSettle();
          } else {
            expect(find.textContaining('Error generating bill'), findsNothing);
            expect(
              find.textContaining('Error committing LC status'),
              findsNothing,
            );
            expect(find.text('Error'), findsNothing);
            if (action == 'generated') {
              expect(find.text('Bill generated: '), findsOneWidget);
              expect(find.text('bill-42'), findsOneWidget);
            } else {
              expect(find.text('Commit'), findsNothing);
              expect(
                tester
                    .widget<Text>(find.text(action == 'pv' ? 'Pv' : 'Rl'))
                    .style!
                    .fontWeight,
                FontWeight.bold,
              );
            }
          }
          Navigator.of(tester.element(find.byType(BottomSheet))).pop();
          await tester.pumpAndSettle();
          expect(api.writes, [action]);
          expect(api.listReads, reads + (reject ? 0 : 1));
          if (!reject) expect(find.text('bill-42-$action'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => MockClient(api.respond));
      });
    }
  }
}
