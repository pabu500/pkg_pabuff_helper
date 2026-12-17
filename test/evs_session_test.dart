@TestOn('browser')
library;

import 'dart:convert';

import 'package:buff_helper/pagrid_helper/pagrid_helper.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web/web.dart' as web;

import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:buff_helper/up_helper/session/evs_session_provider.dart';
import 'package:buff_helper/up_helper/session/login_session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String jwt(String name, int seconds) =>
    "header.${base64Url.encode(utf8.encode(jsonEncode({'sub': name, 'exp': seconds})))}.signature";

void main() {
  test('one-minute margin, subject and malformed login tokens', () {
    bool expired(String? token) => LoginSession(
      'alex',
      token,
      () async {},
      now: () => DateTime.fromMillisecondsSinceEpoch(100000),
    ).expired;
    expect(expired(jwt('alex', 161)), isFalse);
    for (final token in [
      null,
      '',
      'malformed',
      'a.!!!.c',
      jwt('sam', 500),
      jwt('alex', 160),
      jwt('alex', 80),
    ]) {
      expect(expired(token), isTrue);
    }
  });

  test('concurrent triggers notify once, and stale requests cannot end a new session', () async {
    int calls = 0;
    final session = LoginSession('alex', null, () async {
      calls++;
    });
    await Future.wait([session.expire(), session.expire()]);
    await expectLater(
      session.ensure(),
      throwsA(isA<SessionExpiredException>()),
    );
    expect(calls, 1);
    final stale = LoginSession('alex', null, () async {
      calls++;
    });
    stale.dispose();
    await stale.expire();
    expect(calls, 1);
  });

  for (final status in [401, 403, 500]) {
    test('token exchange HTTP $status is never replayed', () async {
      var requests = 0;
      var expired = 0;
      final session = LoginSession(
        'alex',
        jwt('alex', DateTime.now().millisecondsSinceEpoch ~/ 1000 + 300),
        () async {
          expired++;
        },
      );
      LoginSession.current = session;
      addTearDown(session.dispose);
      final config = PaGridAppConfig(
        loadDashboard: true,
        useDevOresvc: false,
        useDevUsersvc: false,
        destPortal: DestPortal.evs2op,
        activePortalProjectScope: ProjectScope.EVS2_NTU,
        activePortalPagProjectScope: PagProjectScope.NONE,
      );
      await http.runWithClient(
        () async {
          await expectLater(
            applySvcToken(config, SvcClaim(endpoint: '/register')),
            throwsA(isA<Exception>()),
          );
          if (status == 401) {
            await expectLater(
              applySvcToken(config, SvcClaim(endpoint: '/register')),
              throwsA(isA<SessionExpiredException>()),
            );
          }
        },
        () => MockClient((request) async {
          requests++;
          expect(request.headers['Authorization'], 'Bearer ${session.token}');
          return http.Response('{"error":"test"}', status);
        }),
      );
      expect(requests, 1);
      expect(expired, status == 401 ? 1 : 0);
    });
  }

  for (final trigger in ['timer', 'focus', 'visibility', 'resume', 'request']) {
    testWidgets(
      '$trigger expires once, clears the user and preserves Remember me',
      (tester) async {
        const storage = FlutterSecureStorage();
        final key = GlobalKey<NavigatorState>();
        var now = DateTime.now();
        final token = jwt('alex', now.millisecondsSinceEpoch ~/ 1000 + 7200);
        FlutterSecureStorage.setMockInitialValues({
          'evs2_user_token': token,
          'saved': 'yes',
        });
        var redirects = 0;
        var logouts = 0;
        final provider = EvsSessionProvider(
          navigatorKey: key,
          now: () => now,
          goToLogin: () {
            redirects++;
          },
          signOutSso: (_) async {
            logouts++;
          },
        );
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          MaterialApp(navigatorKey: key, home: const Scaffold()),
        );
        provider.iniUser(Evs2User(username: 'alex')..loginToken = token);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        // Simulate elapsed wall time without waiting for a real JWT to age.
        if (trigger == 'request') {
          LoginSession.current!.expire();
        } else {
          now = now.add(const Duration(hours: 2));
          if (trigger == 'timer') {
            await tester.pump(const Duration(minutes: 5));
          } else if (trigger == 'focus') {
            web.window.dispatchEvent(web.Event('focus'));
          } else if (trigger == 'visibility') {
            web.document.dispatchEvent(web.Event('visibilitychange'));
          } else {
            provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
          }
        }
        await tester.pumpAndSettle();
        expect(find.text('Your session has expired'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(provider.currentUser, isNull);
        expect(redirects, 1);
        expect(logouts, 1);
        expect(await storage.read(key: 'evs2_user_token'), isNull);
        expect(await storage.read(key: 'saved'), 'yes');
      },
    );
  }
}
