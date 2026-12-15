import 'dart:io';

import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_bill.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/wgt/ls/tenant_bill_columns.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_pag_edit_commit_list.dart';
import 'package:buff_helper/xt_ui/wdgt/list/evs2_list_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _titles = {
  'detail': 'Bill',
  'audit_label': 'Invoice Number',
  'payment_status': 'P.Status',
  'due_status': 'D.Status',
  'billed_due_date_timestamp': 'Due Date',
  'tenant_account_number': 'Tenant Acc',
  'cycle_str': 'Cycle',
  'from_timestamp': 'From',
  'to_timestamp': 'To',
  'billed_payable_amount': 'Payable',
};

const _bill = {
  'id': '123',
  'lc_status': 'released',
  'audit_label': 'INV-2026-00012',
  'payment_status': 'unpaid',
  'due_status': 'overdue',
  'billed_due_date_timestamp': '2026-08-08 17:30:00',
  'tenant_account_number': 'C123',
  'cycle_str': '2026-07',
  'from_timestamp': '2026-07-01 00:00:00',
  'to_timestamp': '2026-08-01T00:00:00+08:00',
  'billed_payable_amount': '19.95',
  'billed_total_amount': '25.00',
};

List<MdlListColController> _columns([ValueChanged<String>? openBill]) => [
  MdlListColController(
    colKey: 'billed_total_amount',
    colTitle: 'Total',
    colWidth: 80,
  ),
  for (final entry in _titles.entries.toList().reversed)
    MdlListColController(
      colKey: entry.key,
      colTitle: entry.value,
      colWidth: switch (entry.key) {
        'detail' => tenantBillLinkWidth,
        'audit_label' => 180,
        'payment_status' || 'due_status' || 'cycle_str' => 90,
        'from_timestamp' || 'to_timestamp' => 150,
        'billed_payable_amount' => 85,
        _ => 120,
      },
      showSort: entry.key != 'detail',
      colWidgetType: entry.key == 'detail'
          ? PagColWidgetType.CUSTOM
          : entry.key.endsWith('_status')
          ? PagColWidgetType.TAG
          : PagColWidgetType.TEXT,
      getCustomWidget: (row, _) => openBill == null
          ? Text('Open ${row['id']}')
          : tenantBillLink(() => openBill(row['id'])),
    ),
];

Widget _list(
  PagPortalType portal, {
  String status = 'overdue',
  VoidCallback? next,
  ValueChanged<String>? openBill,
  void Function(String, String)? sort,
}) {
  return MaterialApp(
    theme: ThemeData(fontFamily: 'BillTestRoboto'),
    home: Scaffold(
      body: SingleChildScrollView(
        child: WgtPagEditCommitList(
          appConfig: MdlPagAppConfig(
            portalType: portal,
            lazyLoadScope: '',
            loadDashboard: false,
            userSvcEnv: 'dev',
            oreSvcEnv: 'dev',
            activePortalPagProjectScopeList: [],
          ),
          itemKind: PagItemKind.bill,
          itemType: PagItemKind.bill,
          listContextType: PagListContextType.infoTp,
          listPrefix: 'Bill',
          listController: MdlPagListController(
            itemTypeEnum: PagItemKind.bill,
            listColControllerList: _columns(openBill),
          ),
          listItems: [
            {..._bill, 'due_status': status},
          ],
          currentPage: 1,
          totalCount: 2,
          maxRowsPerPage: 1,
          onNextPage: next,
          onSort: sort,
        ),
      ),
    ),
  );
}

void _setScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final font = File(
      '$sdk/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    );
    await (FontLoader(
      'BillTestRoboto',
    )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
  });

  test('due status emits overdue and reads both current and legacy tags', () {
    const overdue = PagBillDueStatus.overDue;
    expect(PagBillDueStatus.byValue('overdue').tag, 'overdue');
    expect(PagBillDueStatus.byTag('overdue'), overdue);
    expect(PagBillDueStatus.byTag('od'), overdue);
  });

  test('respects hidden fields and leaves the source columns intact', () {
    final columns = _columns();
    columns.firstWhere((c) => c.colKey == 'cycle_str').hidden = true;
    expect(
      tenantBillColumns(columns).map((c) => c.colKey),
      _titles.keys.where((key) => key != 'cycle_str'),
    );
    expect(columns.first.colKey, 'billed_total_amount');
    final date = columns.firstWhere((c) => c.colKey == 'from_timestamp');
    expect(tenantBillText(date, null), '');
    expect(tenantBillText(date, '2026-08-08'), '2026-08-08');
    expect(tenantBillText(date, 'not available'), 'not available');
    expect(
      isTenantBillList(
        PagPortalType.pagEmsTp,
        PagItemKind.bill,
        PagListContextType.info,
      ),
      isFalse,
    );
    expect(
      isTenantBillList(
        PagPortalType.pagEmsTp,
        PagItemKind.tenant,
        PagListContextType.infoTp,
      ),
      isFalse,
    );
  });

  for (final width in [1600.0, 1200.0, 360.0]) {
    testWidgets('Tenant Bill shows all ten fields in order at width $width', (
      tester,
    ) async {
      _setScreen(tester, Size(width, 950));
      var next = false;
      String? opened;
      await tester.pumpWidget(
        _list(
          PagPortalType.pagEmsTp,
          next: () => next = true,
          openBill: (id) => opened = id,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('25.00'), findsNothing);
      expect(find.text('od'), findsNothing);
      expect(
        width >= 600
            ? tester
                  .widgetList<Evs2ListText>(find.byType(Evs2ListText))
                  .map((t) => t.originalFullText)
                  .where(_titles.containsValue)
            : tester
                  .widgetList<Text>(find.byType(Text))
                  .map((t) => t.data)
                  .where(_titles.containsValue),
        _titles.values,
      );
      for (final value in [
        'view bill',
        'INV-2026-00012',
        'unpaid',
        'overdue',
        '2026-08-08',
        'C123',
        '2026-07',
        '2026-07-01',
        '2026-08-01',
        '19.95',
      ]) {
        final field = find.text(value);
        expect(field, findsOneWidget);
        expect(tester.getRect(field).right, lessThanOrEqualTo(width));
      }
      final link = find.text('view bill');
      final style = tester.widget<Text>(link).style!;
      expect(style.color, Colors.blue);
      expect(style.decoration, TextDecoration.underline);
      await tester.tap(link);
      expect(opened, '123');
      await tester.tap(find.byIcon(Icons.navigate_next));
      await tester.pumpAndSettle();
      expect(next, isTrue);
    });
  }

  testWidgets('only a narrow screen switches Tenant Bill to cards', (
    tester,
  ) async {
    _setScreen(tester, const Size(1024, 500));
    await tester.pumpWidget(_list(PagPortalType.pagEmsTp));
    for (final size in const [
      Size(1024, 500),
      Size(600, 900),
      Size(599, 900),
      Size(1246, 900),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final narrow = size.width < 600;
      expect(find.byType(Evs2ListText), narrow ? findsNothing : findsWidgets);
      expect(
        find.byTooltip('Sort bills'),
        narrow ? findsOneWidget : findsNothing,
      );
      if (!narrow) {
        final scroller = find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        );
        expect(scroller, findsOneWidget);
        await tester.drag(scroller, const Offset(-800, 0));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('19.95')).right,
          lessThanOrEqualTo(size.width),
        );
      }
    }
  });

  testWidgets('normal status keeps its existing tag', (tester) async {
    await tester.pumpWidget(_list(PagPortalType.pagEmsTp, status: 'normal'));
    expect(find.text('norm'), findsOneWidget);
  });

  testWidgets('phone sorting passes the original date key to the server', (
    tester,
  ) async {
    _setScreen(tester, const Size(360, 800));
    final sorts = <String>[];
    await tester.pumpWidget(
      _list(
        PagPortalType.pagEmsTp,
        sort: (key, order) => sorts.add('$key $order'),
      ),
    );
    for (final direction in ['asc', 'desc']) {
      await tester.tap(find.byTooltip('Sort bills'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('From').last);
      await tester.pumpAndSettle();
      expect(sorts.last, 'from_timestamp $direction');
    }
  });

  testWidgets('console shows overdue and keeps its columns and timestamps', (
    tester,
  ) async {
    _setScreen(tester, const Size(1600, 900));
    await tester.pumpWidget(_list(PagPortalType.pagConsole));
    await tester.pumpAndSettle();
    expect(find.text('25.00'), findsOneWidget);
    expect(find.text('overdue'), findsOneWidget);
    expect(find.text('od'), findsNothing);
    expect(find.text('2026-07-01 00:00:00'), findsOneWidget);
  });
}
