import 'package:buff_helper/pag_helper/model/list/mdl_list_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('list echo preserves search_cast exactly when supplied', () {
    final values = <Object?>['text', 'TEXT', '', null, 42];
    final input = {
      'item_kind': 'device',
      'item_type': 'sensor',
      'root_table_name': 'inventory.sensors',
      'list_config': [
        {'col_key': 'plain'},
        for (final value in values) {'col_key': 'code', 'search_cast': value},
      ],
    };

    final echo = MdlPagListController.fromJson(input).toJson();
    final columns = echo['list_config'] as List;
    expect(columns, hasLength(values.length + 1));
    expect(columns.first, isNot(contains('search_cast')));
    for (var i = 0; i < values.length; i++) {
      expect(columns[i + 1], containsPair('search_cast', values[i]));
    }
  });
}
