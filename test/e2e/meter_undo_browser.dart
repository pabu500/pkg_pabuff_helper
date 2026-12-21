// Run via MeterUndoBrowserTest. All requests are restricted to its temporary server.
@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/browser_client.dart';
import 'package:material_ui/material_ui.dart';

import '../wgt_change_meters_test.dart' as harness;

class _LocalClient extends http.BaseClient {
  final _browser = BrowserClient();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    const base = String.fromEnvironment('UNDO_SERVER');
    final uri = Uri.parse(base);
    if (uri.scheme != 'http' || uri.host != '127.0.0.1' || !uri.hasPort) {
      throw StateError('Start this test using MeterUndoBrowserTest');
    }
    final local =
        http.Request(
            request.method,
            Uri.parse('$base/${request.url.pathSegments.last}'),
          )
          ..headers.addAll(request.headers)
          ..bodyBytes = await request.finalize().toBytes();
    final response = await _browser.send(local);
    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw StateError('${local.url.path}: ${response.statusCode} $body');
    }
    return response;
  }

  @override
  void close() => _browser.close();
}

void main() {
  testWidgets('CPE-570 change, correct, restore and audit through ORE', (
    t,
  ) async {
    Future<void> waitFor(Finder finder) async {
      for (int i = 0; i < 120 && finder.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(
        finder,
        findsWidgets,
        reason: t
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data)
            .join(' | '),
      );
      await t.pumpAndSettle();
    }

    Future<void> press(String label) async {
      final item = find.text(label);
      await waitFor(item);
      await t.ensureVisible(item.first);
      await t.tap(item.first);
      await t.pump();
    }

    Future<void> date(String value) async {
      await waitFor(find.byType(DatePickerDialog));
      await t.tap(find.byTooltip('Switch to input'));
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        value,
      );
      await press('OK');
    }

    Future<void> reason(String text) async {
      await waitFor(find.text('Billing after this undo'));
      await t.enterText(find.byType(TextField).last, text);
      await t.pumpAndSettle();
    }

    Future<void> enterSerial(
      Finder field,
      String serial,
      String meter,
      String save,
    ) async {
      Future<void> type(String input, bool ready) async {
        await t.enterText(field, input);
        await t.pumpAndSettle();
        expect(harness.enabled(t, save), ready);
      }

      await type(serial.substring(0, 2), false);
      await type(serial, true);
      expect(find.text('Selected: $meter'), findsOneWidget);
      await type('${serial}X', false);
      expect(find.textContaining('No eligible meter matches'), findsOneWidget);
      expect(find.text('Selected: $meter'), findsNothing);
      await type('  ${serial.toUpperCase()}  ', true);
      expect(find.text('Selected: $meter'), findsOneWidget);
    }

    Future<void> removeAndReturn() async {
      await press(harness.change);
      await press('Remove');
      await press('18 Dec 2026');
      await date('07/15/2026');
      await press('Save removal');
      await waitFor(find.text('ended 15 Jul 2026'));
      await press(harness.change);
      await waitFor(find.text('Save addition'));
      await enterSerial(
        find.byType(TextField).at(1),
        '51611005',
        'M2 · 51611005',
        'Save addition',
      );
      await press('Save addition');
      await waitFor(find.text('from 18 Dec 2026'));
    }

    await http.runWithClient(() async {
      await harness.Fixture().open(t);
      await removeAndReturn();
      await press('from 18 Dec 2026');
      await press('Undo…');
      await waitFor(find.text('Billing after this undo'));
      expect(harness.enabled(t, 'Undo addition'), isFalse);
      await press('Undo and add again from another date');
      await date('12/01/2026');
      await reason('Wrong return date');
      expect(find.textContaining('Nov 2026.'), findsOneWidget);
      await press('Undo and add from 01 Dec 2026');
      await waitFor(find.text('from 01 Dec 2026'));
      expect(find.text('ended 15 Jul 2026'), findsOneWidget);
      await press('from 01 Dec 2026');
      await press('Undo…');
      await press('Undo both changes and restore continuous service');
      await waitFor(find.textContaining('Eligible for automatic usage'));
      await reason('Service never stopped');
      await press('Undo both changes');
      await waitFor(
        find.textContaining(RegExp(r'^Meter .*Continuous service restored')),
      );
      await waitFor(find.text('Change history (3)'));
      expect(find.text('ended 15 Jul 2026'), findsNothing);
      expect(find.text('from 01 Dec 2026'), findsNothing);
      await press('Change history (3)');
      expect(find.text('Wrong return date'), findsOneWidget);
      expect(find.text('Service never stopped'), findsNWidgets(2));
      expect(find.text('Undo…'), findsNothing);
      await press('Close');
      await removeAndReturn();
      await press('from 18 Dec 2026');
      await press('Undo…');
      await reason('Undo addition alone');
      await press('Undo addition');
      await waitFor(find.textContaining(RegExp(r'^Meter .*Meter stays ended')));
      await waitFor(find.text('ended 15 Jul 2026'));
      expect(find.text('from 18 Dec 2026'), findsNothing);
      await press('ended 15 Jul 2026');
      await press('Undo…');
      await reason('Restore original share');
      await press('Undo removal');
      await waitFor(
        find.textContaining(RegExp(r'^Meter .*Original share restored')),
      );
      await press(harness.change);
      await waitFor(find.text('Save replacement'));
      await enterSerial(
        find.byType(TextField).last,
        'SN-new',
        'M3 · SN-new',
        'Save replacement',
      );
      await press('Save replacement');
      await waitFor(find.text('from 18 Dec 2026'));
      await press('from 18 Dec 2026');
      await press('Undo…');
      await reason('Reverse replacement');
      await press('Undo replacement');
      await waitFor(
        find.textContaining(
          RegExp(r'^Meter .*Original meter and share restored'),
        ),
      );
      await press('Change history (6)');
      expect(find.text('Reverse replacement'), findsOneWidget);
      expect(find.text('Undo…'), findsNothing);
    }, _LocalClient.new);
  });
}
