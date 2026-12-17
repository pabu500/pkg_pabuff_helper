import 'dart:js_interop';

import 'package:web/web.dart' as web;

void Function() watchFocus(void Function() check) {
  final focus = ((web.Event _) => check()).toJS;
  final visibility = ((web.Event _) {
    if (web.document.visibilityState == 'visible') check();
  }).toJS;
  web.window.addEventListener('focus', focus);
  web.document.addEventListener('visibilitychange', visibility);
  return () {
    web.window.removeEventListener('focus', focus);
    web.document.removeEventListener('visibilitychange', visibility);
  };
}
