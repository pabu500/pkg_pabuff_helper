@TestOn('browser')
library;

import 'package:buff_helper/xt_ui/wdgt/dropdown/wgt_view_edit_dropdown.dart';
import 'package:buff_helper/xt_ui/wdgt/dropdown/wgt_view_edit_dropdown_old.dart';
import 'package:buff_helper/xt_ui/wdgt/input/wgt_view_edit_field.dart';
import 'package:buff_helper/xt_ui/wdgt/list/evs2_list_text.dart';
import 'package:buff_helper/xt_ui/wdgt/list/pag_list_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget field) => MaterialApp(
  home: Scaffold(body: Center(child: field)),
);

void main() {
  const error = 'Enter at least one non-whitespace character.';

  for (final required in [false, true]) {
    testWidgets(
      'inline field rejects whitespace and respects required=$required',
      (tester) async {
        final saved = <String>[];
        await tester.pumpWidget(
          host(
            WgtViewEditField(
              originalValue: '\u00a0',
              width: 480,
              hasFocus: true,
              onFocus: (_) {},
              validator: (value) =>
                  required && value.isEmpty ? 'Required' : null,
              onSetValue: (value) async {
                saved.add(value);
                return <String, dynamic>{};
              },
            ),
          ),
        );
        await tester.tap(find.byIcon(Icons.edit));
        await tester.pumpAndSettle();
        for (final raw in ['\u00a0', '   ', '\t', ' \u202f\u2007 ']) {
          await tester.enterText(find.byType(TextField), raw);
          await tester.tap(find.byTooltip('Commit change'));
          await tester.pumpAndSettle();
          expect(saved, isEmpty);
          expect(find.text(error), findsOneWidget);
        }
        await tester.enterText(find.byType(TextField), '');
        await tester.tap(find.byTooltip('Commit change'));
        await tester.pumpAndSettle();
        if (required) {
          expect(saved, isEmpty);
          expect(find.text('Required'), findsOneWidget);
          const valid = 'North Tower';
          await tester.enterText(find.byType(TextField), valid);
          await tester.tap(find.byTooltip('Commit change'));
          await tester.pumpAndSettle();
          expect(saved, [valid]);
        } else {
          expect(saved, ['']);
        }
      },
    );
  }

  for (final pag in [false, true]) {
    testWidgets(
      '${pag ? "PAG" : "EVS2"} list cell rejects a blank edit before staging',
      (tester) async {
        final row = <String, dynamic>{'name': 'North Tower'};
        var staged = false;
        final field = pag
            ? PagListText(
                originalFullText: 'North Tower',
                width: 300,
                clickEditable: true,
                modifiedRow: row,
                fieldKey: 'name',
                flagModified: (v) => staged = v,
              )
            : Evs2ListText(
                originalFullText: 'North Tower',
                width: 300,
                clickEditable: true,
                modifiedRow: row,
                fieldKey: 'name',
                flagModified: (v) => staged = v,
              );
        await tester.pumpWidget(host(field));
        Future<void> edit(String value) async {
          await tester.tap(find.byType(SelectableText));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), value);
          await tester.tapAt(const Offset(5, 5));
          await tester.pumpAndSettle();
        }

        await edit(' \u00a0 ');
        expect(row['name'], 'North Tower');
        expect(staged, isFalse);
        expect(find.text(error), findsOneWidget);
        await edit('');
        expect(row['name'], '');
        expect(staged, isTrue);
      },
    );
  }

  testWidgets('dropdowns disable only whitespace-only stored choices', (
    tester,
  ) async {
    const options = ['\u00a0', '', 'North Tower'];
    for (final field in [
      WgtViewEditDropdown(
        hint: '',
        onFocus: (_) {},
        onSetValue: (_) {},
        dropdownValueListString: options,
      ),
      WgtViewEditDropdownOld(
        hint: '',
        onFocus: (_) {},
        onSetValue: (_) {},
        dropdownValueListString: options,
      ),
      WgtViewEditDropdown(
        hint: '',
        onFocus: (_) {},
        onSetValue: (_) {},
        dropdownValueListMap: [
          for (final value in options) {'val': value, 'label': 'Option'},
        ],
      ),
    ]) {
      await tester.pumpWidget(host(field));
      final dropdown = tester.widget<DropdownButton>(
        find.byWidgetPredicate((w) => w is DropdownButton),
      );
      expect(dropdown.items!.map((item) => item.enabled), [false, true, true]);
    }
  });
}
