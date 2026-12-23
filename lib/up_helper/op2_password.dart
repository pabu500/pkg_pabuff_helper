import 'dart:convert';

const op2PasswordHint = '6+ characters, including a non-digit';

String? op2PasswordError(String value, {String? username, String? current}) {
  if (value.runes.length < 6) return 'Use at least 6 characters';
  if (utf8.encode(value).length > 72) return 'Use at most 72 UTF-8 bytes';
  if (!RegExp(r'[^\p{Nd}\s]', unicode: true).hasMatch(value)) {
    return 'Include at least one non-digit';
  }
  if (RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(value)) {
    return 'Remove control characters';
  }
  if (value == current ||
      value.toLowerCase() == username?.toLowerCase() ||
      RegExp(
        r'^(password[0-9]*|changeme|placeholder|default|temporary)$',
        caseSensitive: false,
      ).hasMatch(value)) {
    return 'Choose a different password';
  }
  return null;
}
