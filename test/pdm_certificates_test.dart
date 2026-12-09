import 'dart:convert';
import 'dart:math';

import 'package:buff_helper/pag_helper/wgt/ls/pdm_certificates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final random = Random.secure();
  String ephemeral() => List.generate(16, (_) => random.nextInt(10)).join();
  Map<String, dynamic> cert(String state, int days) => {
    'cert_id': 8,
    'state': state,
    'serial_hex': '1234ABCD1234',
    'not_before': '2025-01-01',
    'not_after': DateTime.now()
        .toUtc()
        .add(Duration(days: days))
        .toIso8601String(),
    'renew_after': '2026-01-01',
    'last_release_revision': 'r1',
    'last_checkin_timestamp': '2026-01-02',
  };

  Future<void> harness(
    WidgetTester t,
    MockClient client,
    Future<void> Function() check, {
    bool edit = true,
  }) async {
    await http.runWithClient(() async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PdmCertificates(
                controllerId: 2,
                bearer: ephemeral(),
                editable: edit,
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Certificates'));
      await t.pumpAndSettle();
      await check();
    }, () => client);
  }

  http.Response json(Object data, {bool write = true}) => http.Response(
    jsonEncode(data),
    200,
    headers: {'content-type': 'application/json', 'x-pdm-cert-write': '$write'},
  );

  for (final code in [400, 403, 404, 409]) {
    testWidgets('explains HTTP $code', (t) async {
      await harness(
        t,
        MockClient((_) async => http.Response('', code)),
        () async {
          final message = {
            400: 'Invalid certificate request',
            403: 'Access denied',
            404: 'no longer exists',
            409: 'state changed',
          }[code]!;
          expect(find.textContaining(message), findsOneWidget);
          expect(find.text('Issue enroll token'), findsNothing);
        },
      );
    });
  }

  for (final (reason, message) in [
    (
      'controller ineligible',
      'Check that the controller is in service and has a gateway ID.',
    ),
    (
      'cancel the open token first',
      'Cancel the open token before issuing another.',
    ),
    (
      'token kind does not match active certificate state',
      'The active certificate changed. Refresh status before issuing a token.',
    ),
    (
      'certificate already revoked',
      'This certificate was already revoked. Refresh history.',
    ),
    ('unrecognized detail', 'Controller state changed or is ineligible'),
  ]) {
    testWidgets('explains conflict: $reason', (t) async {
      await harness(
        t,
        MockClient(
          (_) async => http.Response(jsonEncode({'error': reason}), 409),
        ),
        () async {
          expect(find.textContaining(message), findsOneWidget);
        },
      );
    });
  }

  for (final writable in [true, false]) {
    testWidgets('write permission requires both gates ($writable)', (t) async {
      await harness(
        t,
        MockClient(
          (_) async => json({'active': null, 'history': []}, write: writable),
        ),
        () async {
          expect(
            t
                .widget<TextButton>(
                  find.widgetWithText(TextButton, 'Issue enroll token'),
                )
                .onPressed,
            isNull,
          );
        },
        edit: !writable,
      );
    });
  }

  testWidgets('issue once, discard value, confirm cancel', (t) async {
    final value = ephemeral();
    final requests = <String>[];
    bool open = false;
    await harness(
      t,
      MockClient((r) async {
        expect(r.headers['Authorization'], startsWith('Bearer '));
        requests.add(r.url.path);
        if (r.method == 'GET') {
          expect(r.url.queryParameters, {'controller_id': '2'});
          return json({
            'active': null,
            'history': [],
            'open_token': open
                ? {
                    'kind': 'enroll',
                    'expires_at': 'tomorrow',
                    'attempts': 0,
                    'issued_by': 'operator',
                  }
                : null,
          });
        }
        if (r.url.path.endsWith('/token')) {
          expect(jsonDecode(r.body), {'controller_id': 2, 'kind': 'enroll'});
          open = true;
          return json({'token': value, 'expires_at': 'tomorrow'});
        }
        expect(r.url.path, '/pdm-cert-api/token/cancel');
        open = false;
        return http.Response('', 200);
      }),
      () async {
        await t.tap(find.text('Issue enroll token'));
        await t.pumpAndSettle();
        expect(find.text(value), findsOneWidget);
        await t.tap(find.text('Copy token'));
        await t.pump();
        await t.tap(find.text('Done'));
        await t.pumpAndSettle();
        expect(find.text(value), findsNothing);
        expect(find.textContaining('issued by operator'), findsOneWidget);
        await t.tap(find.text('Cancel token'));
        await t.pumpAndSettle();
        await t.tap(find.text('Keep token'));
        await t.pumpAndSettle();
        expect(open, isTrue);
        await t.tap(find.text('Cancel token'));
        await t.pumpAndSettle();
        await t.tap(find.text('Confirm cancellation'));
        await t.pumpAndSettle();
        expect(open, isFalse);
        expect(requests.where((p) => p.endsWith('/cancel')), hasLength(1));
      },
    );
  });

  for (final days in [-1, 5, 30]) {
    testWidgets('active certificate validity $days and history', (t) async {
      await harness(
        t,
        MockClient(
          (_) async => json({
            'active': cert('active', days),
            'history': [cert('superseded', 5), cert('revoked', -10)],
          }),
        ),
        () async {
          expect(find.text('Issue reenroll token'), findsOneWidget);
          expect(
            find.text('Expired'),
            days < 0 ? findsOneWidget : findsNothing,
          );
          expect(
            find.text('Expires in fewer than 14 days'),
            days == 5 ? findsOneWidget : findsNothing,
          );
          await t.tap(find.text('Certificate history'));
          await t.pumpAndSettle();
          expect(find.text('State: superseded'), findsOneWidget);
          expect(find.text('State: revoked'), findsOneWidget);
        },
      );
    });
  }

  for (final (crl, failedKick) in [
    ('updated', false),
    ('updated', true),
    ('pending', false),
    ('pending_until_unlock', false),
  ]) {
    testWidgets('revocation CRL $crl, failed kick $failedKick', (t) async {
      bool revoked = false;
      await harness(
        t,
        MockClient((r) async {
          if (r.method == 'GET') {
            return json({
              'active': null,
              'history': [cert(revoked ? 'revoked' : 'superseded', 1)],
            });
          }
          expect(r.url.path, '/pdm-cert-api/revoke');
          expect(jsonDecode(r.body), {
            'cert_id': 8,
            'reason': 'key_compromise',
          });
          revoked = true;
          return json({
            'certificates_revoked': 2,
            'crl_status': crl,
            'kick_results': [
              {'instance': 'broker A', 'status': 'ok', 'failed_clients': []},
              {
                'instance': 'broker B',
                'status': failedKick ? 'failed' : 'ok',
                'failed_clients': failedKick ? ['c2:test'] : [],
              },
            ],
          });
        }),
        () async {
          await t.tap(find.text('Revoke certificates'));
          await t.pumpAndSettle();
          expect(
            find.textContaining('all active and superseded certificates'),
            findsOneWidget,
          );
          await t.tap(find.byType(DropdownButton<String>));
          await t.pumpAndSettle();
          await t.tap(find.text('key_compromise').last);
          await t.pumpAndSettle();
          await t.tap(find.text('Confirm revocation'));
          await t.pumpAndSettle();
          expect(
            find.textContaining('Certificates revoked: 2'),
            findsOneWidget,
          );
          expect(find.textContaining('CRL: $crl'), findsOneWidget);
          expect(
            find.textContaining('broker B: ${failedKick ? 'failed' : 'ok'}'),
            findsOneWidget,
          );
          expect(
            find.textContaining('Administrator follow-up'),
            crl != 'updated' || failedKick ? findsOneWidget : findsNothing,
          );
          expect(find.text('Revoke certificates'), findsNothing);
        },
      );
    });
  }
}
