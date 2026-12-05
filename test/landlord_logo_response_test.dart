import 'dart:convert';

import 'package:buff_helper/pag_helper/wgt/ls/landlord_logo_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the requested landlord can populate the preview', () {
    expect(() => decodeLandlordLogo({'id': 8}, '7'), throwsStateError);
    expect(decodeLandlordLogo({'id': '7', 'logo_png_base64': null}, '7'), isNull);
  });

  test('a fresh response decodes the current bytes for the same landlord', () {
    Map<String, Object> row(int value) => {'id': 7, 'logo_png_base64': base64Encode([value])};
    expect(decodeLandlordLogo(row(1), '7'), orderedEquals([1]));
    expect(decodeLandlordLogo(row(2), '7'), orderedEquals([2]));
    expect(() => decodeLandlordLogo({'id': 7, 'logo_png_base64': '?'}, '7'), throwsFormatException);
  });
}
