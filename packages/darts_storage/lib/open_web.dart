import 'package:drift/wasm.dart';

import 'players.dart';

Future<PlayerStore> openPlayers() async {
  final result = await WasmDatabase.open(
    databaseName: 'dartex_profiles',
    sqlite3Uri: Uri.base.resolve('sqlite3.wasm'),
    driftWorkerUri: Uri.base.resolve('drift_worker.js'),
  );
  if (result.chosenImplementation == WasmStorageImplementation.inMemory) {
    await result.resolvedExecutor.close();
    throw StateError('Kein dauerhafter Browser-Speicher');
  }
  return PlayerDatabase(
    result.resolvedExecutor,
    singleTab:
        result.chosenImplementation ==
        WasmStorageImplementation.unsafeIndexedDb,
  );
}
