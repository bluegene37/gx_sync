import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Opens the persistent local SQLite database across Mobile, Desktop, and Web.
// Gene - Dec, 8, 2026: rename database connection helper and default db name to genexync
QueryExecutor openGenexyncConnection({String name = 'genexync'}) {
  return driftDatabase(
    name: name,
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );
}

// QueryExecutor openGxSyncConnection({String name = 'gx_sync'}) {
//   return driftDatabase(
//     name: name,
//     web: DriftWebOptions(
//       sqlite3Wasm: Uri.parse('sqlite3.wasm'),
//       driftWorker: Uri.parse('drift_worker.js'),
//     ),
//   );
// }
