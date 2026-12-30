import 'package:drift/drift.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';

class Medications extends Table {
  TextColumn get id => text()();
  TextColumn get petId =>
      text().references(Pets, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get dosage => text()();
  // 'daily' | 'interval_hours' | 'every_other_day' | 'weekly' | 'as_needed'
  TextColumn get scheduleType => text()();
  TextColumn get scheduleConfigJson =>
      text().withDefault(const Constant('{}'))();
  DateTimeColumn get startDateUtc => dateTime()();
  DateTimeColumn get endDateUtc => dateTime().nullable()();
  IntColumn get stockRemaining => integer().nullable()();
  IntColumn get lowStockThreshold => integer().nullable()();
  IntColumn get minDoseGapMinutes =>
      integer().withDefault(const Constant(120))();
  BoolColumn get allowSnooze => boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
