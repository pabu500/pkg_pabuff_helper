@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_tariff.dart';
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
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_create_pag_composite_bill2.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_create_pag_singular_bill2.dart';
import 'package:buff_helper/pag_helper/wgt/datetime/wgt_date_range_picker_monthly.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_meter_reading_form.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_ls_item_flexi.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_finder_field_input.dart';
import 'package:buff_helper/pagrid_helper/comm_helper/local_storage.dart';
import 'package:buff_helper/xt_ui/wdgt/datetime/wgt_date_picker.dart';
import 'package:buff_helper/xt_ui/wdgt/input/wgt_text_field2.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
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

MdlPagUser _makeUser(String projectName) =>
    MdlPagUser(id: 1, username: 'test-user')
      ..loginToken = 'test-token'
      ..selectedRole = MdlPagRole(
        id: 3,
        name: 'billing-operator',
        label: 'Billing',
      )
      ..selectedScope = MdlPagScopeProfile(
        projectProfile: MdlPagProjectProfile(
          id: 1,
          name: projectName,
          label: 'Test project',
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
  'initial_balance_payment_lc_status': 'matched',
  'initial_balance_payment_amount': '0',
};

Map<String, dynamic> _interval(
  String id,
  String meterId,
  String serial, {
  String utility = 'E',
  String start = '2026-01-01',
  String end = '2026-01-16',
  String rate = '0.20',
}) => {
  'interval_id': id,
  'meter_id': meterId,
  'meter_sn': serial,
  'meter_groups': [
    {'id': '4', 'name': 'MG-North', 'label': 'North wing'},
    if (utility == 'W') {'id': '5', 'name': 'MG-East', 'label': 'East wing'},
  ],
  'meter_location': 'Plant room $meterId',
  'unit': utility == 'E' ? 'kWh' : 'm³',
  'utility_type': utility,
  'from_timestamp': '${start}T00:00:00',
  'to_timestamp': '${end}T00:00:00',
  'rate': rate,
};

http.Response _result(String key, Object value) => http.Response(
  jsonEncode({
    'data': {
      'result_key': key,
      'result': {key: value},
    },
  }),
  200,
);

Future<void> _pump(WidgetTester tester, Widget child, {bool dark = false}) async {
  tester.view.physicalSize = const Size(1400, 1700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => PagUserProvider()..setCurrentUser(_user),
      child: MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        // The existing fixed-width date picker overflows with Flutter's wide
        // test font unless the displayed test text is scaled down.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(0.45)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _lookup() => find.widgetWithText(WgtCommButton, 'Get tenant meters');

Finder _fields() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      (widget.decoration?.labelText ?? '').startsWith('usage ('),
);

Future<void> _setMonth(WidgetTester tester, int month, {int index = 0}) async {
  tester
      .widget<WgtPagDateRangePickerMonthly>(
        find.byType(WgtPagDateRangePickerMonthly).at(index),
      )
      .onMonthPicked!(DateTime(2026, month, 1));
  await tester.pump();
}

Future<void> _setManual(WidgetTester tester, {int index = 0}) async {
  final checkboxes = find.descendant(
    of: find.byType(WgtCreatePagSingularBill2).at(index),
    matching: find.byType(Checkbox),
  );
  await tester.tap(checkboxes.last);
  await tester.pump();
}

/// Local browser integration fixture. The billing controls and request builder are real.
Future<void> selectAmrPeriod(WidgetTester tester, int month, {bool dark = false}) async {
  await _pump(tester, WgtCreatePagCompositeBill2(
    key: UniqueKey(), appConfig: _config, pagAppContext: _context, loggedInUser: _user,
  ), dark: dark);
  tester.widget<WgtListSearchItemFlexi>(find.byType(WgtListSearchItemFlexi))
      .onResult!({'item_list': [{..._tenant, 'id': '3', 'lc_status': 'normal', 'tp_id_e': '1'}]});
  await tester.pump();
  await tester.tap(find.text('Add Singular Bill'));
  await tester.pump();
  await _setMonth(tester, month);
  WgtDatePicker picker(String label) => tester.widgetList<WgtDatePicker>(
      find.byType(WgtDatePicker)).singleWhere((w) => w.label == label);
  picker('Set Bill Date').onDateChanged!(DateTime(2026, month+1, 2));
  await tester.pump();
  picker('Set Collection End Date').onDateChanged!(DateTime(2026, month+1, 1));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await iniSharedPref();
  });

  testWidgets('Bill Manager lays out visible filter groups side by side', (tester) async {
    final columns = [
      ('Name', PagFilterGroupType.identity),
      ('Label', PagFilterGroupType.identity),
      ('Cycle', PagFilterGroupType.spec),
      ('Tenant Acc', PagFilterGroupType.join),
    ];
    await _pump(
      tester,
      WgtListSearchItemFlexi(
        appConfig: _config,
        pagAppContext: _context,
        itemKind: PagItemKind.bill,
        listContextType: PagListContextType.info,
        listController: MdlPagListController(
          itemTypeEnum: PagItemKind.bill,
          listColControllerList: [
            for (final (label, group) in columns)
              MdlListColController(
                colKey: label,
                filterLabel: label,
                filterGroupType: group,
                pinned: true,
                showFilter: true,
              ),
          ],
        ),
        prefKey: 'bill_manager',
      ),
    );
    for (final width in [1400.0, 1046.0]) {
      tester.view.physicalSize = Size(width, 1700);
      await tester.pumpAndSettle();
      Rect field(String label) => tester.getRect(find.byWidgetPredicate(
        (w) => w is WgtPagFinderFieldInput && w.labelText == label,
      ));
      final name = field('Name');
      final cycle = field('Cycle');
      final tenant = field('Tenant Acc');
      expect(field('Label').top, greaterThan(name.top));
      expect(cycle.left, greaterThan(name.right));
      expect(tenant.left, greaterThan(cycle.right));
      expect((tenant.top - name.top).abs(), lessThan(5));
    }
  });

  testWidgets('tariff finder reserves space for search at each width', (tester) async {
    final controller = MdlPagListController(
      itemTypeEnum: PagTariff.tariffPackage,
      listColControllerList: [
        MdlListColController(
          colKey: 'id',
          colTitle: 'ID',
          filterLabel: 'ID',
          showFilter: true,
          pinned: true,
          filterGroupType: PagFilterGroupType.identity,
          isCompactFilter: true,
        ),
      ],
    );
    for (final width in [1200.0, 840.0, 540.0]) {
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: width,
            child: WgtListSearchItemFlexi(
              appConfig: _config,
              pagAppContext: _context,
              width: width,
              itemKind: PagItemKind.tariff,
              listContextType: PagListContextType.info,
              listController: controller,
              isSingleItemMode: true,
              showList: false,
              prefKey: 'billing_tariff',
            ),
          ),
        ),
      );
      final finder = find.byType(WgtListSearchItemFlexi);
      final search = find.byTooltip('Search');
      expect(search, findsOneWidget);
      expect(tester.getRect(search).right, lessThanOrEqualTo(tester.getRect(finder).right));
      if (width >= 800) {
        await tester.tap(find.byIcon(Icons.unfold_more));
        await tester.pumpAndSettle();
        expect(tester.getRect(search).right, lessThanOrEqualTo(tester.getRect(finder).right));
        await tester.tap(find.byIcon(Icons.unfold_less));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('assigned rates gate readiness and ignore stale checks', (tester) async {
    final pending = <Completer<http.Response>>[];
    final requests = <Map<String, dynamic>>[];
    Map<String, dynamic>? draft;
    const key = 'tariff_package_tariff_rate_info';
    const message = 'Tariff package 74 (E) does not cover 2026-12-01 through 2026-12-15.';
    await http.runWithClient(() async {
      await _pump(tester, WgtCreatePagSingularBill2(
        appConfig: _config,
        appContext: _context,
        loggedInUser: _user,
        tenantInfo: const {..._tenant, 'tp_id_e': '74'},
        fromDateTime: null,
        toDateTime: null,
        singularBillKey: UniqueKey(),
        onChanged: (_, value) => draft = value,
      ));
      final picker = tester.widget<WgtPagDateRangePickerMonthly>(
        find.byType(WgtPagDateRangePickerMonthly),
      );
      void select(int day) => picker.onRangeSet(DateTime(2026, 12), DateTime(2026, 12, day));
      select(14);
      await tester.pump();
      select(15);
      await tester.pump();
      expect(draft!['is_ready'], false);
      expect(requests.last['check_billing_coverage'], true);
      expect(requests.last['tariff_package_id'], '74');
      expect(requests.last['to_timestamp'], DateTime(2026, 12, 16).toString());
      pending[1].complete(_result(key, {'covered': false, 'message': message}));
      await tester.pumpAndSettle();
      pending[0].complete(_result(key, {'covered': true}));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(draft!['is_ready'], false);
      select(14);
      await tester.pump();
      pending[2].complete(http.Response('unavailable', 503));
      await tester.pumpAndSettle();
      expect(draft!['is_ready'], false);
      await tester.tap(find.text('Retry tariff check'));
      await tester.pump();
      pending[3].complete(_result(key, {'covered': true}));
      await tester.pumpAndSettle();
      expect(draft!['is_ready'], true);
      expect(find.text(message), findsNothing);

      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      expect(draft!['is_ready'], false);
      final selector = tester.widgetList<WgtListSearchItemFlexi>(
        find.byType(WgtListSearchItemFlexi),
      ).first;
      selector.onResult!({
        'item_list': [
          {'id': '75', 'meter_type': 'E', 'name': 'Cycle', 'tpt_cat': 'system_cycle'},
        ],
      });
      await tester.pump();
      expect(draft!['is_ready'], false);
      expect(requests.last['tariff_package_id'], '75');
      pending.last.complete(_result(key, {'covered': true}));
      await tester.pumpAndSettle();
      expect(find.text('Cycle rates verified'), findsOneWidget);
      expect(draft!['is_ready'], true);
    }, () => MockClient((request) async {
      requests.add(jsonDecode(request.body)['request']);
      final response = Completer<http.Response>();
      pending.add(response);
      return response.future;
    }));
  });

  testWidgets('an empty billing range opens with ordered calendar dates', (tester) async {
    await _pump(
      tester,
      WgtCreatePagSingularBill2(
        appConfig: _config,
        appContext: _context,
        loggedInUser: _user,
        tenantInfo: _tenant,
        fromDateTime: null,
        toDateTime: null,
        singularBillKey: UniqueKey(),
      ),
    );

    await tester.tap(find.byTooltip('Select Date Range'));
    await tester.pumpAndSettle();
    final calendar = tester.widget<CalendarDatePicker2>(
      find.byType(CalendarDatePicker2),
    );
    expect(calendar.value, hasLength(2));
    expect(calendar.value.first, calendar.value.last);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restored billing ranges display the last included day', (tester) async {
    for (final start in [DateTime(2026, 8, 15), DateTime(2026, 9, 14)]) {
      final end = DateTime(2026, 9, 15);
      await _pump(
        tester,
        WgtCreatePagSingularBill2(
          key: UniqueKey(),
          appConfig: _config,
          appContext: _context,
          loggedInUser: _user,
          tenantInfo: _tenant,
          fromDateTime: start,
          toDateTime: end,
          singularBillKey: UniqueKey(),
        ),
      );
      final pickerLabels = tester.widgetList<SelectableText>(find.descendant(
        of: find.byType(WgtPagDateRangePickerMonthly),
        matching: find.byType(SelectableText),
      ));
      expect(pickerLabels.last.textSpan!.toPlainText(), contains('2026-09-14'));
      expect(
        find.text(start.month == 8 ? '15 Aug–14 Sep 2026 (31 days)' : '14 Sep 2026 (1 day)'),
        findsOneWidget,
      );
    }
  });

  testWidgets('other Gen3 projects still submit the legacy utility amount', (
    tester,
  ) async {
    Map<String, dynamic>? draft;
    await _pump(
      tester,
      WgtCreatePagSingularBill2(
        appConfig: _config,
        appContext: _context,
        loggedInUser: _makeUser('another_project'),
        tenantInfo: _tenant,
        fromDateTime: null,
        toDateTime: null,
        singularBillKey: UniqueKey(),
        onChanged: (_, value) => draft = value,
      ),
    );
    await _setMonth(tester, 1);
    await _setManual(tester);
    expect(_lookup(), findsNothing);
    expect(find.text('Get Auto Usage Hint'), findsOneWidget);
    final electric = find.widgetWithText(TextField, 'Manual E Usage (kWh)');
    await tester.enterText(electric, '0');
    await tester.pump();
    expect(draft!['is_ready'], true);
    expect(draft!['manual_usage_e'], 0);
    expect(draft!.containsKey('manual_meter_usage'), false);
    await tester.enterText(
      find.widgetWithText(TextField, 'Manual W Usage (Cu M)'),
      '1',
    );
    await tester.pump();
    expect(draft!['is_ready'], false);
  });

  testWidgets('duration shows included dates and preserves the billing cutoff', (
    tester,
  ) async {
    Map<String, dynamic>? draft;
    await _pump(
      tester,
      WgtCreatePagSingularBill2(
        appConfig: _config,
        appContext: _context,
        loggedInUser: _user,
        tenantInfo: _tenant,
        fromDateTime: null,
        toDateTime: null,
        singularBillKey: UniqueKey(),
        onChanged: (_, value) => draft = value,
      ),
    );
    final picker = tester.widget<WgtPagDateRangePickerMonthly>(
      find.byType(WgtPagDateRangePickerMonthly),
    );
    picker.onRangeSet(DateTime(2026, 8, 15), DateTime(2026, 9, 14));
    await tester.pump();
    expect(find.text('15 Aug–14 Sep 2026 (31 days)'), findsOneWidget);
    expect(draft!['to_timestamp'], DateTime(2026, 9, 15).toString());

    picker.onRangeSet(DateTime(2026, 12, 31), DateTime(2026, 12, 31));
    await tester.pump();
    expect(find.text('31 Dec 2026 (1 day)'), findsOneWidget);
    expect(draft!['to_timestamp'], DateTime(2027, 1, 1).toString());

    picker.onMonthPicked!(DateTime(2028, 2));
    await tester.pump();
    expect(find.text('1 Feb–29 Feb 2028 (29 days)'), findsOneWidget);
    expect(draft!['to_timestamp'], DateTime(2028, 3, 1).toString());
  });

  testWidgets('Change meters opens manual billing for the affected tenant', (tester) async {
    await http.runWithClient(
      () async {
        await _pump(
          tester,
          WgtCreatePagCompositeBill2(
            appConfig: _config,
            pagAppContext: _context,
            loggedInUser: _user,
            manualTenant: _tenant,
          ),
        );
        final finder = tester.widget<WgtListSearchItemFlexi>(
          find.byType(WgtListSearchItemFlexi),
        );
        expect(finder.loadOnInit, isTrue);
        expect(finder.initialFilterMap, {'id': '7', 'name': 'test-tenant'});
        finder.onResult!({
          'item_list': [
            {..._tenant, 'id': '77'},
            _tenant,
          ],
        });
        await tester.pump();
        await tester.tap(find.text('Add Singular Bill'));
        await tester.pump();
        final period = tester.widget<WgtCreatePagSingularBill2>(
          find.byType(WgtCreatePagSingularBill2),
        );
        expect(period.tenantInfo['id'], '7');
        await _setMonth(tester, 1);
        expect(_lookup(), findsOneWidget);
      },
      () => MockClient((request) async =>
          _result('payment_hold_access', {'is_authorized': false})),
    );
  });

  testWidgets('refused auto and manual bills recover without a tenant search', (tester) async {
    var writes = 0;
    var lookups = 0;
    final submitted = <Map>[];
    const autoError = "group's meters changed. Generate this period with manual meter billing.";
    const manualError = 'A bill already exists for this tenant and period';
    const internalErrors = [
      'ERROR: column "x" does not exist',
      'Cannot invoke "String.trim()" because "value" is null',
      'Failed to insert bill meter group: duplicate key',
    ];
    Finder generate() => find.widgetWithText(WgtCommButton, 'Generate Bill');
    WgtCommButton button() => tester.widget<WgtCommButton>(generate());
    Future<void> dismiss(String message) async {
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsWidgets);
      expect(find.textContaining('m:'), findsNothing);
      Navigator.of(tester.element(find.text('Error').last)).pop();
      await tester.pumpAndSettle();
    }

    await http.runWithClient(() async {
      await _pump(tester, WgtCreatePagCompositeBill2(
        appConfig: _config, pagAppContext: _context, loggedInUser: _user,
      ));
      tester.widget<WgtListSearchItemFlexi>(find.byType(WgtListSearchItemFlexi))
          .onResult!({'item_list': [{..._tenant, 'tp_id_e': '74'}]});
      await tester.pump();
      await tester.tap(find.text('Add Singular Bill'));
      await tester.pump();
      await _setMonth(tester, 1);
      WgtDatePicker picker(String label) => tester.widgetList<WgtDatePicker>(
          find.byType(WgtDatePicker)).singleWhere((w) => w.label == label);
      picker('Set Bill Date').onDateChanged!(DateTime(2026, 2, 2));
      await tester.pump();
      picker('Set Collection End Date').onDateChanged!(DateTime(2026, 2, 28));
      await tester.pump();
      expect(button().enabled, isTrue);
      for (final error in internalErrors) {
        await button().onPressed!();
        await dismiss('Error generating bill');
        expect(find.textContaining(error), findsNothing);
        expect(button().enabled, isTrue);
        expect(picker('Set Bill Date').initialDate, DateTime(2026, 2, 2));
      }
      final submit = button().onPressed!;
      submit();
      submit();
      await dismiss(autoError);
      expect(writes, 1);
      expect(button().enabled, isTrue);
      expect(picker('Set Bill Date').initialDate, DateTime(2026, 2, 2));

      await _setManual(tester);
      expect(find.textContaining(autoError), findsNothing);
      await tester.tap(_lookup());
      await tester.pumpAndSettle();
      await tester.enterText(_fields().first, '14');
      await tester.enterText(_fields().last, '17');
      await tester.pump();
      expect(button().enabled, isTrue);
      final manualSubmit = button().onPressed!;
      manualSubmit();
      await dismiss(manualError);
      expect(button().enabled, isFalse);
      expect(_fields(), findsNothing);
      await manualSubmit();
      expect(writes, 2);
      await tester.tap(_lookup());
      await tester.pumpAndSettle();
      expect(find.textContaining(manualError), findsNothing);
      expect(lookups, 2);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('17'), findsNothing);
      expect(button().enabled, isFalse);
      await tester.enterText(_fields().last, '19');
      await tester.pump();
      expect(picker('Set Collection End Date').initialDate, DateTime(2026, 2, 28));
      expect(button().enabled, isTrue);
      await button().onPressed!();
      await tester.pumpAndSettle();
      expect(writes, 3);
      expect(find.text('retry-bill'), findsOneWidget);
      expect(submitted.last['manual_meter_usage'], [
        {'interval_id': 'same', 'quantity': 14},
        {'interval_id': 'new', 'quantity': 19},
      ]);
    }, () => MockClient((request) async {
      switch (request.url.pathSegments.last) {
        case 'get_tariff_package_tariff_rate_info':
          return _result('tariff_package_tariff_rate_info', {'covered': true});
        case 'get_payment_hold_access':
          return _result('payment_hold_access', {'is_authorized': false});
        case 'get_manual_meter_intervals':
          lookups++;
          return _result('manual_meter_intervals', [
            _interval('same', '1', 'EM-1'),
            _interval(lookups == 1 ? 'old' : 'new', '2', 'EM-2'),
          ]);
        case 'gen_bill':
          submitted.add(jsonDecode(request.body)['request']);
          if (submitted.length <= internalErrors.length) {
            final error = internalErrors[submitted.length - 1];
            return http.Response(jsonEncode({'error': {'message': error}}), 409);
          }
          writes++;
          if (writes == 3) return _result('bill_info', {'bill_name': 'retry-bill'});
          return http.Response(jsonEncode({
            'error': {'message': writes == 1 ? 'm:$autoError' : 'm:$manualError'},
          }), 409);
        default:
          fail('Unexpected request: ${request.url.path}');
      }
    }));
  });

  testWidgets('Gen3 posts all required meter intervals once at bill level', (
    tester,
  ) async {
    Map<String, dynamic>? generation;
    await http.runWithClient(
      () async {
        await _pump(
          tester,
          WgtCreatePagCompositeBill2(
            appConfig: _config,
            pagAppContext: _context,
            loggedInUser: _user,
          ),
        );
        tester
            .widget<WgtListSearchItemFlexi>(find.byType(WgtListSearchItemFlexi))
            .onResult!({
          'item_list': [_tenant],
        });
        await tester.pump();
        await tester.tap(find.text('Add Singular Bill'));
        await tester.pump();
        await _setMonth(tester, 1);
        expect(_lookup(), findsNothing);
        await _setManual(tester);
        await tester.tap(_lookup());
        await tester.pumpAndSettle();

        expect(find.text('EM-1'), findsOneWidget);
        expect(find.text('WM-2'), findsOneWidget);
        expect(find.text('MG-North'), findsOneWidget);
        expect(find.text('MG-North / MG-East'), findsOneWidget);
        expect(_fields(), findsNWidgets(3));
        expect(tester.getSize(find.byType(MeterGroupCard).first).width, 395);
        expect(tester.getSize(_fields().first).width, lessThan(395));
        expect(find.textContaining('Rate: 0.30 per kWh'), findsOneWidget);
        expect(find.text('Required'), findsNothing);
        expect(find.text('Set Bill Date'), findsNothing);
        await tester.tap(_fields().first);
        await tester.tap(_fields().last);
        await tester.pump();
        expect(find.text('Required'), findsOneWidget);
        await tester.enterText(_fields().at(0), '40');
        await tester.enterText(_fields().at(1), '60');
        await tester.enterText(_fields().at(2), 'NaN');
        await tester.tap(_fields().first);
        await tester.pump();
        expect(
          find.text('Enter a finite number greater than or equal to 0'),
          findsOneWidget,
        );
        expect(find.text('Set Bill Date'), findsNothing);
        await tester.enterText(_fields().at(2), '0');
        await tester.pump();
        final waterInput = find.byWidgetPredicate(
          (widget) => widget is WgtTextField && widget.labelText == 'usage (m³)',
        );
        expect(waterInput, findsOneWidget);
        await tester.tap(find.descendant(
          of: waterInput,
          matching: find.byIcon(Icons.clear),
        ));
        await tester.pump();
        expect(find.text('Set Bill Date'), findsNothing);
        await tester.enterText(_fields().at(2), '0');
        await tester.pump();

        final pickers = tester.widgetList<WgtDatePicker>(
          find.byType(WgtDatePicker),
        );
        pickers.singleWhere((w) => w.label == 'Set Bill Date').onDateChanged!(
          DateTime(2026, 2, 2),
        );
        await tester.pump();
        tester
            .widgetList<WgtDatePicker>(find.byType(WgtDatePicker))
            .singleWhere((w) => w.label == 'Set Collection End Date')
            .onDateChanged!(DateTime(2026, 2, 28));
        await tester.pump();
        await tester.ensureVisible(find.text('Generate Bill'));
        await tester.tap(find.text('Generate Bill'));
        await tester.pumpAndSettle();
      },
      () => MockClient((request) async {
        final payload = jsonDecode(request.body)['request'];
        switch (request.url.path.split('/').last) {
          case 'get_payment_hold_access':
            return _result('payment_hold_access', {'is_authorized': false});
          case 'get_manual_meter_intervals':
            expect(request.headers['Authorization'], 'Bearer test-token');
            expect(jsonDecode(request.body)['svcClaimDto']['role_id'], 3);
            expect(payload['tenant_id'], '7');
            expect(payload['scope']['project_name'], 'cw_p2');
            expect(payload['singular_bill_info_list'], [
              {
                'from_timestamp': DateTime(2026, 1, 1).toString(),
                'to_timestamp': DateTime(2026, 2, 1).toString(),
                'use_assigned_tps': 'true',
                'use_auto_usage': 'false',
              },
            ]);
            return _result('manual_meter_intervals', [
              _interval('e-early', '1', 'EM-1'),
              _interval(
                'e-late',
                '1',
                'EM-1',
                start: '2026-01-16',
                end: '2026-02-01',
                rate: '0.30',
              ),
              _interval('w', '2', 'WM-2', utility: 'W'),
            ]);
          case 'gen_bill':
            expect(request.headers['Authorization'], 'Bearer test-token');
            expect(jsonDecode(request.body)['svcClaimDto']['role_id'], 3);
            generation = Map<String, dynamic>.from(payload);
            return _result('bill_info', {'bill_name': 'test-bill'});
          default:
            fail('Unexpected HTTP request: ${request.url.path}');
        }
      }),
    );
    expect(generation?['manual_meter_usage'], [
      {'interval_id': 'e-early', 'quantity': 40},
      {'interval_id': 'e-late', 'quantity': 60},
      {'interval_id': 'w', 'quantity': 0},
    ]);
    final periods = generation!['singular_bill_info_list'] as List;
    expect(periods.single['use_auto_usage'], 'false');
    expect(periods.single.keys, isNot(contains('manual_meter_usage')));
  });

  testWidgets('legacy starts require a fresh lookup and stay manual only', (tester) async {
    Map<String, dynamic>? draft;
    var calls = 0;
    await http.runWithClient(() async {
      await _pump(tester, WgtCreatePagSingularBill2(
        appConfig: _config,
        appContext: _context,
        loggedInUser: _user,
        tenantInfo: _tenant,
        fromDateTime: null,
        toDateTime: null,
        singularBillKey: UniqueKey(),
        onChanged: (_, value) => draft = value,
      ));
      await _setMonth(tester, 1);
      await _setManual(tester);
      await tester.tap(_lookup());
      await tester.pumpAndSettle();
      expect(_fields(), findsNothing);
      expect(draft!['is_ready'], false);
      final start = find.descendant(
        of: find.byKey(const ValueKey('assignment-start-2369')),
        matching: find.byType(TextField),
      );
      final decoration = tester.widget<TextField>(start).decoration!;
      expect(decoration.labelText, 'Meter assignment start – 209146318');
      expect(decoration.hintText, 'YYYY-MM-DD HH:mm');
      expect(find.textContaining('2026-11-01 00:00'), findsOneWidget);
      expect(find.textContaining('This is not the meter reading.'), findsOneWidget);
      expect(find.textContaining('will not update historical records'), findsOneWidget);
      expect(find.textContaining('click Get tenant meters again'), findsOneWidget);
      await tester.enterText(start, '2026-02-30 00:00');
      await tester.tap(_lookup());
      await tester.pump();
      expect(calls, 1);
      await tester.enterText(start, '2026-01-04 12:00');
      await tester.tap(_lookup());
      await tester.pumpAndSettle();
      await tester.enterText(_fields(), '42');
      await tester.pump();
      expect(draft!['is_ready'], true);
      expect(draft!['manual_assignment_starts'], {'2369': '2026-01-04 12:00'});
      await tester.enterText(start, '2026-01-05 12:00');
      await tester.pump();
      expect(_fields(), findsNothing);
      expect(draft!['is_ready'], false);
      await _setManual(tester);
      expect(draft!.containsKey('manual_assignment_starts'), false);
    }, () => MockClient((request) async {
      final period = jsonDecode(request.body)['request']['singular_bill_info_list'][0];
      if (++calls == 1) {
        return _result('manual_meter_intervals', [
          {'meter_id': '2369', 'meter_sn': '209146318', 'requires_assignment_start': 'true'},
        ]);
      }
      expect(period['manual_assignment_starts'], {'2369': '2026-01-04 12:00'});
      return _result('manual_meter_intervals', [
        _interval('new', '2369', '209146318', start: '2026-01-04'),
      ]);
    }));
  });

  testWidgets(
    'period and tariff changes discard loaded values and late lookups',
    (tester) async {
      final pending = <Completer<http.Response>>[];
      final requests = <Map<String, dynamic>>[];
      Map<String, dynamic>? draft;
      await http.runWithClient(
        () async {
          await _pump(
            tester,
            WgtCreatePagSingularBill2(
              appConfig: _config,
              appContext: _context,
              loggedInUser: _user,
              tenantInfo: _tenant,
              fromDateTime: null,
              toDateTime: null,
              singularBillKey: UniqueKey(),
              onChanged: (_, value) => draft = value,
            ),
          );
          await _setMonth(tester, 1);
          await _setManual(tester);
          await tester.tap(_lookup());
          await tester.pump();
          await _setMonth(tester, 2);
          await tester.tap(_lookup());
          await tester.pump();
          pending[0].complete(
            _result('manual_meter_intervals', [
              _interval('old', '1', 'Old meter'),
            ]),
          );
          await tester.pump();
          expect(find.textContaining('Old meter'), findsNothing);
          expect(draft!['is_ready'], false);
          pending[1].complete(
            _result('manual_meter_intervals', [
              _interval('current', '1', 'Current meter'),
            ]),
          );
          await tester.pumpAndSettle();
          await tester.enterText(_fields(), '5');
          await tester.pump();
          expect(draft!['is_ready'], true);

          // Switching to explicit tariffs clears the field and requires a new lookup.
          await tester.tap(find.byType(Checkbox).first);
          await tester.pump();
          expect(_fields(), findsNothing);
          expect(draft!.containsKey('manual_meter_usage'), false);
          expect(tester.widget<WgtCommButton>(_lookup()).enabled, isFalse);
          tester
              .widgetList<WgtListSearchItemFlexi>(
                find.byType(WgtListSearchItemFlexi),
              )
              .firstWhere(
                (w) =>
                    w.itemKind == PagItemKind.tariff &&
                    w.initialFilterMap['meter_type'] == 'E',
              )
              .onResult!({
            'item_list': [
              {'meter_type': 'E', 'id': 99},
            ],
          });
          await tester.pump();
          await tester.tap(_lookup());
          await tester.pump();
          expect(requests.last['tariff_package_e'], {'id': '99'});
          expect(requests.last['use_assigned_tps'], 'false');
          pending[2].complete(
            _result('manual_meter_intervals', [
              _interval('new-rate', '1', 'Current meter'),
            ]),
          );
          await tester.pumpAndSettle();
          expect(find.text('Required'), findsNothing);
          expect(draft!['is_ready'], false);
          await _setManual(tester);
          expect(_lookup(), findsNothing);
          expect(draft!.containsKey('manual_meter_usage'), false);
        },
        () => MockClient((request) async {
          expect(request.url.path, '/ems/billing/get_manual_meter_intervals');
          requests.add(
            Map<String, dynamic>.from(
              jsonDecode(request.body)['request']['singular_bill_info_list'][0],
            ),
          );
          final completer = Completer<http.Response>();
          pending.add(completer);
          return completer.future;
        }),
      );
    },
  );
}
