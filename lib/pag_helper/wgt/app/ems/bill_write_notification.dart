import 'dart:developer' as dev;

import 'package:buff_helper/pkg_buff_helper.dart' show getErrorText;

/// The billing API wraps operator messages (including lower-case group
/// names and messages without final punctuation) in a plain Exception.
String billGenerationError(Object error, String fallback) {
  final text = error.toString();
  if (text.startsWith('Exception: ') && !text.contains('OQG')) {
    final message = text.substring('Exception: '.length)
        .replaceFirst(RegExp(r'^[mq]:\s*'), '').trim();
    if (message.isNotEmpty) return message;
  }
  return getErrorText(error, defaultErrorText: fallback);
}

/// A refresh failure cannot undo a completed bill write. Run the callback
/// immediately, and also handle errors from callbacks that return a Future.
Future<void> notifyBillWrite(dynamic Function() notify) async {
  try {
    await notify();
  } catch (error, stack) {
    dev.log('Bill write notification failed', error: error, stackTrace: stack);
  }
}
