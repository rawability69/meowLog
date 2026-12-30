import 'package:drift/drift.dart';
import 'package:pawlog/core/database/tables/medications_table.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';

class ReminderLogs extends Table {
  TextColumn get id => text()();
  TextColumn get medicationId =>
      text().references(Medications, #id, onDelete: KeyAction.cascade)();
  TextColumn get petId =>
      text().references(Pets, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get scheduledAtUtc => dateTime()();
  DateTimeColumn get actionAtUtc => dateTime()();
  TextColumn get status => text()(); // 'taken' | 'skipped' | 'snoozed'
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
