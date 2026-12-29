import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:buff_helper/pag_helper/comm/comm_ex.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_project_profile.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_scope_profile.dart';
import 'package:buff_helper/pag_helper/model/scope/mdl_pag_site_group_profile.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:buff_helper/pag_helper/wgt/datetime/wgt_date_range_picker_monthly.dart';
import 'package:buff_helper/pag_helper/wgt/job/wgt_job_type_op_panel3.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_pag_item_finder_flexi.dart';
import 'package:buff_helper/pag_helper/wgt/wgt_comm_button.dart';
import 'package:buff_helper/pagrid_helper/comm_helper/local_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await iniSharedPref();
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final font = File(
      '$sdk/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    );
    await (FontLoader(
      'JobRoboto',
    )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
  });
  test('gateway cooldown uses Retry-After or the task endpoint default', () {
    final gateway = http.Response('Busy', 429, headers: {'Retry-After': '12'});
    expect(JobSubmissionCooldown.fromResponse(gateway).seconds, 12);
    expect(
      JobSubmissionCooldown.fromResponse(http.Response('', 429)).seconds,
      60,
    );
  });

  test('reads seconds and legacy milliseconds without exposed headers', () {
    for (final entry in {
      '1 second': 1,
      '56 seconds': 56,
      '55921 milliseconds': 56,
    }.entries) {
      final response = http.Response(
        '{"success":false,"error":{"message":"Too many requests. Please wait ${entry.key}."}}',
        429,
      );
      expect(JobSubmissionCooldown.fromResponse(response).seconds, entry.value);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('SLA task retries only after cooldown in $brightness', (
      tester,
    ) async {
      final user = MdlPagUser(id: 1, username: 'tester');
      user.selectedScope = MdlPagScopeProfile(
        projectProfile: MdlPagProjectProfile(
          id: 12,
          name: 'cw_p2',
          label: 'CW',
          portalProjectScope: PagPortalProjectScope.values.first,
          timezone: 8,
          appContextConfigList: [],
          siteGroupProfileList: [
            MdlPagSiteGroupProfile(
              id: 70,
              name: 'sla',
              label: 'SLA',
              siteProfileList: [],
            ),
          ],
        ),
      );
      final requests = <Map>[];
      final first = Completer<http.Response>();
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness, fontFamily: 'JobRoboto'),
              home: Scaffold(
                body: WgtJobTypeOpPanel3(
                  loggedInUser: user,
                  appConfig: MdlPagAppConfig(
                    portalType: PagPortalType.pagConsole,
                    lazyLoadScope: '',
                    loadDashboard: false,
                    userSvcEnv: 'dev',
                    oreSvcEnv: 'dev',
                    activePortalPagProjectScopeList: [],
                  ),
                  jobTypeName: 'user-login-log-cw-p2',
                  jobTaskType: 'user-login-log',
                  itemDisplayName: 'User Login History',
                  jobTypeScope: MdlPagScope(
                    projectName: 'cw_p2',
                    projectId: '12',
                  ),
                ),
              ),
            ),
          );
          tester
              .widget<WgtPagItemFinderFlexi>(find.byType(WgtPagItemFinderFlexi))
              .onScopeChanged!(
            user.selectedScope.projectProfile!.siteGroupProfileList.single,
            null,
            null,
            null,
          );
          await tester.pump();
          final button = find.widgetWithText(WgtCommButton, 'Submit Task');
          bool enabled() => tester.widget<WgtCommButton>(button).enabled;
          expect(enabled(), isFalse);
          tester
              .widget<WgtPagDateRangePickerMonthly>(
                find.byType(WgtPagDateRangePickerMonthly),
              )
              .onMonthPicked!(DateTime(2026, 12));
          await tester.pump();
          expect(enabled(), isTrue);
          await tester.tap(button);
          await tester.pump();
          expect(enabled(), isFalse);
          expect(requests, hasLength(1));
          first.complete(
            http.Response(
              '{"success":false,"error":{"message":"Too many requests. Please wait 56 seconds."}}',
              429,
            ),
          );
          await tester.pump();
          expect(find.textContaining('56 seconds'), findsOneWidget);
          await tester.pump(const Duration(seconds: 55));
          expect(enabled(), isFalse);
          expect(find.textContaining('1 second.'), findsOneWidget);
          await tester.pump(const Duration(seconds: 1));
          expect(enabled(), isTrue);
          expect(requests, hasLength(1));
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(requests, hasLength(2));
          expect(requests.last, requests.first);
          expect(requests.last['job_scope']['site_group_id'], '70');
          expect(requests.last['job_scope']['site_id'], isNull);
          expect(
            requests.last['job_request']['to_timestamp'],
            '2027-01-01T00:00:00.000',
          );
          expect(requests.last['job_request']['send_to_all'], 'false');
          expect(find.text('Task submitted successfully'), findsOneWidget);
          expect(enabled(), isFalse);
        },
        () => MockClient((request) async {
          expect(request.url.path, '/job/post_job2');
          requests.add(jsonDecode(request.body)['request']);
          if (requests.length == 1) return first.future;
          return http.Response(
            '{"success":true,"data":{"result_key":"post_job_result","result":{"post_job_result":{"post_job_result":{"success":true,"job_id":2799}}}}}',
            201,
          );
        }),
      );
    });
  }
}
