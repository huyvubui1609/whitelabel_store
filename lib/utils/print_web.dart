// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:js' as js;

/// Web implementation triggering browser print dialog.
void printDocument() {
  js.context.callMethod('print');
}
