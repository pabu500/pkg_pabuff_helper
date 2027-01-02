@TestOn('browser')
library;

import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_list.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_col_controller.dart';
import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:buff_helper/pag_helper/wgt/ls/wgt_pag_edit_commit_list.dart';
import 'package:buff_helper/xt_ui/wdgt/file/wgt_save_table.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Meter Usage downloads only current headers in table order', (
    tester,
  ) async {
    final usage = MdlListColController(
      colKey: 'usage_import',
      colTitle: 'Usage (imp.)',
    );
    final label = MdlListColController(colKey: 'label', colTitle: 'Label');
    final type = MdlListColController(
      colKey: 'type',
      colTitle: 'Type',
      showColumn: false,
    );
    final controller = MdlPagListController(
      itemTypeEnum: PagDeviceCat.meter,
      listColControllerList: [
        usage,
        type,
        label,
        MdlListColController(colKey: 'id', colTitle: 'ID', hidden: true),
        MdlListColController(colKey: 'location', colTitle: 'Location'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WgtPagEditCommitList(
            listController: controller,
            itemKind: PagItemKind.device,
            listContextType: PagListContextType.usage,
            listPrefix: 'meters',
            listItems: const [
              {
                'id': '1',
                'label': 'A',
                'usage_import': 0,
                'type': 'E',
                'location': 'X',
              },
              {'id': '2', 'label': 'B'},
            ],
            colKeyShowList: const ['label', 'id', 'type', 'usage_import'],
            totalCount: 2,
            currentPage: 1,
            maxRowsPerPage: 10,
            width: 780,
            height: 400,
          ),
        ),
      ),
    );
    final download = tester.widget<WgtSaveTable>(find.byType(WgtSaveTable));
    expect(download.getList(), [
      ['Usage (imp.)', 'Label'],
      [0, 'A'],
      ['', 'B'],
    ]);
    usage.showColumn = false;
    type.showColumn = true;
    expect(download.getList(), [
      ['Type', 'Label'],
      ['E', 'A'],
      ['', 'B'],
    ]);
    type.showColumn = label.showColumn = false;
    expect(download.getList(), isEmpty);
  });
}
