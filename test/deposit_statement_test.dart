@TestOn('browser')
library;

import 'dart:convert';

import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/app/ems/wgt_tenant_deposit.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'deposit statement opens all four forms and previews exact cents',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      FlutterSecureStorage.setMockInitialValues({
        'pag_user_token': 'synthetic',
      });
      addTearDown(() => FlutterSecureStorage.setMockInitialValues({}));
      final user = MdlPagUser(id: 1, username: 'tester')
        ..selectedScope = MdlPagScopeProfile(
          projectProfile: MdlPagProjectProfile(
            id: 1,
            name: 'cw_p2',
            label: 'CW P2',
            portalProjectScope: PagPortalProjectScope.CW_P2,
            timezone: 8,
            appContextConfigList: [],
          ),
        );
      final config = MdlPagAppConfig(
        portalType: PagPortalType.pagConsole,
        lazyLoadScope: '',
        loadDashboard: false,
        userSvcEnv: 'mock',
        oreSvcEnv: 'mock',
        activePortalPagProjectScopeList: [],
      );
      final calls = <String>[];
      final client = MockClient((req) async {
        final action = req.url.pathSegments.last;
        calls.add(action);
        final body = jsonDecode(req.body)['request'];
        expect(body['scope']['project_name'], 'cw_p2');
        expect(body['tenant_id'], '2');
        if (action == 'preview' && body['entry_type'] != 'cancel_contra') {
          expect(body['amount'], '1234.50');
        }
        final view = {
          'can_write': true,
          'lc_status': 'offb',
          'last_id': '42',
          'rows': [
            {'id': '42', 'entry_type': 'contra', 'amount': '-2000'},
          ],
          'today': '2026-12-15',
          'last_date': '2026-12-01',
          'earliest_contra': '2026-12-03',
          'requirement': '1000',
          'balance': '2500',
          'shortfall': '-1500',
          'debt': '2100',
          'contra_limit': '2100',
          'refund_limit': '1500',
          if (calls.length == 1)
            'cancel_reason': '["Payment must be released","Remove the payment applications first"]'
          else
            'cancel_id': '42',
        };
        final preview = {
          'before': '2500',
          'after': '2500',
          'requirement': '1234.50',
          'shortfall': '-1265.50',
        };
        return http.Response(
          jsonEncode({
            'data': {
              'result_key': 'deposit',
              'result': {'deposit': action == 'preview' ? preview : view},
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      // The Review button stays busy while its confirmation is open.
      Future<void> pumpTransition() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
      }

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: WgtTenantDeposit(
                appConfig: config,
                loggedInUser: user,
                tenantInfo: const {
                  'id': '2',
                  'account_number': '123',
                  'name': 'Tenant',
                  'label': 'Shop',
                },
              ),
            ),
          ),
        );
        await pumpTransition();
        expect(find.text('Tenant: 123 (Tenant, Shop)'), findsOneWidget);
        expect(find.text('offb'), findsOneWidget);
        expect(
          find.text(
            'This contra cannot be cancelled.\n'
            '• Payment must be released\n'
            '• Remove the payment applications first',
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('Cancel contra'), findsNothing);
        await tester.tap(find.byTooltip('Refresh'));
        await pumpTransition();
        await tester.tap(find.byTooltip('Cancel contra'));
        await pumpTransition();
        const entryShape = RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5)),
        );
        expect(
          tester.widget<BottomSheet>(find.byType(BottomSheet)).shape,
          entryShape,
        );
        await tester.enterText(find.byType(TextFormField).last, 'Test');
        await tester.tap(find.text('Review'));
        await pumpTransition();
        expect(find.text('Confirm contra cancellation'), findsOneWidget);
        expect(
          find.textContaining('cancel_contra', findRichText: true),
          findsNothing,
        );
        await tester.tap(find.text('Cancel'));
        await pumpTransition();
        await tester.tap(find.text('Close').last);
        await pumpTransition();
        for (final action in [
          'Top-up',
          'Refund',
          'Contra',
          'Set Requirement',
        ]) {
          await tester.tap(find.widgetWithText(WgtCommButton, action));
          await pumpTransition();
          expect(tester.widget<Dialog>(find.byType(Dialog)).shape, entryShape);
          for (final value in ['1,000.00', '2,500.00', '-1,500.00']) {
            expect(
              find.descendant(
                of: find.byType(Dialog),
                matching: find.text(value),
              ),
              findsOneWidget,
            );
          }
          if (action == 'Set Requirement') {
            await tester.enterText(
              find.byType(TextFormField).first,
              '1,234.50',
            );
            await tester.tap(find.text('Review'));
            await pumpTransition();
            expect(
              find.textContaining('Shortfall   -1,265.50'),
              findsOneWidget,
            );
          } else {
            await tester.tap(find.text('Close'));
            await pumpTransition();
          }
        }
        expect(calls, ['get_soa', 'get_soa', 'preview', 'preview']);
      }, () => client);
    },
  );
}
