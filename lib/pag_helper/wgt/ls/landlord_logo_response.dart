import 'dart:convert';
import 'dart:typed_data';

Uint8List? decodeLandlordLogo(Object? row, String expectedId) {
  if (row is! Map || row['id']?.toString() != expectedId) {
    throw StateError('Organization record changed');
  }
  final encoded = row['logo_png_base64'] as String?;
  return encoded == null || encoded.isEmpty ? null : base64Decode(encoded);
}
