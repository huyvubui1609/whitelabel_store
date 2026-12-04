import 'package:drift/drift.dart';
// shortcut: uses deprecated WebDatabase until sqlite3.wasm and drift_worker.js are bundled for Web.
// ignore: deprecated_member_use
import 'package:drift/web.dart';

// ignore: deprecated_member_use
QueryExecutor openConnection() => WebDatabase('whitelabel_store');
