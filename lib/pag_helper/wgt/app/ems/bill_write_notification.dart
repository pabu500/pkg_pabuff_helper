import 'dart:developer' as dev;

/// A refresh failure cannot undo a completed bill write. Run the callback
/// immediately, and also handle errors from callbacks that return a Future.
Future<void> notifyBillWrite(dynamic Function() notify) async {
  try {
    await notify();
  } catch (error, stack) {
    dev.log('Bill write notification failed', error: error, stackTrace: stack);
  }
}
