import 'print_stub.dart'
    if (dart.library.js) 'print_web.dart';

/// Cross-platform printer helper.
/// Triggers browser print dialog on Web, and clipboard/preview on Desktop/Mobile.
void triggerPrint() {
  printDocument();
}
