import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:pawlog/core/database/app_database.dart';

/// Creates an in-memory Drift [AppDatabase] configured for Flutter widget tests
/// (`closeStreamsSynchronously: true` prevents FakeAsync timer hangs on close).
AppDatabase createTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}
